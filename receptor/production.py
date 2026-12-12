"""Versión de producción del receptor, pensada para empaquetarse como .exe.

Escucha al emisor por UDP y reproduce en VB-CABLE sin escribir en consola. La
versión de desarrollo (`receptor.py`) conserva los mensajes y las opciones de
línea de comandos para seguir probando con el emisor.
"""

from __future__ import annotations

import contextlib
import os
import sys

from audio.playback import CableStreamPlayer
from audio.vb_cable import resolve_cable_output
from net.udp_receiver import UdpAudioReceiver
from protocol import DEFAULT_PORT, SAMPLE_RATE

HOST = "0.0.0.0"


def _discard_log(_message: str) -> None:
    """La versión de producción no escribe mensajes de estado."""


def _listen() -> None:
    """Abre VB-CABLE y atiende al emisor hasta que el proceso se detenga."""
    device, sample_rate, channels = resolve_cable_output(
        required_sample_rate=SAMPLE_RATE,
    )
    player = CableStreamPlayer(
        device=device,
        sample_rate=sample_rate,
        channels=channels,
    )
    receiver: UdpAudioReceiver | None = None

    try:
        player.start()
        receiver = UdpAudioReceiver(
            player,
            host=HOST,
            port=DEFAULT_PORT,
            log=_discard_log,
        )
        receiver.serve_forever()
    finally:
        if receiver is not None:
            receiver.close()
        player.close()


def _show_error(message: str) -> None:
    """Avisa de un error fatal con un cuadro de diálogo nativo de Windows."""
    if sys.platform != "win32":
        return

    import ctypes

    ctypes.windll.user32.MessageBoxW(
        None,
        message,
        "Cellphone Speaker",
        0x00000010,  # MB_ICONERROR
    )


def run() -> int:
    """Escucha en silencio; solo interrumpe al usuario si no puede arrancar."""
    try:
        with (
            open(os.devnull, "w") as sink,
            contextlib.redirect_stdout(sink),
            contextlib.redirect_stderr(sink),
        ):
            _listen()
    except KeyboardInterrupt:
        return 0
    except Exception as error:
        _show_error(str(error))
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(run())
