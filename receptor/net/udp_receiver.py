"""Recepción UDP: responde el sondeo del emisor y reproduce su audio."""

from __future__ import annotations

import socket
import time
from typing import Callable

from audio.playback import CableStreamPlayer
from protocol import BYTES_PER_PACKET, PING_PACKET, PONG_PACKET

MAX_DATAGRAM_BYTES = 65535

# Permite revisar el evento de parada aunque no lleguen datagramas.
RECV_TIMEOUT_SECONDS = 0.5

# El audio llega a ~50 paquetes por segundo; avisar en cada uno llenaría la
# consola. Se confirma el primer paquete y luego se resume cada cierto tiempo.
AUDIO_LOG_INTERVAL_SECONDS = 2.0


class UdpAudioReceiver:
    """Escucha al emisor en `host:port` y vuelca el PCM en el reproductor."""

    def __init__(
        self,
        player: CableStreamPlayer,
        *,
        host: str = "0.0.0.0",
        port: int = 5005,
        log: Callable[[str], None] = print,
    ) -> None:
        self._player = player
        self._log = log
        self._peer: tuple[str, int] | None = None
        self._stopped = False
        self._last_audio_log = 0.0

        # Estadísticas de la transmisión actual, para confirmar en consola
        # que el audio llegó completo durante el desarrollo.
        self.received_packets = 0
        self.received_bytes = 0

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
        self._log_reception_summary("Recepción terminada")

    def _reply_pong(self, address: tuple[str, int]) -> None:
        try:
            self._socket.sendto(PONG_PACKET, address)
        except OSError as error:
            self._log(f"No pude responder el sondeo a {address[0]}:{address[1]}: {error}")

    def _accept_audio(self, data: bytes, address: tuple[str, int]) -> None:
        if address != self._peer:
            if self._peer is not None:
                self._log_reception_summary("Emisor desconectado")
            # Un emisor nuevo (o reconectado) empieza desde cero.
            self._peer = address
            self._player.reset()
            self.received_packets = 0
            self.received_bytes = 0
            self._last_audio_log = 0.0
            self._log(f"Emisor conectado: {address[0]}:{address[1]}")

        first_packet = self.received_packets == 0
        self.received_packets += 1
        self.received_bytes += len(data)

        self._player.write(data)

        if first_packet:
            self._log(
                f"Audio recibido: primer paquete de {len(data)} bytes desde "
                f"{address[0]}:{address[1]}"
            )
            self._last_audio_log = time.monotonic()
        elif time.monotonic() - self._last_audio_log >= AUDIO_LOG_INTERVAL_SECONDS:
            self._last_audio_log = time.monotonic()
            self._log(
                f"Recibiendo audio: {self.received_packets} paquetes "
                f"({_format_bytes(self.received_bytes)})"
            )

    def _log_reception_summary(self, prefix: str) -> None:
        if not self.received_packets or self._peer is None:
            return
        address = self._peer
        self._log(
            f"{prefix}: {self.received_packets} paquetes "
            f"({_format_bytes(self.received_bytes)}) desde "
            f"{address[0]}:{address[1]}"
        )


def _format_bytes(size: int) -> str:
    return f"{size / 1024:.1f} KiB"
