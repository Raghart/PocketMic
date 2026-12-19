"""Prueba el único punto de entrada del receptor."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tests._support import FakeRawOutputStream  # noqa: F401  (instala el doble)

import receptor


class ListenerTest(unittest.TestCase):
    def test_listen_uses_the_protocol_defaults_and_closes_resources(self) -> None:
        player = mock.Mock()
        receiver = mock.Mock()
        receiver.address = ("0.0.0.0", receptor.DEFAULT_PORT)

        with mock.patch.object(
            receptor,
            "resolve_cable_output",
            return_value=(3, 48000, 2),
        ):
            with mock.patch.object(
                receptor.sd,
                "query_devices",
                return_value={"name": "CABLE Input"},
            ):
                with mock.patch.object(
                    receptor,
                    "CableStreamPlayer",
                    return_value=player,
                ) as player_cls:
                    with mock.patch.object(
                        receptor,
                        "UdpAudioReceiver",
                        return_value=receiver,
                    ) as receiver_cls:
                        receptor._listen()

        player_cls.assert_called_once_with(
            device=3,
            sample_rate=48000,
            channels=2,
        )
        receiver_cls.assert_called_once_with(
            player,
            host="0.0.0.0",
            port=receptor.DEFAULT_PORT,
        )
        player.start.assert_called_once_with()
        receiver.serve_forever.assert_called_once_with()
        receiver.close.assert_called_once_with()
        player.close.assert_called_once_with()
        player.report.assert_called_once_with()

    def test_listen_closes_resources_when_reception_fails(self) -> None:
        player = mock.Mock()
        receiver = mock.Mock()
        receiver.address = ("0.0.0.0", receptor.DEFAULT_PORT)
        receiver.serve_forever.side_effect = OSError("socket roto")

        with mock.patch.object(
            receptor,
            "resolve_cable_output",
            return_value=(3, 48000, 2),
        ):
            with mock.patch.object(
                receptor.sd,
                "query_devices",
                return_value={"name": "CABLE Input"},
            ):
                with mock.patch.object(
                    receptor,
                    "CableStreamPlayer",
                    return_value=player,
                ):
                    with mock.patch.object(
                        receptor,
                        "UdpAudioReceiver",
                        return_value=receiver,
                    ):
                        with self.assertRaises(OSError):
                            receptor._listen()

        receiver.close.assert_called_once_with()
        player.close.assert_called_once_with()
        player.report.assert_called_once_with()


class EntryPointTest(unittest.TestCase):
    def test_clean_run_returns_zero(self) -> None:
        with mock.patch.object(receptor, "configure_logging") as configure:
            with mock.patch.object(receptor, "_listen"):
                result = receptor.main()

        self.assertEqual(result, 0)
        configure.assert_called_once_with()

    def test_keyboard_interrupt_ends_cleanly(self) -> None:
        with mock.patch.object(receptor, "configure_logging"):
            with mock.patch.object(receptor, "_listen", side_effect=KeyboardInterrupt):
                result = receptor.main()

        self.assertEqual(result, 0)

    def test_fatal_error_opens_a_dialog_and_fails(self) -> None:
        with mock.patch.object(receptor, "configure_logging"):
            with mock.patch.object(
                receptor,
                "_listen",
                side_effect=RuntimeError("sin VB-CABLE"),
            ):
                with mock.patch.object(receptor, "_show_error") as show_error:
                    result = receptor.main()

        self.assertEqual(result, 1)
        show_error.assert_called_once_with("sin VB-CABLE")


if __name__ == "__main__":
    unittest.main()
