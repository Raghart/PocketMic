# AGENTS.md — Receptor (Python/Windows)

Aplicación de Windows que escucha al emisor por UDP y reproduce el PCM en
VB-CABLE. Tiene una versión de desarrollo por consola y una versión de
producción para empaquetar como `.exe`. Contexto general y contrato de
protocolo: [`../AGENTS.md`](../AGENTS.md) y [`../README.md`](../README.md). Aquí
solo el detalle del receptor.

## Estructura

| Archivo | Responsabilidad |
| --- | --- |
| `receptor.py` | Punto de entrada de desarrollo: argumentos CLI y orquestación de modos. |
| `production.py` | Punto de entrada silencioso para el `.exe` oficial; sin CLI ni logs. |
| `receptor.spec` | Configuración de PyInstaller: un único `.exe` sin consola. |
| `build_exe.ps1` | Script de Windows que genera `dist/CellphoneSpeakerReceptor.exe`. |
| `protocol.py` | Constantes del protocolo. Espejo de `mobile_emisor/lib/audio/audio_protocol.dart`. |
| `audio/vb_cable.py` | Busca, ordena, valida y elige la salida de VB-CABLE. |
| `audio/playback.py` | `play_audio_bytes` (reproducción puntual) y `CableStreamPlayer` (flujo continuo con búfer). |
| `audio/tts.py` | Síntesis SAPI vía PowerShell y reproducción del WAV. |
| `net/udp_receiver.py` | Socket UDP, respuesta a `CSPKPING` y entrega del PCM al reproductor. |
| `tests/` | Tests locales con `sounddevice` simulado. |

## Flujo de datos

Hay dos puntos de entrada: `receptor.py` para desarrollo y `production.py` para
el ejecutable oficial. Ambos reutilizan los mismos módulos de audio y red.

1. `receptor.py` elige modo: `--list-devices`, `--text` (TTS) o escucha
   (predeterminado). `production.py` solo escucha, sin argumentos.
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
   reproductor y las estadísticas; en desarrollo registra `Emisor conectado`.
6. `close()` cierra el socket; en desarrollo imprime `Recepción terminada` con
   el resumen.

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
- **Logs:** el sondeo no debe inyectar audio. En desarrollo, el primer paquete
  se registra y luego se resume cada 2 s; mantén esos mensajes porque son la
  señal de éxito del flujo real. En producción `production.py` pasa un log vacío
  y redirige `stdout`/`stderr` a `os.devnull`: no escribe nada. Si no puede
  arrancar, muestra un `MessageBox` nativo de Windows con el error.
- **TTS:** `--text` sintetiza a un WAV temporal con PowerShell y lo reproduce;
  el texto y rutas se pasan por variables de entorno (`PROTO_TTS_*`) para evitar
  escapado en PowerShell.
- **WSL:** el receptor debe ejecutarse con el Python de Windows (`py.exe -3.12`)
  porque WSL no abre los dispositivos de audio de Windows. Los tests sí corren
  en WSL/Linux.

## Versión de producción (`.exe`)

`production.py` es la versión ligera: escucha en `0.0.0.0:5005`, reproduce en
VB-CABLE y no escribe en consola. Está pensada para distribuirse como un único
`.exe` sin ventana de consola. No sustituye a `receptor.py`, que sigue siendo la
versión de desarrollo para probar con el emisor.

El empaquetado se prepara con PyInstaller y **no** se genera al ejecutar los
tests. En Windows:

```powershell
py -3.12 -m pip install pyinstaller
cd receptor
.\build_exe.ps1
```

El resultado queda en `receptor/dist/CellphoneSpeakerReceptor.exe`. El spec
incluye `sounddevice` y `_sounddevice_data` para que la DLL de PortAudio viaje
dentro del ejecutable. `build/` y `dist/` están ignorados por git.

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
underflow, reset), conversión de canales, flujo extremo a extremo con salida
simulada y el silencio/errores del punto de entrada de producción. El CLI, las
opciones de desarrollo y el empaquetado real con PyInstaller no están cubiertos.

Prueba real: arranca la versión de desarrollo con el Python de Windows, ejecuta
el emisor y comprueba en consola `Emisor conectado` y `Audio recibido: primer
paquete...`. En producción no hay mensajes: comprueba el audio en la aplicación
que escucha `CABLE Output`. `--list-devices` ayuda a diagnosticar índices y
nombres de dispositivos.
