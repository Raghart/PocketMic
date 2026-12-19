# Receptor de audio: escucha al emisor por UDP y reproduce en VB-CABLE.

from __future__ import annotations

import logging
import sys

import sounddevice as sd

from audio.playback import CableStreamPlayer
from audio.vb_cable import resolve_cable_output
from log_config import configure_logging
from net.udp_receiver import UdpAudioReceiver
from protocol import DEFAULT_PORT, SAMPLE_RATE

HOST = "0.0.0.0"

_logger = logging.getLogger(__name__)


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


def _listen() -> None:
    """Abre VB-CABLE y atiende al emisor hasta que el proceso se detenga."""
    device, sample_rate, channels = resolve_cable_output(
        required_sample_rate=SAMPLE_RATE,
    )
    info = sd.query_devices(device)
    _logger.info(
        "Salida VB-CABLE: %s (índice %s), %s Hz, %s canal(es)",
        info["name"],
        device,
        sample_rate,
        channels,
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
        )
        _logger.info(
            "Receptor escuchando en %s:%s",
            receiver.address[0],
            receiver.address[1],
        )
        receiver.serve_forever()
    finally:
        if receiver is not None:
            receiver.close()
        player.close()
        player.report()


def main() -> int:
    """Arranca el receptor y solo avisa al usuario si no puede funcionar."""
    configure_logging()
    _logger.info("Iniciando receptor")
    try:
        _listen()
    except KeyboardInterrupt:
        _logger.info("Receptor detenido por el usuario")
        return 0
    except Exception as error:
        _logger.exception("Error fatal: %s", error)
        _show_error(str(error))
        return 1

    _logger.info("Receptor detenido")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
