# Cellphone Speaker

Usar un teléfono Android como micrófono inalámbrico a través de la red WiFi local. El teléfono captura el audio y lo envía a la PC, que lo reproduce.

## Cómo funciona

El proyecto se compone de dos aplicaciones:

| Componente | Plataforma | Rol |
| --- | --- | --- |
| **Emisor** | Android (Flutter/Dart) | Captura el micrófono y envía el audio por una red local |
| **Receptor** | PC (Python 3.12 / Windows) | Recibe el audio y lo reproduce |

Flujo básico:

1. El emisor captura el audio del micrófono.
2. Lo empaqueta y lo envía por UDP a la IP del receptor.
3. El receptor recibe los paquetes y reproduce el audio.

La idea de uso es simple: abrir la app en el teléfono, pulsar un botón y que la PC empiece a escuchar.

> La recepción UDP del receptor todavía está pendiente. Por ahora el receptor
> valida la síntesis y la reproducción de audio en Windows.

## Decisiones de diseño

> Estado inicial. Nada está puesto en piedra; esto es una guía, no un contrato.

- **Protocolo de transporte: UDP.** Prioriza baja latencia sobre fiabilidad; se tolera la pérdida de algún paquete antes que introducir retrasos.
- **Emisor en Flutter.** La app Android se desarrolla en Flutter/Dart dentro de [`mobile_emisor/`](mobile_emisor/), para tener una base multiplataforma y una UI declarativa.
  - **Estado actual:** solo existe el proyecto Flutter inicial (contador de ejemplo). La captura de micrófono y el envío UDP aún no están implementados.
  - **Captura de audio:** se usa el paquete [`record`](https://pub.dev/packages/record) (`record 7.2.0`), que soporta Android, gestiona el permiso de micrófono y permite capturar en streaming PCM. Ya está instalado; la lógica de captura aún no se implementa.
  - **Envío por UDP:** pendiente de implementar con el `UdpSocket` de `dart:io` (sin dependencias adicionales).
  - **Servicio en primer plano** con notificación, para seguir capturando con la pantalla apagada (pendiente).
- **Receptor en Python 3.12 (Windows).** Usa [`sounddevice`](https://python-sounddevice.readthedocs.io/) para reproducir en las salidas de Windows y la API de voz SAPI (vía PowerShell) para sintetizar texto. Se eligió Python por ser más directo y sencillo de ejecutar, sin necesidad de .NET.
  - **Siempre reproduce en VB-CABLE** (`CABLE Input`), porque el objetivo del proyecto es enrutar el audio a otra aplicación como micrófono virtual.
  - Si VB-CABLE no está instalado, deshabilitado o no puede reproducir audio, el receptor falla con un error explícito en lugar de usar otra salida.
  - Alternativas consideradas: C# (.NET 8 con NAudio, descartado por su complejidad) y Go (el plan original, con más trabajo para integrarse con el audio de Windows).
- **Formato de audio:** PCM 16 bits, mono, con paquetes pequeños (pendiente de definir frecuencia de muestreo y tamaño exacto). El receptor y el emisor deben acordar este formato.
- **Red:** pensado para WiFi local; emisor y receptor deben estar en la misma red.

## Emisor en Flutter (Android)

La carpeta [`mobile_emisor/`](mobile_emisor/) contiene el emisor. Hoy es únicamente el
proyecto Flutter recién generado (app de ejemplo con un contador): **todavía no
graba audio ni transmite por UDP**. Esta sección documenta el rumbo previsto.

- Se ejecuta en un teléfono Android.
- Objetivo: grabar la voz del usuario y transmitirla en streaming por UDP al receptor, que escucha en la IP y puerto configurados.
- Requiere el SDK de Flutter instalado en el entorno de desarrollo.
- Ejecución durante el desarrollo:

  ```bash
  cd mobile_emisor
  flutter run
  ```

Dependencias ya instaladas para la captura:

- [`record`](https://pub.dev/packages/record) (`^7.2.0`) para capturar el micrófono.
- Permiso `android.permission.RECORD_AUDIO` declarado en `android/app/src/main/AndroidManifest.xml`.

Pendiente de definir antes de implementar:

- Cómo se envía el audio por UDP (previsto: `dart:io`).
- Frecuencia de muestreo y tamaño de paquete (deben coincidir con el receptor).
- Servicio en primer plano para seguir capturando con la pantalla apagada.

## Receptor en Python (Windows)

La carpeta [`receptor/`](receptor/) contiene el receptor. Hoy implementa la
síntesis de voz y la reproducción de audio; la recepción UDP llegará después.

- Requiere **Python 3.12 para Windows**.
- La única dependencia es `sounddevice` (ver [`receptor/requirements.txt`](receptor/requirements.txt)).
- Instalación: `py -3.12 -m pip install -r receptor/requirements.txt`.

WSL no puede abrir los dispositivos de audio de Windows, así que el receptor
debe ejecutarse con el Python de Windows (invocado desde WSL mediante interop):

```bash
py.exe -3.12 receptor/receptor.py
```

Sin `--text`, el script pide una línea de texto por cada envío; una línea vacía
sale.

Opciones útiles:

- `-t`, `--text "palabra"`: sintetiza y reproduce una sola frase y termina.
- `-l`, `--list-devices`: lista los dispositivos de salida disponibles.

El script busca siempre la salida de **VB-CABLE** (`CABLE Input` o
`Output (VB-Audio Point)`) y comprueba que puede reproducir en ella antes de
enviar nada. Si no encuentra el dispositivo o no consigue abrirlo, termina con
un error; no usa la salida física de Windows como respaldo.

```bash
py.exe -3.12 receptor/receptor.py --list-devices
py.exe -3.12 receptor/receptor.py --text "hola mundo"
```

Para que otra aplicación (como Handy) escuche el audio como si fuera un
micrófono, configura **CABLE Output** como entrada en esa aplicación.

## Requisitos

- Flutter SDK para desarrollar y compilar el emisor.
- Dispositivo Android para ejecutar el emisor.
- Python 3.12 en Windows para ejecutar el receptor.
- Teléfono y PC en la misma red WiFi.
- VB-CABLE instalado y con `CABLE Input` habilitado como dispositivo de reproducción.

## Licencia

MIT. Ver [LICENSE](LICENSE).
