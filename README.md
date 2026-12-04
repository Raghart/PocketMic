# Cellphone Speaker

Usar un teléfono Android como micrófono inalámbrico a través de la red WiFi local. El teléfono captura el audio y lo envía a la PC, que lo reproduce (y más adelante podría exponerlo como micrófono virtual).

## Cómo funciona

El proyecto se compone de dos aplicaciones:

| Componente | Plataforma | Rol |
| --- | --- | --- |
| **Emisor** | Android (Kotlin) | Captura el micrófono y envía el audio por una red local |
| **Receptor** | PC (C# / .NET 8) | Recibe el audio y lo reproduce |

Flujo básico:

1. El emisor captura audio con `AudioRecord`.
2. Lo empaqueta y lo envía por UDP a la IP del receptor.
3. El receptor recibe los paquetes y reproduce el audio.

La idea de uso es simple: abrir la app en el teléfono, pulsar un botón y que la PC empiece a escuchar.

## Decisiones de diseño

> Estado inicial. Nada está puesto en piedra; esto es una guía, no un contrato.

- **Protocolo de transporte: UDP.** Prioriza baja latencia sobre fiabilidad; se tolera la pérdida de algún paquete antes que introducir retrasos.
- **Emisor en Kotlin.** Lenguaje oficial de Android, con el mejor soporte y documentación.
  - Captura con `AudioRecord`.
  - Envío con `DatagramSocket`.
  - **Servicio en primer plano** con notificación, para seguir capturando con la pantalla apagada.
- **Receptor en C# (.NET 8, Windows).** Usa [NAudio](https://github.com/naudio/NAudio) para enumerar y reproducir audio en las salidas de Windows, y `System.Speech` para las voces SAPI. Encaja con VB-CABLE y Handy, y se distribuye como aplicación .NET.
  - Alternativas consideradas: Go (el plan original, pero con más trabajo para integrarse con el audio de Windows) y Python (solo como prototipo de validación).
- **Formato de audio:** PCM 16 bits, mono, con paquetes pequeños (pendiente de definir frecuencia de muestreo y tamaño exacto).
- **Red:** pensado para WiFi local; emisor y receptor deben estar en la misma red.

## Prototipo del receptor en Python (Windows)

La carpeta [`receptor_python/`](receptor_python/) conserva el prototipo experimental en Python que validó el flujo de audio con [VB-CABLE](https://vb-audio.com/Cable/) en Windows. VB-CABLE expone un dispositivo de reproducción y otro de grabación; el prototipo los usa para comprobar que el audio se pueda enrutar y detectar como micrófono. El receptor definitivo ya no usa Python.

- Requiere **Python 3.12 para Windows**.
- La única dependencia es `sounddevice` (ver [`receptor_python/requirements.txt`](receptor_python/requirements.txt)).
- Instalación: `py -3.12 -m pip install -r receptor_python/requirements.txt`.

### Probar el enrutamiento de voz

[`receptor_python/prototipo.py`](receptor_python/prototipo.py) convierte el texto que escribes en voz con la API de voz integrada de Windows (SAPI, sin dependencias extra), reproduce el audio con `sounddevice` en la entrada de **VB-CABLE** y deja que Handy lo escuche desde **CABLE Output**. El script detecta automáticamente esa salida; según la instalación puede aparecer como `CABLE Input` o como `Output (VB-Audio Point)`.

Como WSL no puede abrir dispositivos de audio de Windows, el script debe ejecutarse con el Python de Windows (invocado desde WSL mediante interop):

```bash
py.exe -3.12 receptor_python/prototipo.py
```

Opciones útiles:

- `--list-devices`: lista los dispositivos de salida y marca VB-CABLE.
- `--device NOMBRE|ÍNDICE`: fuerza el dispositivo de salida (por ejemplo, `--device "CABLE Input"`).
- `--text "palabra"`: envía una sola palabra o frase y termina.

Sin `--text`, el script pide una línea de texto por cada envío; una línea vacía sale. Antes de probar, configura Handy para que use **CABLE Output** como entrada de micrófono.

### Uso del script

Este script necesita el Python de Windows, porque WSL no puede abrir los
dispositivos de audio de Windows. Se puede lanzar desde una terminal WSL
usando el intérprete de Windows:

    py.exe -3.12 receptor_python/prototipo.py

Ejemplos:

    py.exe -3.12 receptor_python/prototipo.py
    py.exe -3.12 receptor_python/prototipo.py --text "hola mundo"
    py.exe -3.12 receptor_python/prototipo.py --list-devices
    py.exe -3.12 receptor_python/prototipo.py --device "CABLE Input"

Este prototipo es solo para pruebas de validación; el receptor definitivo está en C#.

## Receptor en C# (etapa inicial)

La carpeta [`receptor/`](receptor/) contiene el proyecto .NET 8 del receptor definitivo. Por ahora implementa la base y la verificación del entorno, todavía sin recepción UDP.

Dependencias (ver [`receptor/Receptor.csproj`](receptor/Receptor.csproj)):

- **NAudio 2.2.1**: enumeración de salidas, reproducción y lectura de WAV.
- **System.Speech 8.0.0**: voces SAPI de Windows para las pruebas de audio.

Verificación desde WSL (compila en Linux y ejecuta con el .NET de Windows mediante interop, porque WSL no puede abrir el audio de Windows):

```bash
receptor/run-from-wsl.sh --check
```

Opciones:

- `--check`: comprueba las dependencias, las salidas de audio, VB-CABLE y las voces instaladas. Es la acción por defecto.
- `--list-devices`: lista las salidas y marca VB-CABLE.
- `--play`: sintetiza y reproduce una frase (por defecto en VB-CABLE).
- `--device NOMBRE|ÍNDICE`: elige la salida para `--play`.
- `--text TEXTO`: cambia la frase de `--play`.

También se puede compilar y ejecutar desde Windows con `receptor\run-on-windows.ps1` (requiere el SDK de .NET 8 en Windows).

## Estado del proyecto

🚧 En desarrollo. Existen las decisiones de diseño, el prototipo en Python para validar VB-CABLE y la base del receptor en C# con sus dependencias verificadas.

## Requisitos

- Android (versión mínima por definir).
- .NET 8 SDK en WSL para compilar el receptor.
- .NET 8 (runtime de escritorio) en Windows para ejecutarlo; el SDK solo hace falta si se compila allí con `run-on-windows.ps1`.
- Python 3.12 en Windows solo si se quiere usar el prototipo antiguo.
- Teléfono y PC en la misma red WiFi.

## Licencia

MIT. Ver [LICENSE](LICENSE).
