"""Recepción UDP: responde el sondeo del emisor y reproduce su audio."""

from __future__ import annotations

import logging
import socket

from audio.playback import CableStreamPlayer
from protocol import BYTES_PER_PACKET, PING_PACKET, PONG_PACKET

MAX_DATAGRAM_BYTES = 65535

# Permite revisar el evento de parada aunque no lleguen datagramas.
RECV_TIMEOUT_SECONDS = 0.5

_logger = logging.getLogger(__name__)

class UdpAudioReceiver:
    """Escucha al emisor en `host:port` y vuelca el PCM en el reproductor."""

    def __init__(
        self,
        player: CableStreamPlayer,
        *,
        host: str = "0.0.0.0",
        port: int = 5005,
    ) -> None:
        self._player = player
        self._peer: tuple[str, int] | None = None
        self._stopped = False

        self._socket = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self._socket.settimeout(RECV_TIMEOUT_SECONDS)
        try:
            self._socket.bind((host, port))
        except OSError:
            self._socket.close()
            raise

        self.address = self._socket.getsockname()

    def serve_forever(self) -> None:
        """Atiende datagramas hasta que se llame a `close`."""
        while not self._stopped:
            try:
                data, address = self._socket.recvfrom(MAX_DATAGRAM_BYTES)
            except socket.timeout:
                continue
            except OSError:
                if self._stopped:
                    break
                raise

            if data == PING_PACKET:
                self._reply_pong(address)
                continue

            if len(data) == BYTES_PER_PACKET:
                self._accept_audio(data, address)

    def close(self) -> None:
        """Detiene el bucle y libera el socket."""
        if self._stopped:
            return
        self._stopped = True
        self._socket.close()
        self._log_peer_disconnected()

    def _reply_pong(self, address: tuple[str, int]) -> None:
        try:
            self._socket.sendto(PONG_PACKET, address)
        except OSError as error:
            _logger.warning(
                "No pude responder el sondeo a %s:%s: %s",
                address[0],
                address[1],
                error,
            )

    def _accept_audio(self, data: bytes, address: tuple[str, int]) -> None:
        if address != self._peer:
            self._log_peer_disconnected()
            # Un emisor nuevo (o reconectado) empieza desde cero.
            self._peer = address
            self._player.reset()
            _logger.info("Emisor conectado: %s:%s", address[0], address[1])

        self._player.write(data)

    def _log_peer_disconnected(self) -> None:
        if self._peer is None:
            return
        _logger.info("Emisor desconectado: %s:%s", self._peer[0], self._peer[1])
        self._peer = None
