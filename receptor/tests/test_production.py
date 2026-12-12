"""Prueba el punto de entrada silencioso de producción."""

from __future__ import annotations

import contextlib
import io
import sys
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tests._support import FakeRawOutputStream  # noqa: F401  (instala el doble)

import production


class ProductionListenerTest(unittest.TestCase):
    def test_listen_uses_the_protocol_defaults_and_closes_resources(self) -> None:
        player = mock.Mock()
        receiver = mock.Mock()

        with mock.patch.object(
            production,
            "resolve_cable_output",
            return_value=(3, 48000, 2),
        ):
            with mock.patch.object(
                production,
                "CableStreamPlayer",
                return_value=player,
            ) as player_cls:
                with mock.patch.object(
                    production,
                    "UdpAudioReceiver",
                    return_value=receiver,
                ) as receiver_cls:
                    production._listen()

        player_cls.assert_called_once_with(
            device=3,
            sample_rate=48000,
            channels=2,
        )
        receiver_cls.assert_called_once_with(
            player,
            host="0.0.0.0",
            port=production.DEFAULT_PORT,
            log=production._discard_log,
        )
        player.start.assert_called_once_with()
        receiver.serve_forever.assert_called_once_with()
        receiver.close.assert_called_once_with()
        player.close.assert_called_once_with()

    def test_listen_closes_resources_when_reception_fails(self) -> None:
        player = mock.Mock()
        receiver = mock.Mock()
        receiver.serve_forever.side_effect = OSError("socket roto")

        with mock.patch.object(
            production,
            "resolve_cable_output",
            return_value=(3, 48000, 2),
        ):
            with mock.patch.object(
                production,
                "CableStreamPlayer",
                return_value=player,
            ):
                with mock.patch.object(
                    production,
                    "UdpAudioReceiver",
                    return_value=receiver,
                ):
                    with self.assertRaises(OSError):
                        production._listen()

        receiver.close.assert_called_once_with()
        player.close.assert_called_once_with()


class ProductionEntryPointTest(unittest.TestCase):
    def test_run_is_silent_while_listening(self) -> None:
        def fake_listen() -> None:
            print("mensaje de estado")
            print("mensaje de error", file=sys.stderr)

        output = io.StringIO()
        with mock.patch.object(production, "_listen", side_effect=fake_listen):
            with contextlib.redirect_stdout(output), contextlib.redirect_stderr(
                output
            ):
                result = production.run()

        self.assertEqual(result, 0)
        self.assertEqual(output.getvalue(), "")

    def test_fatal_error_opens_a_dialog_and_fails(self) -> None:
        with mock.patch.object(
            production,
            "_listen",
            side_effect=RuntimeError("sin VB-CABLE"),
        ):
            with mock.patch.object(production, "_show_error") as show_error:
                result = production.run()

        self.assertEqual(result, 1)
        show_error.assert_called_once_with("sin VB-CABLE")

    def test_keyboard_interrupt_ends_cleanly(self) -> None:
        with mock.patch.object(production, "_listen", side_effect=KeyboardInterrupt):
            result = production.run()

        self.assertEqual(result, 0)


if __name__ == "__main__":
    unittest.main()
