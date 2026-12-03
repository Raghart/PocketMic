# Cellphone Speaker

Usar un teléfono Android como micrófono inalámbrico a través de la red WiFi local. El teléfono captura el audio y lo envía a la PC, que lo reproduce (y más adelante podría exponerlo como micrófono virtual).

## Cómo funciona

El proyecto se compone de dos aplicaciones:

| Componente | Plataforma | Rol |
| --- | --- | --- |
| **Emisor** | Android (Kotlin) | Captura el micrófono y envía el audio por una red local |
| **Receptor** | PC (Go) | Recibe el audio y lo reproduce |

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
- **Receptor en Go** Compila a un ejecutable pequeño, las goroutines manejan la concurrencia de forma natural, buen soporte de UDP y bajo consumo de memoria.
  - Alternativa considerada: Python (más rápido de prototipar, pero menos práctico para distribuir).
- **Formato de audio:** PCM 16 bits, mono, con paquetes pequeños (pendiente de definir frecuencia de muestreo y tamaño exacto).
- **Red:** pensado para WiFi local; emisor y receptor deben estar en la misma red.

## Prototipo del receptor en Python (Windows)

Antes de escribir el receptor definitivo en Go, la carpeta [`receptor/`](receptor/) aloja un prototipo experimental en Python para validar el flujo de audio con [VB-CABLE](https://vb-audio.com/Cable/) en Windows. VB-CABLE expone un dispositivo de reproducción y otro de grabación; el prototipo los usa para comprobar que el audio se pueda enrutar y detectar como micrófono.

- Requiere **Python 3.12 para Windows**.
- La única dependencia es `sounddevice` (ver [`receptor/requirements.txt`](receptor/requirements.txt)).
- Instalación: `py -3.12 -m pip install -r receptor/requirements.txt`.

### Probar el enrutamiento de voz

[`receptor/prototipo.py`](receptor/prototipo.py) convierte el texto que escribes en voz con la API de voz integrada de Windows (SAPI, sin dependencias extra), reproduce el audio con `sounddevice` en la entrada de **VB-CABLE** y deja que Handy lo escuche desde **CABLE Output**. El script detecta automáticamente esa salida; según la instalación puede aparecer como `CABLE Input` o como `Output (VB-Audio Point)`.

Como WSL no puede abrir dispositivos de audio de Windows, el script debe ejecutarse con el Python de Windows (invocado desde WSL mediante interop):

```bash
py.exe -3.12 receptor/prototipo.py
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

    py.exe -3.12 receptor/prototipo.py

Ejemplos:

    py.exe -3.12 receptor/prototipo.py
    py.exe -3.12 receptor/prototipo.py --text "hola mundo"
    py.exe -3.12 receptor/prototipo.py --list-devices
    py.exe -3.12 receptor/prototipo.py --device "CABLE Input"

Este prototipo es solo para pruebas: el receptor definitivo seguirá siendo en Go.

## Estado del proyecto

🚧 En desarrollo. Existen las decisiones de diseño, la estructura inicial y el entorno del prototipo en Python para validar VB-CABLE.

## Requisitos

- Android (versión mínima por definir).
- Go instalado para compilar el receptor.
- Python 3.12 en Windows para el prototipo del receptor.
- Teléfono y PC en la misma red WiFi.

## Licencia

MIT. Ver [LICENSE](LICENSE).
