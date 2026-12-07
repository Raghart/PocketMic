"""Receptor de audio: escucha al emisor por UDP y reproduce en VB-CABLE."""

from __future__ import annotations

import argparse
import sys

import sounddevice as sd

from audio import tts
from audio.playback import CableStreamPlayer
from audio.vb_cable import list_output_devices, resolve_cable_output
from net.udp_receiver import UdpAudioReceiver
from protocol import SAMPLE_RATE

DEFAULT_PORT = 5005


def _configure_output_encoding() -> None:
    """Evita que los acentos se vean mal al redirigir la salida desde WSL."""
    for stream in (sys.stdout, sys.stderr):
        if not stream.isatty() and hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")


def _parse_port(value: str) -> int:
    try:
        port = int(value)
    except ValueError as error:
        raise argparse.ArgumentTypeError("el puerto debe ser un número entero") from error
    if not 1 <= port <= 65535:
        raise argparse.ArgumentTypeError("el puerto debe estar entre 1 y 65535")
    return port


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=(
            "Escucha el audio que envía el emisor por UDP y lo reproduce en "
            "VB-CABLE. También puede sintetizar texto con la voz de Windows."
        ),
    )
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument(
        "-t",
        "--text",
        help=(
            "Sintetiza y reproduce una sola frase en VB-CABLE en lugar de "
            "escuchar al emisor."
        ),
    )
    mode.add_argument(
        "--listen",
        action="store_true",
        help="Escucha al emisor por UDP (modo predeterminado).",
    )
    parser.add_argument(
        "-l",
        "--list-devices",
        action="store_true",
        help="Lista los dispositivos de salida y termina.",
    )
    parser.add_argument(
        "--host",
        default="0.0.0.0",
        help="Interfaz local donde escuchar (predeterminado: todas).",
    )
    parser.add_argument(
        "-p",
        "--port",
        type=_parse_port,
        default=DEFAULT_PORT,
        help=f"Puerto UDP donde escuchar (predeterminado: {DEFAULT_PORT}).",
    )
    return parser


def _run_text(text: str) -> int:
    try:
        device, sample_rate, channels = resolve_cable_output()
        info = sd.query_devices(device)
    except (RuntimeError, sd.PortAudioError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1

    print(f"Salida: {info['name']} (índice {device})")
    print(f"Formato: {sample_rate} Hz, {channels} canal(es)")

    try:
        tts.send_text(text, device, sample_rate, channels)
    except (RuntimeError, sd.PortAudioError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1

    print("Enviado.")
    return 0


def _run_listener(host: str, port: int) -> int:
    try:
        device, sample_rate, channels = resolve_cable_output(
            required_sample_rate=SAMPLE_RATE,
        )
        info = sd.query_devices(device)
    except (RuntimeError, sd.PortAudioError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1

    print(f"Salida: {info['name']} (índice {device})")
    print(f"Formato: {sample_rate} Hz, {channels} canal(es)")

    player = CableStreamPlayer(
        device=device,
        sample_rate=sample_rate,
        channels=channels,
    )

    try:
        player.start()
        receiver = UdpAudioReceiver(player, host=host, port=port)
    except (RuntimeError, OSError, sd.PortAudioError) as error:
        player.close()
        print(f"Error: {error}", file=sys.stderr)
        return 1

    print(f"Escuchando al emisor en {receiver.address[0]}:{receiver.address[1]}")

    try:
        receiver.serve_forever()
    except KeyboardInterrupt:
        print()
    except (RuntimeError, OSError, sd.PortAudioError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1
    finally:
        receiver.close()
        player.close()

    player.report()
    return 0


def main(argv: list[str] | None = None) -> int:
    _configure_output_encoding()
    args = build_parser().parse_args(argv)

    if args.list_devices:
        list_output_devices()
        return 0

    if args.text:
        return _run_text(args.text)

    return _run_listener(args.host, args.port)


if __name__ == "__main__":
    raise SystemExit(main())
