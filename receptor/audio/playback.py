"""Reproducción de PCM en las salidas de audio de Windows (VB-CABLE)."""

from __future__ import annotations

import array
import sys
import threading
import time
import wave
from pathlib import Path
from typing import Any

import sounddevice as sd

from protocol import SAMPLE_WIDTH_BYTES

# Un poco de silencio ayuda a que otra aplicación detecte el principio y el final.
LEADING_SILENCE_SECONDS = 0.25
TRAILING_SILENCE_SECONDS = 0.40

# Duración del silencio con el que comprobamos que VB-CABLE puede reproducir.
PROBE_DURATION_SECONDS = 0.10

# Ajustes del flujo continuo que alimenta la recepción UDP.
PREBUFFER_SECONDS = 0.10
MAX_BUFFER_SECONDS = 0.50


def convert_channels(data: bytes, source: int, target: int) -> bytes:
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


def play_audio_bytes(
    audio: bytes,
    *,
    device: int,
    sample_rate: int,
    channels: int,
) -> None:
    """Reproduce PCM de 16 bits y falla si VB-CABLE no consume todo el audio."""
    total = len(audio)
    if total == 0:
        raise RuntimeError("No hay audio para reproducir.")

    position = 0
    underflow = threading.Event()
    finished = threading.Event()

    def callback(
        outdata: Any,
        _frames: int,
        _time_info: Any,
        status: sd.CallbackFlags,
    ) -> None:
        nonlocal position

        if status:
            if status.output_underflow:
                underflow.set()
            elif not status.priming_output:
                print(f"Advertencia de audio: {status}", file=sys.stderr)

        end = min(position + len(outdata), total)
        chunk = audio[position:end]
        outdata[: len(chunk)] = chunk
        if len(chunk) < len(outdata):
            outdata[len(chunk) :] = bytes(len(outdata) - len(chunk))
        position += len(chunk)

        if position >= total:
            finished.set()

    # WDM-KS (el host API con el que suele aparecer VB-CABLE) no soporta la
    # API de escritura bloqueante, así que alimentamos el stream por callback.
    frame_bytes = SAMPLE_WIDTH_BYTES * channels
    expected_seconds = total / (sample_rate * frame_bytes)

    with sd.RawOutputStream(
        samplerate=sample_rate,
        channels=channels,
        dtype="int16",
        device=device,
        callback=callback,
    ) as stream:
        if not finished.wait(expected_seconds + 5.0):
            raise RuntimeError(
                "VB-CABLE dejó de responder mientras reproducía el audio."
            )
        # Deja que PortAudio termine de reproducir lo que queda en el buffer.
        time.sleep(float(stream.latency) + 0.3)

    if underflow.is_set():
        raise RuntimeError(
            "VB-CABLE sufrió un desbordamiento de salida (output underflow) "
            "durante la reproducción."
        )


def play_wav(wav_path: Path, device: int, channels: int) -> None:
    """Reproduce un WAV por VB-CABLE, esperando a que termine."""
    with wave.open(str(wav_path), "rb") as wav_file:
        if wav_file.getsampwidth() != SAMPLE_WIDTH_BYTES:
            raise RuntimeError("Se esperaba audio PCM de 16 bits.")
        sample_rate = wav_file.getframerate()
        source_channels = wav_file.getnchannels()
        data = wav_file.readframes(wav_file.getnframes())

    data = convert_channels(data, source_channels, channels)

    frame_bytes = SAMPLE_WIDTH_BYTES * channels
    leading = bytes(int(sample_rate * LEADING_SILENCE_SECONDS) * frame_bytes)
    trailing = bytes(int(sample_rate * TRAILING_SILENCE_SECONDS) * frame_bytes)

    play_audio_bytes(
        leading + data + trailing,
        device=device,
        sample_rate=sample_rate,
        channels=channels,
    )


class CableStreamPlayer:
    """Reproduce un flujo PCM continuo por VB-CABLE.

    A diferencia de `play_audio_bytes`, el stream se abre una sola vez y se
    alimenta desde un búfer interno. La recepción UDP deja ahí cada paquete y
    PortAudio lo consume desde su propio hilo.
    """

    def __init__(
        self,
        *,
        device: int,
        sample_rate: int,
        channels: int,
        source_channels: int = 1,
        prebuffer_seconds: float = PREBUFFER_SECONDS,
        max_buffer_seconds: float = MAX_BUFFER_SECONDS,
    ) -> None:
        self._device = device
        self._sample_rate = sample_rate
        self._channels = channels
        self._source_channels = source_channels
        self._frame_bytes = SAMPLE_WIDTH_BYTES * channels

        self._prebuffer_bytes = int(sample_rate * prebuffer_seconds) * self._frame_bytes
        self._max_buffer_bytes = int(sample_rate * max_buffer_seconds) * self._frame_bytes

        self._buffer = bytearray()
        self._lock = threading.Lock()
        self._stream: sd.RawOutputStream | None = None
        self._primed = False
        self._underflows = 0
        self._dropped_bytes = 0

    @property
    def underflows(self) -> int:
        """Veces que PortAudio pidió audio y el búfer estaba vacío."""
        return self._underflows

    @property
    def dropped_bytes(self) -> int:
        """Bytes descartados por acumular demasiado retraso."""
        return self._dropped_bytes

    def start(self) -> None:
        """Abre el stream de salida. Se llama una vez antes de recibir audio."""
        if self._stream is not None:
            return

        self._stream = sd.RawOutputStream(
            samplerate=self._sample_rate,
            channels=self._channels,
            dtype="int16",
            device=self._device,
            callback=self._callback,
        )
        self._stream.start()

    def write(self, audio: bytes) -> None:
        """Encola un bloque PCM mono del tamaño que sea."""
        if not audio:
            return

        data = convert_channels(audio, self._source_channels, self._channels)

        with self._lock:
            self._buffer.extend(data)

            overflow = len(self._buffer) - self._max_buffer_bytes
            if overflow > 0:
                # Descarta los frames más antiguos para no acumular latencia.
                overflow -= overflow % self._frame_bytes
                if overflow > 0:
                    del self._buffer[:overflow]
                    self._dropped_bytes += overflow

            if not self._primed and len(self._buffer) >= self._prebuffer_bytes:
                self._primed = True

    def reset(self) -> None:
        """Vacía el búfer (por ejemplo, al empezar una transmisión nueva)."""
        with self._lock:
            self._buffer.clear()
            self._primed = False

    def close(self) -> None:
        """Cierra el stream y descarta lo que quede pendiente."""
        stream = self._stream
        self._stream = None
        if stream is not None:
            stream.stop()
            stream.close()

        with self._lock:
            self._buffer.clear()
            self._primed = False

    def report(self) -> None:
        """Resume posibles problemas del flujo continuo al terminar."""
        if self._dropped_bytes:
            print(
                "Advertencia: descarté "
                f"{self._dropped_bytes} bytes de audio por retraso acumulado.",
                file=sys.stderr,
            )
        if self._underflows:
            print(
                "Advertencia: el búfer se quedó vacío "
                f"{self._underflows} veces durante la recepción.",
                file=sys.stderr,
            )

    def _callback(
        self,
        outdata: Any,
        _frames: int,
        _time_info: Any,
        status: sd.CallbackFlags,
    ) -> None:
        if status and status.output_underflow:
            self._underflows += 1

        with self._lock:
            # Hasta tener el prebúfer lleno se envía silencio para amortiguar
            # el jitter de la red.
            count = 0
            if self._primed and self._buffer:
                count = min(len(outdata), len(self._buffer))
                outdata[:count] = self._buffer[:count]
                del self._buffer[:count]

            if count < len(outdata):
                outdata[count:] = bytes(len(outdata) - count)
                if self._primed:
                    self._underflows += 1
