# AGENTS.md — Receptor (Python/Windows)

Aplicación de Windows que escucha al emisor por UDP y reproduce el PCM en
VB-CABLE. Hay una única versión: el mismo punto de entrada se ejecuta desde el
código fuente y es el que se empaqueta como `.exe`. Contexto general y
contrato de protocolo: [`../AGENTS.md`](../AGENTS.md) y
[`../README.md`](../README.md). Aquí solo el detalle del receptor.

## Estructura

| Archivo | Responsabilidad |
| --- | --- |
| `receptor.py` | Único punto de entrada: arranca el log, escucha y avisa de errores fatales. |
| `log_config.py` | Configura el log rotativo en `%LOCALAPPDATA%\CellphoneSpeaker\receptor.log`. |
| `receptor.spec` | Configuración de PyInstaller: un único `.exe` sin consola. |
| `build_exe.ps1` | Script de Windows que genera `dist/CellphoneSpeakerReceptor.exe`. |
| `protocol.py` | Constantes del protocolo. Espejo de `mobile_emisor/lib/audio/audio_protocol.dart`. |
| `audio/vb_cable.py` | Busca, ordena, valida y elige la salida de VB-CABLE. |
| `audio/playback.py` | `play_audio_bytes` (validación puntual) y `CableStreamPlayer` (flujo continuo con búfer). |
| `net/udp_receiver.py` | Socket UDP, respuesta a `CSPKPING` y entrega del PCM al reproductor. |
| `tests/` | Tests locales con `sounddevice` simulado. |

## Flujo de datos

1. `receptor.py` configura el log (`log_config.py`) y registra el arranque.
2. `resolve_cable_output(required_sample_rate=SAMPLE_RATE)` exige 48 kHz y
   valida la salida; se registra el dispositivo elegido.
3. Se abre `CableStreamPlayer` y `UdpAudioReceiver` en `0.0.0.0:5005` (fijos,
   sin CLI ni argumentos) y se registra la dirección de escucha.
4. `UdpAudioReceiver.serve_forever()` recibe datagramas con timeout de 0.5 s
   (para atender `close()` aunque no llegue audio). Si el dato es `PING_PACKET`,
   responde `PONG_PACKET` al remitente y no reproduce nada. Esa respuesta sirve
   para el descubrimiento por broadcast y para el latido periódico que el emisor
   envía mientras transmite; no hay que distinguir ambos usos.
5. Solo si `len(data) == BYTES_PER_PACKET` (1920) llama a `player.write()`.
   Cualquier otro tamaño se descarta en silencio.
6. Cambiar de dirección de origen se trata como emisor nuevo: resetea el
   reproductor y registra `Emisor conectado`. Al cambiar de emisor o cerrar se
   registra `Emisor desconectado`.
7. `close()` cierra el socket; al terminar se cierran reproductor y socket y se
   registran las advertencias de búfer (descarte por retraso o underflow).

## Convenciones y puntos delicados del receptor

- **VB-CABLE es obligatorio.** No hay respaldo a la salida física. Si no se
  encuentra `CABLE Input` o falla la validación, el arranque falla. No añadas un
  fallback silencioso.
- **Selección de dispositivo:** `resolve_cable_output` ordena candidatos por
  `HOST_API_PREFERENCE` (WASAPI → WDM-KS → DirectSound → MME) y prueba cada uno
  reproduciendo 100 ms de silencio como validación.
- **Formato de salida:** `pick_playback_format` usa 2 canales si el dispositivo
  los admite y exige 48 kHz. `convert_channels` duplica mono a estéreo; no
  soporta reducción de canales.
- **Búfer continuo:** `CableStreamPlayer` espera un prebúfer de 100 ms antes de
  sonar, y si supera 500 ms descarta los frames más antiguos para no acumular
  latencia. El callback de PortAudio corre en su hilo: todo acceso al búfer va
  bajo `self._lock`, y los bytes descartados deben ser múltiplos de frame.
- **Reproducción puntual:** `play_audio_bytes` usa callback (WDM-KS no admite
  escritura bloqueante) y falla si detecta underflow.
- **Logs:** los eventos importantes van a `receptor.log` con `logging`
  (`INFO`/`WARNING`/`ERROR`). No se registran contadores de paquetes ni bytes
  recibidos: eso era ruido de desarrollo. Se mantienen arranque, dispositivo
  VB-CABLE, dirección de escucha, conexión/desconexión del emisor, fallos al
  responder el sondeo, advertencias de audio y errores fatales con traza. El log
  rota a 1 MB con 3 respaldos. Al ejecutar desde el código fuente se escribe solo
  en consola (no se crea el archivo); el `.exe` empaquetado (`sys.frozen`) escribe
  solo al archivo. Si no puede arrancar, muestra un `MessageBox` nativo de Windows
  con el error.
- **Sin CLI ni TTS:** la única versión solo escucha en `0.0.0.0:5005`; no hay
  argumentos, modo texto ni dependencia de PowerShell.
- **WSL:** el receptor debe ejecutarse con el Python de Windows (`py.exe -3.12`)
  porque WSL no abre los dispositivos de audio de Windows. Los tests sí corren
  en WSL/Linux.

## Empaquetado (`.exe`)

`receptor.py` es también el punto de entrada del `.exe`: sin ventana de consola,
escucha en `0.0.0.0:5005`, reproduce en VB-CABLE y escribe el log en
`%LOCALAPPDATA%\CellphoneSpeaker\receptor.log`.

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
simulada, eventos de log del emisor y configuración de ruta/escritura del log.
El empaquetado real con PyInstaller no está cubierto.

Prueba real con el Python de Windows: arranca `receptor/receptor.py`, envía
audio con el emisor y revisa `%LOCALAPPDATA%\CellphoneSpeaker\receptor.log`
(`Iniciando receptor`, `Salida VB-CABLE`, `Receptor escuchando`,
`Emisor conectado`). Comprueba el audio en la aplicación que escucha
`CABLE Output`.
