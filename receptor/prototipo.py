from __future__ import annotations

import argparse
import array
import os
import shutil
import subprocess
import sys
import tempfile
import time
import wave
from pathlib import Path
from typing import Any

import sounddevice as sd

# SAPI no admite cualquier frecuencia: nos limitamos a las habituales.
SAPI_SAMPLE_RATES = (48000, 44100)

# Un poco de silencio ayuda a que Handy detecte el principio y el final.
LEADING_SILENCE_SECONDS = 0.25
TRAILING_SILENCE_SECONDS = 0.40

SAMPLE_WIDTH_BYTES = 2  # PCM de 16 bits.

# El texto y las rutas se pasan por variables de entorno para no tener que
# escaparlos dentro del script de PowerShell.
SAPI_SCRIPT = r"""
Add-Type -AssemblyName System.Speech

$format = [System.Speech.AudioFormat.SpeechAudioFormatInfo]::new(
    [int]$env:PROTO_TTS_RATE,
    [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen,
    [System.Speech.AudioFormat.AudioChannel]::Mono
)

$synth = [System.Speech.Synthesis.SpeechSynthesizer]::new()
try {
    $synth.SetOutputToWaveFile($env:PROTO_TTS_OUT, $format)
    $synth.Speak($env:PROTO_TTS_TEXT)
}
finally {
    $synth.Dispose()
}
"""


def _looks_like_cable(name: str) -> bool:
    """True si el nombre corresponde a la entrada de VB-CABLE."""
    name = name.casefold()
    return (
        "cable input" in name
        or "vb-audio point" in name
        or ("vb-audio" in name and "cable" in name)
    )


def list_output_devices() -> None:
    """Imprime los dispositivos de salida disponibles y sus índices."""
    default_output = -1
    if isinstance(sd.default.device, (tuple, list)) and len(sd.default.device) > 1:
        default_output = sd.default.device[1]

    print("Dispositivos de salida:")
    for index, info in enumerate(sd.query_devices()):
        if info["max_output_channels"] <= 0:
            continue

        markers = []
        if _looks_like_cable(info["name"]):
            markers.append("VB-CABLE")
        if index == default_output:
            markers.append("predeterminado")
        suffix = f" [{', '.join(markers)}]" if markers else ""

        rate = float(info["default_samplerate"])
        print(
            f"  {index:>3}  {info['name']}{suffix} "
            f"({rate:.0f} Hz, {info['max_output_channels']} canales)"
        )


def _find_output_device(fragment: str) -> int | None:
    """Busca un dispositivo de salida cuyo nombre contenga `fragment`."""
    fragment = fragment.casefold()
    for index, info in enumerate(sd.query_devices()):
        if info["max_output_channels"] <= 0:
            continue
        if fragment in info["name"].casefold():
            return index
    return None


def _find_cable_output_device() -> int | None:
    """Busca el dispositivo de reproducción de VB-CABLE."""
    for index, info in enumerate(sd.query_devices()):
        if info["max_output_channels"] <= 0:
            continue
        if _looks_like_cable(info["name"]):
            return index
    return None


def resolve_output_device(spec: str | None) -> int:
    """Devuelve el índice del dispositivo de salida a usar."""
    if spec is None:
        device = _find_cable_output_device()
        if device is None:
            raise RuntimeError(
                "No encontré 'CABLE Input'. Instala VB-CABLE o usa "
                "--list-devices y --device para elegir una salida."
            )
        return device

    try:
        device = int(spec)
    except ValueError:
        device = _find_output_device(spec)
        if device is None:
            raise RuntimeError(
                f"No encontré un dispositivo de salida que coincida con {spec!r}."
            )

    info = sd.query_devices(device)
    if info["max_output_channels"] <= 0:
        raise RuntimeError(f"El dispositivo {device} no es un dispositivo de salida.")
    return device


def pick_playback_format(device: int) -> tuple[int, int]:
    """Elige frecuencia y canales que el dispositivo acepte y SAPI soporte."""
    info = sd.query_devices(device)
    channels = 2 if info["max_output_channels"] >= 2 else 1
    default_rate = int(round(float(info["default_samplerate"])))

    candidates = sorted(SAPI_SAMPLE_RATES, key=lambda rate: abs(rate - default_rate))
    for rate in candidates:
        try:
            sd.check_output_settings(
                device=device,
                samplerate=rate,
                channels=channels,
                dtype="int16",
            )
        except sd.PortAudioError:
            continue
        return rate, channels

    raise RuntimeError(
        "El dispositivo no acepta 48000 ni 44100 Hz. Revisa el formato de "
        "'CABLE Input' en la configuración de sonido de Windows."
    )


def synthesize_wav(text: str, wav_path: Path, sample_rate: int) -> None:
    """Genera un WAV mono con la voz de Windows (SAPI)."""
    powershell = shutil.which("powershell") or shutil.which("pwsh")
    if powershell is None:
        raise RuntimeError("No encontré PowerShell para usar la voz de Windows.")

    env = os.environ.copy()
    env["PROTO_TTS_TEXT"] = text
    env["PROTO_TTS_OUT"] = str(wav_path)
    env["PROTO_TTS_RATE"] = str(sample_rate)

    result = subprocess.run(
        [
            powershell,
            "-NoProfile",
            "-NonInteractive",
            "-Command",
            SAPI_SCRIPT,
        ],
        env=env,
        capture_output=True,
        text=True,
        check=False,
    )

    if result.returncode != 0 or not wav_path.is_file():
        detail = (result.stderr or result.stdout or "sin detalle").strip()
        raise RuntimeError(f"La síntesis de voz falló: {detail}")


def _convert_channels(data: bytes, source: int, target: int) -> bytes:
    """Duplica audio mono a los canales que espera el dispositivo."""
    if source == target:
        return data
    if source != 1:
        raise RuntimeError(f"No sé convertir audio de {source} canales a {target}.")

    samples = array.array("h")
    samples.frombytes(data)
    if sys.byteorder != "little":
        samples.byteswap()

    converted = array.array("h", bytes(len(samples) * target * SAMPLE_WIDTH_BYTES))
    for channel in range(target):
        converted[channel::target] = samples

    if sys.byteorder != "little":
        converted.byteswap()
    return converted.tobytes()


def play_wav(wav_path: Path, device: int, channels: int) -> None:
    """Reproduce un WAV por el dispositivo indicado, esperando a que termine."""
    with wave.open(str(wav_path), "rb") as wav_file:
        if wav_file.getsampwidth() != SAMPLE_WIDTH_BYTES:
            raise RuntimeError("Se esperaba audio PCM de 16 bits.")
        sample_rate = wav_file.getframerate()
        source_channels = wav_file.getnchannels()
        data = wav_file.readframes(wav_file.getnframes())

    data = _convert_channels(data, source_channels, channels)

    frame_bytes = SAMPLE_WIDTH_BYTES * channels
    leading = bytes(int(sample_rate * LEADING_SILENCE_SECONDS) * frame_bytes)
    trailing = bytes(int(sample_rate * TRAILING_SILENCE_SECONDS) * frame_bytes)
    audio = leading + data + trailing

    # WDM-KS (el host API con el que suele aparecer VB-CABLE) no soporta la
    # API de escritura bloqueante, así que alimentamos el stream por callback.
    position = 0
    total = len(audio)

    def callback(
        outdata: Any,
        _frames: int,
        _time_info: Any,
        status: sd.CallbackFlags,
    ) -> None:
        nonlocal position

        if status:
            print(f"Advertencia de audio: {status}", file=sys.stderr)

        end = min(position + len(outdata), total)
        chunk = audio[position:end]
        outdata[: len(chunk)] = chunk
        if len(chunk) < len(outdata):
            outdata[len(chunk) :] = bytes(len(outdata) - len(chunk))
        position += len(chunk)

    with sd.RawOutputStream(
        samplerate=sample_rate,
        channels=channels,
        dtype="int16",
        device=device,
        callback=callback,
    ) as stream:
        expected_seconds = total / (sample_rate * frame_bytes)
        deadline = time.monotonic() + expected_seconds + 5.0
        while position < total and time.monotonic() < deadline:
            time.sleep(0.05)
        # Deja que PortAudio termine de reproducir lo que queda en el buffer.
        time.sleep(float(stream.latency) + 0.3)


def send_text(text: str, device: int, sample_rate: int, channels: int) -> None:
    """Sintetiza `text` y lo reproduce por el dispositivo de salida."""
    with tempfile.TemporaryDirectory(prefix="vb-cable-") as temp_dir:
        wav_path = Path(temp_dir) / "voz.wav"
        synthesize_wav(text, wav_path, sample_rate)
        play_wav(wav_path, device, channels)


def _configure_output_encoding() -> None:
    """Evita que los acentos se vean mal al redirigir la salida desde WSL."""
    for stream in (sys.stdout, sys.stderr):
        if not stream.isatty() and hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Envía texto convertido en voz a VB-CABLE con sounddevice.",
    )
    parser.add_argument(
        "-t",
        "--text",
        help="Texto a enviar una sola vez. Sin esta opción se pide por consola.",
    )
    parser.add_argument(
        "-d",
        "--device",
        help="Índice o parte del nombre del dispositivo de salida.",
    )
    parser.add_argument(
        "-l",
        "--list-devices",
        action="store_true",
        help="Lista los dispositivos de salida y termina.",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    _configure_output_encoding()
    args = build_parser().parse_args(argv)

    if args.list_devices:
        list_output_devices()
        return 0

    try:
        device = resolve_output_device(args.device)
        info = sd.query_devices(device)
        sample_rate, channels = pick_playback_format(device)
    except (RuntimeError, sd.PortAudioError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1

    print(f"Salida: {info['name']} (índice {device})")
    print(f"Formato: {sample_rate} Hz, {channels} canal(es)")

    try:
        if args.text:
            send_text(args.text, device, sample_rate, channels)
            print("Enviado.")
            return 0

        print("Escribe una palabra o frase por línea. Enter vacío para salir.")
        while True:
            try:
                text = input("> ").strip()
            except (EOFError, KeyboardInterrupt):
                print()
                break
            if not text:
                break
            send_text(text, device, sample_rate, channels)
            print("Enviado.")
    except KeyboardInterrupt:
        print()
    except (RuntimeError, sd.PortAudioError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
