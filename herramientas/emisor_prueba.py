"""Emisor de prueba: envía un tono por UDP al receptor.

Simula al emisor Android sin necesidad del teléfono. Hace el mismo sondeo
(`CSPKPING`) y transmite PCM de 16 bits, mono, 48 kHz en paquetes de 20 ms.

Uso (desde la raíz del repositorio):
    py.exe -3.12 herramientas/emisor_prueba.py 192.168.1.50
    python3 herramientas/emisor_prueba.py 127.0.0.1 --duration 5
"""

from __future__ import annotations

import argparse
import math
import socket
import sys
import time
from array import array
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "receptor"))

from protocol import (
    BYTES_PER_PACKET,
    DEFAULT_PORT,
    PING_PACKET,
    PONG_PACKET,
    SAMPLE_RATE,
)

DEFAULT_FREQUENCY = 440.0
DEFAULT_DURATION = 3.0
VOLUME = 0.25
FADE_SECONDS = 0.01
PING_TIMEOUT_SECONDS = 1.0
PING_ATTEMPTS = 3
PACKET_INTERVAL_SECONDS = 0.02


def _parse_port(value: str) -> int:
    try:
        port = int(value)
    except ValueError as error:
        raise argparse.ArgumentTypeError("el puerto debe ser un número entero") from error
    if not 1 <= port <= 65535:
        raise argparse.ArgumentTypeError("el puerto debe estar entre 1 y 65535")
    return port


def build_tone(frequency: float, duration: float) -> bytes:
    """Genera un tono senoidal con pequeñas rampas para evitar chasquidos."""
    total_samples = int(SAMPLE_RATE * duration)
    fade_samples = min(int(SAMPLE_RATE * FADE_SECONDS), total_samples // 2)
    amplitude = 32767 * VOLUME

    samples = array("h")
    for index in range(total_samples):
        value = amplitude * math.sin(2 * math.pi * frequency * index / SAMPLE_RATE)
        if index < fade_samples:
            value *= index / fade_samples
        elif index >= total_samples - fade_samples:
            value *= (total_samples - 1 - index) / fade_samples
        samples.append(int(value))

    if sys.byteorder == "big":
        samples.byteswap()
    return samples.tobytes()


def ping(sock: socket.socket, address: tuple[str, int]) -> bool:
    """Envía el sondeo y confirma que el receptor responde."""
    for attempt in range(1, PING_ATTEMPTS + 1):
        sock.sendto(PING_PACKET, address)
        try:
            data, _ = sock.recvfrom(1024)
        except socket.timeout:
            print(f"Sin respuesta al sondeo ({attempt}/{PING_ATTEMPTS})")
            continue
        if data == PONG_PACKET:
            return True
        print(f"Respuesta inesperada al sondeo: {data!r}")
    return False


def send_audio(sock: socket.socket, address: tuple[str, int], pcm: bytes) -> int:
    """Envía el PCM en paquetes de 20 ms al ritmo real de reproducción."""
    packet_count = len(pcm) // BYTES_PER_PACKET
    deadline = time.monotonic()

    for index in range(packet_count):
        start = index * BYTES_PER_PACKET
        sock.sendto(pcm[start : start + BYTES_PER_PACKET], address)
        deadline += PACKET_INTERVAL_SECONDS
        delay = deadline - time.monotonic()
        if delay > 0:
            time.sleep(delay)

    return packet_count


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Envía un tono de prueba al receptor para verificar el flujo UDP.",
    )
    parser.add_argument("host", help="IP o nombre del receptor.")
    parser.add_argument(
        "-p",
        "--port",
        type=_parse_port,
        default=DEFAULT_PORT,
        help=f"Puerto UDP del receptor (predeterminado: {DEFAULT_PORT}).",
    )
    parser.add_argument(
        "-d",
        "--duration",
        type=float,
        default=DEFAULT_DURATION,
        help=f"Duración del tono en segundos (predeterminado: {DEFAULT_DURATION}).",
    )
    parser.add_argument(
        "-f",
        "--frequency",
        type=float,
        default=DEFAULT_FREQUENCY,
        help=f"Frecuencia del tono en Hz (predeterminado: {DEFAULT_FREQUENCY}).",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    if args.duration <= 0 or args.frequency <= 0:
        print("Error: la duración y la frecuencia deben ser positivas.", file=sys.stderr)
        return 1

    pcm = build_tone(args.frequency, args.duration)

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.settimeout(PING_TIMEOUT_SECONDS)
    try:
        address = (args.host, args.port)
        print(f"Receptor: {args.host}:{args.port}")

        if not ping(sock, address):
            print(
                "Error: el receptor no respondió. Comprueba que está en marcha, "
                "que el puerto coincide y que no hay un firewall bloqueando UDP.",
                file=sys.stderr,
            )
            return 1

        print("Sondeo correcto. Enviando tono...")
        sock.settimeout(None)
        packets = send_audio(sock, address, pcm)
    except OSError as error:
        print(f"Error de red: {error}", file=sys.stderr)
        return 1
    finally:
        sock.close()

    print(f"Listo: {packets} paquetes en {args.duration:.1f} s.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
