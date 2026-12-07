"""Síntesis de voz con SAPI (Windows) y envío del resultado a VB-CABLE."""

from __future__ import annotations

import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from audio.playback import play_wav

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


def send_text(text: str, device: int, sample_rate: int, channels: int) -> None:
    """Sintetiza `text` y lo reproduce por el dispositivo de salida."""
    with tempfile.TemporaryDirectory(prefix="vb-cable-") as temp_dir:
        wav_path = Path(temp_dir) / "voz.wav"
        synthesize_wav(text, wav_path, sample_rate)
        play_wav(wav_path, device, channels)
