"""Constantes del protocolo compartido con el emisor.

Se mantienen en espejo de `mobile_emisor/lib/audio/audio_protocol.dart`.
"""

from __future__ import annotations

# Formato del audio: PCM de 16 bits con signo, mono, 48 kHz, sin cabecera.
SAMPLE_RATE = 48000
CHANNELS = 1
BITS_PER_SAMPLE = 16
SAMPLE_WIDTH_BYTES = BITS_PER_SAMPLE // 8

# Cada datagrama UDP transporta 20 ms de audio (1920 bytes).
PACKET_DURATION_MS = 20
BYTES_PER_PACKET = (
    SAMPLE_RATE
    * PACKET_DURATION_MS
    // 1000
    * CHANNELS
    * SAMPLE_WIDTH_BYTES
)

# Puerto UDP fijo del receptor, para el sondeo y el audio.
DEFAULT_PORT = 5005

# Sondeo de disponibilidad del emisor y su respuesta.
PING_PACKET = b"CSPKPING"
PONG_PACKET = b"CSPKPONG"

# El emisor repite el sondeo mientras transmite para detectar la pérdida de
# conexión. El receptor ya responde `PONG_PACKET`, así que solo se documentan.
HEARTBEAT_INTERVAL_MS = 1000
HEARTBEAT_TIMEOUT_MS = 3000
