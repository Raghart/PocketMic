"""Prueba la recepción UDP: sondeo, filtrado y entrega del PCM."""

from __future__ import annotations

import socket
import sys
import threading
import time
import unittest
from pathlib import Path
from typing import Callable

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tests._support import FakeRawOutputStream  # noqa: F401  (instala el doble)

from net.udp_receiver import UdpAudioReceiver
from protocol import BYTES_PER_PACKET, PING_PACKET, PONG_PACKET


class RecordingPlayer:
    """Reproductor que apunta lo que la recepción le entrega."""

    def __init__(self) -> None:
        self.chunks: list[bytes] = []
        self.resets = 0

    def write(self, audio: bytes) -> None:
        self.chunks.append(audio)

    def reset(self) -> None:
        self.resets += 1


def audio_packet(seed: int = 0) -> bytes:
    return bytes((seed + index) % 256 for index in range(BYTES_PER_PACKET))


class UdpAudioReceiverTest(unittest.TestCase):
    def setUp(self) -> None:
        self.player = RecordingPlayer()
        self.logs: list[str] = []
        self.receiver = UdpAudioReceiver(
            self.player,
            host="127.0.0.1",
            port=0,
            log=self.logs.append,
        )
        self.host, self.port = self.receiver.address

        self.thread = threading.Thread(
            target=self.receiver.serve_forever,
            daemon=True,
        )
        self.thread.start()

        self.client = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.client.settimeout(2.0)
        self.addCleanup(self.client.close)
        self.addCleanup(self._stop_receiver)

    def _stop_receiver(self) -> None:
        self.receiver.close()
        self.thread.join(timeout=2.0)
        self.assertFalse(
            self.thread.is_alive(),
            "serve_forever no terminó tras close()",
        )

    def _send(self, data: bytes, client: socket.socket | None = None) -> None:
        (client or self.client).sendto(data, (self.host, self.port))

    def _wait_for(self, predicate: Callable[[], bool], timeout: float = 2.0) -> bool:
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if predicate():
                return True
            time.sleep(0.01)
        return False

    def _ping(self) -> None:
        self._send(PING_PACKET)
        reply, _ = self.client.recvfrom(1024)
        self.assertEqual(reply, PONG_PACKET)

    def test_ping_gets_pong_without_audio(self) -> None:
        self._ping()

        # El sondeo no debe inyectar nada en el reproductor.
        self.assertEqual(self.player.chunks, [])
        self.assertEqual(self.player.resets, 0)

    def test_packet_with_exact_size_is_forwarded_unchanged(self) -> None:
        packet = audio_packet(seed=7)

        self._send(packet)

        self.assertTrue(
            self._wait_for(lambda: len(self.player.chunks) == 1),
            "el paquete de audio no llegó al reproductor",
        )
        self.assertEqual(self.player.chunks[0], packet)

    def test_audio_arrival_is_logged(self) -> None:
        packet = audio_packet(seed=3)

        self._send(packet)

        self.assertTrue(self._wait_for(lambda: len(self.player.chunks) == 1))
        peer = f"127.0.0.1:{self.client.getsockname()[1]}"
        self.assertIn(f"Emisor conectado: {peer}", self.logs)
        self.assertIn(
            f"Audio recibido: primer paquete de {BYTES_PER_PACKET} bytes "
            f"desde {peer}",
            self.logs,
        )
        self.assertEqual(self.receiver.received_packets, 1)
        self.assertEqual(self.receiver.received_bytes, BYTES_PER_PACKET)

    def test_close_reports_received_audio(self) -> None:
        packet = audio_packet(seed=4)

        self._send(packet)
        self.assertTrue(self._wait_for(lambda: len(self.player.chunks) == 1))

        self.receiver.close()

        peer = f"127.0.0.1:{self.client.getsockname()[1]}"
        self.assertIn(
            f"Recepción terminada: 1 paquetes "
            f"({BYTES_PER_PACKET / 1024:.1f} KiB) desde {peer}",
            self.logs,
        )

    def test_packets_with_wrong_size_are_ignored(self) -> None:
        small = bytes(BYTES_PER_PACKET - 1)
        large = bytes(BYTES_PER_PACKET + 1)
        self._send(small)
        self._send(large)

        # Un ping posterior hace de barrera: si el receptor ya lo respondió,
        # también procesó los paquetes anteriores.
        self._ping()

        self.assertEqual(self.player.chunks, [])
        self.assertEqual(self.player.resets, 0)

    def test_new_peer_resets_the_player(self) -> None:
        first = audio_packet(seed=1)
        second = audio_packet(seed=2)

        self._send(first)
        self.assertTrue(self._wait_for(lambda: len(self.player.chunks) == 1))

        # El mismo emisor no debe reiniciar el flujo paquete a paquete.
        self._send(first)
        self.assertTrue(self._wait_for(lambda: len(self.player.chunks) == 2))

        self.assertEqual(self.player.resets, 1)
        self.assertEqual(
            [entry for entry in self.logs if entry.startswith("Emisor conectado")],
            [f"Emisor conectado: 127.0.0.1:{self.client.getsockname()[1]}"],
        )

        # Un emisor distinto empieza una transmisión nueva.
        other = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.addCleanup(other.close)
        other.bind(("127.0.0.1", 0))

        self._send(second, client=other)
        self.assertTrue(self._wait_for(lambda: len(self.player.chunks) == 3))

        self.assertEqual(self.player.resets, 2)
        self.assertIn(
            f"Emisor conectado: 127.0.0.1:{other.getsockname()[1]}",
            self.logs,
        )


if __name__ == "__main__":
    unittest.main()
