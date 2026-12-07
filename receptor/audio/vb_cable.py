"""Búsqueda, validación y selección de la salida de VB-CABLE."""

from __future__ import annotations

import sounddevice as sd

from audio.playback import PROBE_DURATION_SECONDS, play_audio_bytes
from protocol import SAMPLE_WIDTH_BYTES

# SAPI no admite cualquier frecuencia: nos limitamos a las habituales.
SAPI_SAMPLE_RATES = (48000, 44100)

# VB-CABLE aparece una vez por cada host API de PortAudio. Preferimos las APIs
# que mejor manejan la reproducción en Windows; el resto solo se prueban si
# las primeras fallan.
HOST_API_PREFERENCE = (
    "Windows WASAPI",
    "Windows WDM-KS",
    "Windows DirectSound",
    "MME",
)


def looks_like_cable(name: str) -> bool:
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
        if looks_like_cable(info["name"]):
            markers.append("VB-CABLE")
        if index == default_output:
            markers.append("predeterminado")
        suffix = f" [{', '.join(markers)}]" if markers else ""

        rate = float(info["default_samplerate"])
        print(
            f"  {index:>3}  {info['name']}{suffix} "
            f"({rate:.0f} Hz, {info['max_output_channels']} canales)"
        )


def find_cable_output_devices() -> list[int]:
    """Devuelve todas las salidas que corresponden a VB-CABLE (una por host API)."""
    candidates = []
    for index, info in enumerate(sd.query_devices()):
        if info["max_output_channels"] <= 0:
            continue
        if looks_like_cable(info["name"]):
            candidates.append(index)
    return candidates


def host_api_name(device: int) -> str:
    """Nombre del host API de PortAudio al que pertenece `device`."""
    info = sd.query_devices(device)
    return str(sd.query_hostapis(info["hostapi"])["name"])


def cable_candidate_rank(device: int) -> int:
    """Ordena las variantes de VB-CABLE según el host API más conveniente."""
    host_api = host_api_name(device)
    for rank, preferred in enumerate(HOST_API_PREFERENCE):
        if preferred in host_api:
            return rank
    return len(HOST_API_PREFERENCE)


def validate_cable_output(device: int, sample_rate: int, channels: int) -> None:
    """Comprueba que el dispositivo es VB-CABLE y que puede reproducir audio."""
    info = sd.query_devices(device)
    if info["max_output_channels"] <= 0:
        raise RuntimeError("no es un dispositivo de salida")
    if not looks_like_cable(info["name"]):
        raise RuntimeError("no es una salida de VB-CABLE")

    play_audio_bytes(
        bytes(int(sample_rate * PROBE_DURATION_SECONDS) * SAMPLE_WIDTH_BYTES * channels),
        device=device,
        sample_rate=sample_rate,
        channels=channels,
    )


def resolve_cable_output(
    required_sample_rate: int | None = None,
) -> tuple[int, int, int]:
    """Elige y valida la salida de VB-CABLE. Falla si no hay una utilizable.

    `required_sample_rate` obliga a usar una frecuencia concreta (por ejemplo,
    la del protocolo UDP). Si es `None`, se elige la más cercana a la del
    dispositivo entre las que SAPI admite.
    """
    candidates = find_cable_output_devices()
    if not candidates:
        raise RuntimeError(
            "No encontré la salida de VB-CABLE ('CABLE Input'). Instala el "
            "driver, activa 'CABLE Input' como dispositivo de reproducción y "
            "revisa --list-devices."
        )

    candidates.sort(key=cable_candidate_rank)
    failures = []
    for device in candidates:
        info = sd.query_devices(device)
        label = f"{info['name']} [{host_api_name(device)}]"
        try:
            sample_rate, channels = pick_playback_format(
                device,
                required_sample_rate=required_sample_rate,
            )
            validate_cable_output(device, sample_rate, channels)
        except (RuntimeError, sd.PortAudioError) as error:
            failures.append(f"  - {label}: {error}")
            continue
        return device, sample_rate, channels

    detail = "\n".join(failures)
    raise RuntimeError(
        "Encontré VB-CABLE, pero no pude comunicarme con 'CABLE Input':\n"
        f"{detail}\n"
        "Revisa que el dispositivo no esté deshabilitado ni en uso por otra "
        "aplicación, y que acepte 48000 o 44100 Hz."
    )


def pick_playback_format(
    device: int,
    required_sample_rate: int | None = None,
) -> tuple[int, int]:
    """Elige frecuencia y canales que el dispositivo acepte y SAPI soporte."""
    info = sd.query_devices(device)
    channels = 2 if info["max_output_channels"] >= 2 else 1

    if required_sample_rate is not None:
        rates = [required_sample_rate]
    else:
        default_rate = int(round(float(info["default_samplerate"])))
        rates = sorted(SAPI_SAMPLE_RATES, key=lambda rate: abs(rate - default_rate))

    for rate in rates:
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

    if required_sample_rate is not None:
        raise RuntimeError(
            f"El dispositivo no acepta {required_sample_rate} Hz, la frecuencia "
            "que usa el emisor."
        )

    raise RuntimeError(
        "El dispositivo no acepta 48000 ni 44100 Hz. Revisa el formato de "
        "'CABLE Input' en la configuración de sonido de Windows."
    )
