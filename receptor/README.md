# Receptor en Python (Windows)

La carpeta [`receptor/`](receptor/) contiene el receptor. Escucha al emisor por UDP, responde su sondeo (`CSPKPING` → `CSPKPONG`) y reproduce el PCM recibido en VB-CABLE. También conserva la síntesis de voz con SAPI para pruebas.

- Requiere **Python 3.12 para Windows**.
- La única dependencia es `sounddevice` (ver [`receptor/requirements.txt`](receptor/requirements.txt)).
- Instalación: `py -3.12 -m pip install -r receptor/requirements.txt`.

La lógica está separada en módulos:

- `receptor.py`: flujo principal de desarrollo y argumentos de línea de comandos.
- `production.py`: punto de entrada ligero y silencioso para el `.exe` oficial.
- `protocol.py`: formato de audio y paquetes de sondeo compartidos con el emisor.
- `audio/vb_cable.py`: búsqueda, elección y validación de la salida de VB-CABLE.
- `audio/playback.py`: reproducción puntual (síntesis) y flujo continuo (UDP).
- `audio/tts.py`: síntesis de voz con SAPI.
- `net/udp_receiver.py`: socket UDP, respuesta al sondeo y paso del PCM al reproductor.

## Versión de producción (`.exe`)

`production.py` es la versión pensada para distribuirse como ejecutable. No acepta argumentos ni escribe en consola: escucha en el puerto `5005`, reproduce en VB-CABLE y, si no puede arrancar, muestra un cuadro de diálogo nativo de Windows con el error. `receptor.py` se mantiene como versión de desarrollo, con sus mensajes y opciones, para seguir probando con el emisor.

También se puede probar sin empaquetar (no imprime nada en consola):

```bash
py.exe -3.12 receptor/production.py
```

El `.exe` todavía no se genera en el repositorio; el empaquetado se prepara con
PyInstaller. En Windows:

```powershell
py -3.12 -m pip install pyinstaller
cd receptor
.\build_exe.ps1
```

El resultado queda en `receptor/dist/CellphoneSpeakerReceptor.exe`. El spec incluye `sounddevice` y su DLL de PortAudio (`_sounddevice_data`), y genera un único archivo sin ventana de consola. Los directorios `build/` y `dist/` están ignorados por git.

## Tests

Los tests son locales y no necesitan Windows, VB-CABLE ni dispositivos de audio: `sounddevice` se sustituye por un doble en memoria que guarda lo que se habría reproducido. Cubren el flujo principal (sondeo `CSPKPING`, filtrado y tamaño de los paquetes, conversión a estéreo y búfer de salida), no el CLI ni las opciones de desarrollo.

```bash
cd receptor
python3 -m unittest discover -s tests -v
```

Desde Windows, con el Python del receptor:

```bash
py.exe -3.12 -m unittest discover -s tests -v
```

WSL no puede abrir los dispositivos de audio de Windows, así que el receptor debe ejecutarse con el Python de Windows (invocado desde WSL mediante interop):

```bash
py.exe -3.12 receptor/receptor.py
```

Opciones útiles:

- `-t`, `--text "palabra"`: sintetiza y reproduce una sola frase y termina.
- `--listen`: fuerza el modo de escucha (es el predeterminado).
- `-p`, `--port`: puerto UDP donde escuchar (predeterminado: `5005`).
- `--host`: interfaz local donde escuchar (predeterminado: todas).
- `-l`, `--list-devices`: lista los dispositivos de salida disponibles.

Registro en consola durante el desarrollo: cuando llega audio, el receptor muestra `Emisor conectado`, luego `Audio recibido: primer paquete de ... desde IP:puerto` y, cada 2 segundos, un resumen `Recibiendo audio: N paquetes (...)` para confirmar que el flujo sigue vivo. Al desconectarse el emisor o cerrar con `Ctrl+C` imprime `Recepción terminada` con el total de paquetes y bytes. Esto permite comprobar de un vistazo que un emisor (por ejemplo, el emisor de prueba) llegó sin perderse por el camino.

Si el sondeo falla, el script lo indica; si funciona, el receptor muestra sus mensajes habituales y el tono se reproduce en VB-CABLE.

El script busca siempre la salida de **VB-CABLE** (`CABLE Input` o `Output (VB-Audio Point)`) y comprueba que puede reproducir en ella antes de enviar nada. Si no encuentra el dispositivo o no consigue abrirlo, termina con un error; no usa la salida física de Windows como respaldo.

```bash
py.exe -3.12 receptor/receptor.py --list-devices
py.exe -3.12 receptor/receptor.py --text "hola mundo"
```

## Requisitos

- Flutter SDK para desarrollar y compilar el emisor.
- Dispositivo Android para ejecutar el emisor.
- Python 3.12 en Windows para ejecutar el receptor.
- Teléfono y PC en la misma red WiFi.
- VB-CABLE instalado y con `CABLE Input` habilitado como dispositivo de reproducción.