"""Dobles de prueba para ejecutar el receptor sin tocar audio real.

Los tests nunca deben abrir VB-CABLE ni ningún otro dispositivo. Este módulo
sustituye `sounddevice` por una implementación en memoria antes de que los
módulos del receptor lo importen.
"""

from __future__ import annotations

import sys
import types
from pathlib import Path

RECEPTOR_ROOT = Path(__file__).resolve().parents[1]
if str(RECEPTOR_ROOT) not in sys.path:
    sys.path.insert(0, str(RECEPTOR_ROOT))


class FakePortAudioError(Exception):
    """Reemplazo de `sounddevice.PortAudioError`."""


class FakeCallbackFlags:
    """Reemplazo de `sounddevice.CallbackFlags` para simular estados."""

    def __init__(
        self,
        *,
        output_underflow: bool = False,
        priming_output: bool = False,
    ) -> None:
        self.output_underflow = output_underflow
        self.priming_output = priming_output

    def __bool__(self) -> bool:
        return self.output_underflow or self.priming_output

    def __str__(self) -> str:
        return "FakeCallbackFlags()"


class FakeRawOutputStream:
    """Stream de salida que guarda su callback en vez de abrir audio."""

    instances: list["FakeRawOutputStream"] = []

    def __init__(
        self,
        *,
        samplerate: int,
        channels: int,
        dtype: str,
        device: int,
        callback: object,
    ) -> None:
        self.samplerate = samplerate
        self.channels = channels
        self.dtype = dtype
        self.device = device
        self.callback = callback
        self.latency = 0.0
        self.started = False
        self.stopped = False
        self.closed = False
        FakeRawOutputStream.instances.append(self)

    def start(self) -> None:
        self.started = True

    def stop(self) -> None:
        self.stopped = True

    def close(self) -> None:
        self.closed = True

    def render(
        self,
        frames: int,
        *,
        status: FakeCallbackFlags | None = None,
    ) -> bytes:
        """Ejecuta el callback como lo haría PortAudio al pedir `frames`."""
        outdata = bytearray(frames * self.channels * 2)
        self.callback(outdata, frames, None, status or FakeCallbackFlags())
        return bytes(outdata)


def _install_fake_sounddevice() -> None:
    module = types.ModuleType("sounddevice")
    module.RawOutputStream = FakeRawOutputStream
    module.CallbackFlags = FakeCallbackFlags
    module.PortAudioError = FakePortAudioError
    module.default = types.SimpleNamespace(device=(-1, -1))
    module.query_devices = lambda *args, **kwargs: []
    module.query_hostapis = lambda *args, **kwargs: {"name": "Fake"}
    module.check_output_settings = lambda **kwargs: None
    sys.modules["sounddevice"] = module


_install_fake_sounddevice()
