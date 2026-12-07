"""Prueba el búfer continuo que alimenta VB-CABLE, sin abrir audio real."""

from __future__ import annotations

import struct
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tests._support import FakeRawOutputStream

from audio.playback import CableStreamPlayer, convert_channels


def samples(values: list[int]) -> bytes:
    return struct.pack(f"<{len(values)}h", *values)


def unpack(data: bytes) -> tuple[int, ...]:
    return struct.unpack(f"<{len(data) // 2}h", data)


class ConvertChannelsTest(unittest.TestCase):
    def test_mono_is_duplicated_to_stereo(self) -> None:
        stereo = convert_channels(samples([1, -2, 3]), source=1, target=2)

        self.assertEqual(unpack(stereo), (1, 1, -2, -2, 3, 3))

    def test_same_channel_count_returns_the_same_bytes(self) -> None:
        data = samples([4, 5])

        self.assertEqual(convert_channels(data, source=2, target=2), data)

    def test_unsupported_conversion_is_rejected(self) -> None:
        with self.assertRaises(RuntimeError):
            convert_channels(samples([1, 2]), source=2, target=1)


class CableStreamPlayerTest(unittest.TestCase):
    def setUp(self) -> None:
        FakeRawOutputStream.instances.clear()

    def make_player(
        self,
        *,
        sample_rate: int = 1000,
        channels: int = 1,
        source_channels: int = 1,
        prebuffer_seconds: float = 0.0,
        max_buffer_seconds: float = 1.0,
    ) -> CableStreamPlayer:
        player = CableStreamPlayer(
            device=0,
            sample_rate=sample_rate,
            channels=channels,
            source_channels=source_channels,
            prebuffer_seconds=prebuffer_seconds,
            max_buffer_seconds=max_buffer_seconds,
        )
        player.start()
        return player

    def current_stream(self) -> FakeRawOutputStream:
        self.assertTrue(FakeRawOutputStream.instances)
        return FakeRawOutputStream.instances[-1]

    def test_start_opens_the_stream_with_the_requested_format(self) -> None:
        player = self.make_player(sample_rate=48000, channels=2)
        stream = self.current_stream()

        self.assertTrue(stream.started)
        self.assertEqual(stream.samplerate, 48000)
        self.assertEqual(stream.channels, 2)
        self.assertEqual(stream.dtype, "int16")

        player.close()
        self.assertTrue(stream.stopped)
        self.assertTrue(stream.closed)

    def test_prebuffer_withholds_audio_until_it_is_full(self) -> None:
        # 1000 Hz, prebúfer de 10 ms, mono => 10 frames (20 bytes).
        player = self.make_player(prebuffer_seconds=0.01)
        stream = self.current_stream()

        player.write(samples([10, 11, 12, 13, 14]))

        silent = stream.render(5)
        self.assertEqual(unpack(silent), (0, 0, 0, 0, 0))

        player.write(samples([15, 16, 17, 18, 19]))

        buffered = stream.render(10)
        self.assertEqual(
            unpack(buffered),
            (10, 11, 12, 13, 14, 15, 16, 17, 18, 19),
        )

    def test_write_converts_mono_to_stereo_before_playing(self) -> None:
        player = self.make_player(channels=2)
        stream = self.current_stream()

        player.write(samples([100, -200]))

        self.assertEqual(unpack(stream.render(2)), (100, 100, -200, -200))

    def test_overflow_drops_the_oldest_audio(self) -> None:
        # 1000 Hz, máximo de 10 ms, mono => 20 bytes; 12 samples son 24 bytes.
        player = self.make_player(max_buffer_seconds=0.01)

        player.write(samples(list(range(12))))

        self.assertEqual(player.dropped_bytes, 4)
        self.assertEqual(
            unpack(self.current_stream().render(10)),
            tuple(range(2, 12)),
        )

    def test_overflow_drops_whole_frames_only(self) -> None:
        # Estéreo: cada frame son 4 bytes. El búfer máximo son 5 frames.
        player = self.make_player(
            channels=2,
            source_channels=2,
            max_buffer_seconds=0.005,
        )
        frames = samples(list(range(14)))  # 7 frames
        data = frames + b"\x00"  # 29 bytes: el sobrante no es múltiplo de frame

        player.write(data)

        self.assertEqual(player.dropped_bytes, 8)
        self.assertEqual(self.current_stream().render(5), data[8:28])

    def test_underflow_is_counted_when_buffer_runs_dry(self) -> None:
        player = self.make_player()
        stream = self.current_stream()

        player.write(samples([10, 20]))

        rendered = stream.render(4)  # pide 4 frames, solo hay 2

        self.assertEqual(unpack(rendered), (10, 20, 0, 0))
        self.assertEqual(player.underflows, 1)

    def test_reset_clears_pending_audio_and_priming(self) -> None:
        player = self.make_player()
        stream = self.current_stream()

        player.write(samples([1, 2, 3]))
        player.reset()

        self.assertEqual(unpack(stream.render(3)), (0, 0, 0))

        player.write(samples([7, 8]))
        self.assertEqual(unpack(stream.render(2)), (7, 8))


if __name__ == "__main__":
    unittest.main()
