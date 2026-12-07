"""Flujo completo: socket UDP -> recepción -> búfer -> callback de salida.

Se usa un `sounddevice` falso, así que ningún dato llega a VB-CABLE ni a
dispositivos reales. Lo que se comprueba es que el PCM del emisor sale intacto
en la otra punta del reproductor.
"""

from __future__ import annotations

import socket
import sys
import threading
import time
import unittest
from pathlib import Path
from typing import Callable

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tests._support import FakeRawOutputStream

from audio.playback import CableStreamPlayer
from net.udp_receiver import UdpAudioReceiver
from protocol import BYTES_PER_PACKET, PING_PACKET, PONG_PACKET, SAMPLE_RATE


def audio_packet(seed: int) -> bytes:
    return bytes((seed + index) % 256 for index in range(BYTES_PER_PACKET))


class EndToEndFixture(unittest.TestCase):
    """Arranca recepción y reproductor reales con salida de audio simulada."""

    channels = 1
    source_channels = 1

    def setUp(self) -> None:
        FakeRawOutputStream.instances.clear()

        self.player = CableStreamPlayer(
            device=0,
            sample_rate=SAMPLE_RATE,
            channels=self.channels,
            source_channels=self.source_channels,
            prebuffer_seconds=0.0,
            max_buffer_seconds=1.0,
        )
        self.player.start()
        self.stream = FakeRawOutputStream.instances[-1]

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

        self.addCleanup(self.player.close)
        self.addCleanup(self.client.close)
        self.addCleanup(self._stop_receiver)

    def _stop_receiver(self) -> None:
        self.receiver.close()
        self.thread.join(timeout=2.0)
        self.assertFalse(
            self.thread.is_alive(),
            "serve_forever no terminó tras close()",
        )

    def _send(self, data: bytes) -> None:
        self.client.sendto(data, (self.host, self.port))

    def _ping(self) -> None:
        self._send(PING_PACKET)
        reply, _ = self.client.recvfrom(1024)
        self.assertEqual(reply, PONG_PACKET)

    def _wait_until(self, predicate: Callable[[], bool], timeout: float = 2.0) -> None:
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if predicate():
                return
            time.sleep(0.01)
        self.fail("el audio no llegó completo al búfer del reproductor")

    def _drain(self, expected_bytes: int) -> bytes:
        frame_bytes = 2 * self.channels
        self._wait_until(lambda: len(self.player._buffer) >= expected_bytes)
        frames = expected_bytes // frame_bytes
        return self.stream.render(frames)

    def assert_no_audio_yet(self) -> None:
        self.assertEqual(len(self.player._buffer), 0)
        self.assertEqual(self.player.underflows, 0)
        self.assertEqual(self.player.dropped_bytes, 0)


class MonoEndToEndTest(EndToEndFixture):
    def test_ping_does_not_inject_audio(self) -> None:
        self._ping()

        self.assert_no_audio_yet()

    def test_audio_sent_by_udp_reaches_the_output_unchanged(self) -> None:
        packets = [audio_packet(seed) for seed in (0, 40, 80)]
        payload = b"".join(packets)

        self._ping()
        for packet in packets:
            self._send(packet)

        rendered = self._drain(len(payload))

        self.assertEqual(rendered, payload)
        self.assertEqual(self.player.underflows, 0)
        self.assertEqual(self.player.dropped_bytes, 0)
        self.assertEqual(
            self.logs,
            [
                f"Emisor conectado: 127.0.0.1:{self.client.getsockname()[1]}",
                "Audio recibido: primer paquete de "
                f"{BYTES_PER_PACKET} bytes desde "
                f"127.0.0.1:{self.client.getsockname()[1]}",
            ],
        )


class StereoOutputTest(EndToEndFixture):
    """VB-CABLE suele abrirse en estéreo aunque el emisor mande mono."""

    channels = 2
    source_channels = 1

    def test_ping_does_not_inject_audio(self) -> None:
        self._ping()

        self.assert_no_audio_yet()

    def test_mono_is_duplicated_in_the_output(self) -> None:
        packets = [audio_packet(seed) for seed in (0, 60)]
        payload = b"".join(packets)
        expected = b"".join(
            payload[index : index + 2] * 2
            for index in range(0, len(payload), 2)
        )

        self._ping()
        for packet in packets:
            self._send(packet)

        rendered = self._drain(len(expected))

        self.assertEqual(rendered, expected)
        self.assertEqual(self.player.dropped_bytes, 0)


class StereoPassthroughTest(EndToEndFixture):
    channels = 2
    source_channels = 2

    def test_stereo_payload_is_not_duplicated(self) -> None:
        payload = audio_packet(seed=5)

        self._ping()
        self._send(payload)

        rendered = self._drain(len(payload))

        self.assertEqual(rendered, payload)


if __name__ == "__main__":
    unittest.main()
