# Cellphone Speaker

Usar un teléfono Android como micrófono inalámbrico a través de la red WiFi local. El teléfono captura el audio y lo envía a la PC, que lo reproduce.

## Cómo funciona

El proyecto se compone de dos aplicaciones:

| Componente | Plataforma | Rol |
| --- | --- | --- |
| **Emisor** | Android (Kotlin) | Captura el micrófono y envía el audio por una red local |
| **Receptor** | PC (Python 3.12 / Windows) | Recibe el audio y lo reproduce |

Flujo básico:

1. El emisor captura audio con `AudioRecord`.
2. Lo empaqueta y lo envía por UDP a la IP del receptor.
3. El receptor recibe los paquetes y reproduce el audio.

La idea de uso es simple: abrir la app en el teléfono, pulsar un botón y que la PC empiece a escuchar.

> La recepción UDP del receptor todavía está pendiente. Por ahora el receptor
> valida la síntesis y la reproducción de audio en Windows.

## Decisiones de diseño

> Estado inicial. Nada está puesto en piedra; esto es una guía, no un contrato.

- **Protocolo de transporte: UDP.** Prioriza baja latencia sobre fiabilidad; se tolera la pérdida de algún paquete antes que introducir retrasos.
- **Emisor en Kotlin.** Lenguaje oficial de Android, con el mejor soporte y documentación.
  - Captura con `AudioRecord`.
  - Envío con `DatagramSocket`.
  - **Servicio en primer plano** con notificación, para seguir capturando con la pantalla apagada.
- **Receptor en Python 3.12 (Windows).** Usa [`sounddevice`](https://python-sounddevice.readthedocs.io/) para reproducir en las salidas de Windows y la API de voz SAPI (vía PowerShell) para sintetizar texto. Se eligió Python por ser más directo y sencillo de ejecutar, sin necesidad de .NET.
  - Reproduce en la salida de audio de Windows que se elija, sin requerir un dispositivo virtual.
  - VB-CABLE queda como opción solo si se quiere exponer el audio como micrófono virtual.
  - Alternativas consideradas: C# (.NET 8 con NAudio, descartado por su complejidad) y Go (el plan original, con más trabajo para integrarse con el audio de Windows).
- **Formato de audio:** PCM 16 bits, mono, con paquetes pequeños (pendiente de definir frecuencia de muestreo y tamaño exacto).
- **Red:** pensado para WiFi local; emisor y receptor deben estar en la misma red.

## Receptor en Python (Windows)

La carpeta [`receptor/`](receptor/) contiene el receptor. Hoy implementa la
síntesis de voz y la reproducción de audio; la recepción UDP llegará después.

- Requiere **Python 3.12 para Windows**.
- La única dependencia es `sounddevice` (ver [`receptor/requirements.txt`](receptor/requirements.txt)).
- Instalación: `py -3.12 -m pip install -r receptor/requirements.txt`.

WSL no puede abrir los dispositivos de audio de Windows, así que el receptor
debe ejecutarse con el Python de Windows (invocado desde WSL mediante interop):

```bash
py.exe -3.12 receptor/prototipo.py
```

Sin `--text`, el script pide una línea de texto por cada envío; una línea vacía
sale.

Opciones útiles:

- `-t`, `--text "palabra"`: sintetiza y reproduce una sola frase y termina.
- `-d`, `--device NOMBRE|ÍNDICE`: fuerza el dispositivo de salida (por ejemplo,
  `--device "Altavoces"`).
- `-l`, `--list-devices`: lista los dispositivos de salida disponibles.

Por defecto el script busca la salida de **VB-CABLE** (`CABLE Input` o
`Output (VB-Audio Point)`). Si no usas dispositivos virtuales, indica tu salida
física con `--device`; por ejemplo:

```bash
py.exe -3.12 receptor/prototipo.py --list-devices
py.exe -3.12 receptor/prototipo.py --device "Altavoces" --text "hola mundo"
```

VB-CABLE solo es necesario si quieres que otra aplicación (como Handy) escuche
el audio como si fuera un micrófono, usando **CABLE Output** como entrada.

## Requisitos

- Android (versión mínima por definir).
- Python 3.12 en Windows para ejecutar el receptor.
- Teléfono y PC en la misma red WiFi.
- VB-CABLE (opcional) solo si se quiere enrutar el audio a otra aplicación como micrófono virtual.

## Licencia

MIT. Ver [LICENSE](LICENSE).
