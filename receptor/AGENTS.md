# AGENTS.md — Receptor (Python/Windows)

Aplicación de consola que escucha al emisor por UDP y reproduce el PCM en
VB-CABLE. Contexto general y contrato de protocolo: [`../AGENTS.md`](../AGENTS.md)
y [`../README.md`](../README.md). Aquí solo el detalle del receptor.

## Estructura

| Archivo | Responsabilidad |
| --- | --- |
| `receptor.py` | Punto de entrada, argumentos CLI y orquestación de modos. |
| `protocol.py` | Constantes del protocolo. Espejo de `mobile_emisor/lib/audio/audio_protocol.dart`. |
| `audio/vb_cable.py` | Busca, ordena, valida y elige la salida de VB-CABLE. |
| `audio/playback.py` | `play_audio_bytes` (reproducción puntual) y `CableStreamPlayer` (flujo continuo con búfer). |
| `audio/tts.py` | Síntesis SAPI vía PowerShell y reproducción del WAV. |
| `net/udp_receiver.py` | Socket UDP, respuesta a `CSPKPING` y entrega del PCM al reproductor. |
| `tests/` | Tests locales con `sounddevice` simulado. |

## Flujo de datos

1. `main()` elige modo: `--list-devices`, `--text` (TTS) o escucha (predeterminado).
2. Modo escucha: `resolve_cable_output(required_sample_rate=SAMPLE_RATE)` exige
   48 kHz y valida la salida; luego abre `CableStreamPlayer` y `UdpAudioReceiver`.
3. `UdpAudioReceiver.serve_forever()` recibe datagramas con timeout de 0.5 s
   (para atender `close()` aunque no llegue audio). Si el dato es `PING_PACKET`,
   responde `PONG_PACKET` al remitente y no reproduce nada. Esa respuesta sirve
   para el descubrimiento por broadcast y para el latido periódico que el emisor
   envía mientras transmite; no hay que distinguir ambos usos.
4. Solo si `len(data) == BYTES_PER_PACKET` (1920) llama a `player.write()`.
   Cualquier otro tamaño se descarta en silencio.
5. Cambiar de dirección de origen se trata como emisor nuevo: resetea el
   reproductor y las estadísticas, y registra `Emisor conectado`.
6. `close()` cierra el socket e imprime `Recepción terminada` con el resumen.

## Convenciones y puntos delicados del receptor

- **VB-CABLE es obligatorio.** No hay respaldo a la salida física. Si no se
  encuentra `CABLE Input` o falla la validación, el modo termina con error. No
  añadas un fallback silencioso.
- **Selección de dispositivo:** `resolve_cable_output` ordena candidatos por
  `HOST_API_PREFERENCE` (WASAPI → WDM-KS → DirectSound → MME) y prueba cada uno
  reproduciendo 100 ms de silencio como validación.
- **Formato de salida:** `pick_playback_format` usa 2 canales si el dispositivo
  los admite y, en escucha, exige 48 kHz. `convert_channels` duplica mono a
  estéreo; no soporta reducción de canales.
- **Búfer continuo:** `CableStreamPlayer` espera un prebúfer de 100 ms antes de
  sonar, y si supera 500 ms descarta los frames más antiguos para no acumular
  latencia. El callback de PortAudio corre en su hilo: todo acceso al búfer va
  bajo `self._lock`, y los bytes descartados deben ser múltiplos de frame.
- **Reproducción puntual:** `play_audio_bytes` usa callback (WDM-KS no admite
  escritura bloqueante) y falla si detecta underflow.
- **Logs:** el sondeo no debe inyectar audio. El primer paquete se registra y
  luego se resume cada 2 s; mantén esos mensajes porque son la señal de éxito del
  flujo real.
- **TTS:** `--text` sintetiza a un WAV temporal con PowerShell y lo reproduce;
  el texto y rutas se pasan por variables de entorno (`PROTO_TTS_*`) para evitar
  escapado en PowerShell.
- **WSL:** el receptor debe ejecutarse con el Python de Windows (`py.exe -3.12`)
  porque WSL no abre los dispositivos de audio de Windows. Los tests sí corren
  en WSL/Linux.

## Pruebas y verificación

Los tests sustituyen `sounddevice` por un doble en memoria (ver
`tests/_support.py`, que se instala solo al importarlo). Nunca abren VB-CABLE ni
tocan audio real.

```bash
# Windows (recomendado para el receptor)
cd receptor
py.exe -3.12 -m unittest discover -s tests -v
```

Cobertura: sondeo y filtrado UDP, búfer del reproductor (prebúfer, overflow,
underflow, reset), conversión de canales y flujo extremo a extremo con salida
simulada. El CLI y las opciones de desarrollo no están cubiertos.

Prueba real: arranca el receptor con el Python de Windows, ejecuta el emisor y
comprueba en consola `Emisor conectado` y `Audio recibido: primer paquete...`.
`--list-devices` ayuda a diagnosticar índices y nombres de dispositivos.
