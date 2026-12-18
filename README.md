# Cellphone Speaker

Usar un teléfono Android como micrófono inalámbrico a través de la red WiFi local. El teléfono captura el audio y lo envía a la PC, que lo reproduce.

## Cómo funciona?

1. El usuario pulsa el botón de búsqueda en la APP mobil, y este empezara a buscar un receptor por broadcast UDP.
2. El receptor responde y el emisor guarda su IP.
3. El emisor captura el audio del micrófono, lo empaqueta y lo envía por UDP.
4. El receptor recibe los paquetes y reproduce el audio.

## Stack

El proyecto se compone de dos aplicaciones:

| Componente | Plataforma | Rol |
| --- | --- | --- |
| **Emisor** | Android (Flutter/Dart) | Captura el micrófono y envía el audio por una red local |
| **Receptor** | PC (Python 3.12 / Windows) | Recibe el audio y lo reproduce |

### Dependencias principales

| Componente | Stack | Docs |
| --- | --- | --- |
| **Emisor** | record, flutter_foreground_task, material_ui, google_fonts, flutter_animate, phosphor_flutter, lucide_icons_flutter, flutter_svg, siri_wave, lottie, flutter_native_splash, flutter_lints | [mobile_emisor/README.md](mobile_emisor/README.md) |
| **Receptor** | sounddevice, PyInstaller | [receptor/README.md](receptor/README.md) |

La red UDP usa solo la librería estándar (`dart:io` con `RawDatagramSocket` en el emisor y `socket` en el receptor), y el TTS del receptor usa SAPI vía PowerShell.

### ¿Por qué estas dependencias?

- **Captura de audio (`record` + `PcmPacketizer` propio):** `record` da streaming PCM en Android y gestiona el permiso de micrófono; el empaquetado a bloques de 1920 bytes se hace a mano porque el plugin no garantiza tamaños fijos.
- **Audio del receptor (`sounddevice` + PortAudio):** expone los dispositivos del sistema (necesario para `CABLE Input`) y permite reproducir en streaming con un callback de bajo nivel, sin retrasos; es la única dependencia en ejecución.
- **Servicio en primer plano (`flutter_foreground_task`):** mantiene la captura viva con la pantalla apagada y la notificación permanente que Android exige para un micrófono activo.
- **Tipografía y animaciones (`google_fonts`, `flutter_animate`, `lottie`, `siri_wave`):** `google_fonts` aplica las tres familias del diseño sin empaquetar fuentes; `flutter_animate` resuelve transiciones declarativas; `lottie` reproduce la animación del WiFi y `siri_wave` dibuja la onda reactiva al nivel de audio.
- **Desarrollo y empaquetado (`flutter_lints`, `flutter_native_splash`, `PyInstaller`):** `flutter_lints` fija reglas de análisis; `flutter_native_splash` genera el splash nativo desde una sola imagen; `PyInstaller` convierte el receptor en un `.exe` único sin consola, incluyendo la DLL de PortAudio.

## Correr el proyecto localmente

### How to run Mobile APP

- Requiere el SDK de Flutter instalado en el entorno de desarrollo.
- Conecta el teléfono por USB con la depuración USB activada (o por ADB inalámbrico) y comprueba que Flutter lo detecta:

```bash
cd mobile_emisor
flutter pub get
flutter devices          # lista los dispositivos conectados y su ID
flutter run -d <device-id>
```

`<device-id>` es el identificador que muestra `flutter devices` (el serial del teléfono o algo como `192.168.1.50:5555` si usas ADB por WiFi). Si solo hay un dispositivo conectado, `flutter run` sin `-d` es suficiente.

### How to run the receptor

Solo funciona en Windows, porque reproduce el audio en **VB-CABLE** y usa dispositivos de audio del sistema. Para probarlo localmente:

- Tener instalado **Python 3.12** y **VB-CABLE** (debe existir la salida `CABLE Input`).
- Instalar la dependencia del receptor:

```bash
py -3.12 -m pip install -r receptor/requirements.txt
```

- Arrancar el receptor y dejar la consola abierta mientras se transmite:

```bash
py.exe -3.12 receptor/receptor.py
```

El receptor se queda escuchando en el puerto **5005** y mostrará en consola cuándo el emisor se conecta y empieza a llegar audio. Si VB-CABLE no está instalado o no se puede usar, termina con un error explícito. Para escuchar la prueba, selecciona `CABLE Output` como entrada en la aplicación donde quieras recibir el micrófono.

## Decisiones de diseño

- **Protocolo de transporte: UDP.** Prioriza baja latencia sobre fiabilidad; se tolera la pérdida de algún paquete antes que introducir retrasos. se implementa con `RawDatagramSocket` de `dart:io` (sin dependencias adicionales), reempaquetando el PCM en paquetes de tamaño fijo.

- **Siempre reproduce en VB-CABLE** (`CABLE Input`), porque el objetivo del proyecto es enrutar el audio a otra aplicación como micrófono virtual. Si VB-CABLE no está instalado, deshabilitado o no puede reproducir audio, el receptor falla con un error explícito en lugar de usar otra salida.

- **Red:** pensado para WiFi local; emisor y receptor deben estar en la misma red.

- **Formato de audio:** PCM 16 bits con signo, mono, 48 kHz, sin cabecera. Cada datagrama UDP lleva 20 ms de audio (1920 bytes). El receptor y el emisor deben respetar este formato.

- **Seguridad: el audio viaja sin cifrar por UDP.** Es una decisión deliberada, no una omisión. El objetivo es una red doméstica de confianza y el flujo debe seguir siendo *abrir la app y pulsar un botón*.
  - **Alcance:** pensado para redes locales de confianza; el sondeo y el audio se mueven dentro de la misma WiFi.
  - **Tradeoff:** cifrar el UDP añade emparejamiento (por ejemplo, generar y escanear un QR desde la terminal), gestión de claves y más superficie de error. Para una prueba local, ese coste de usabilidad pesa más que el riesgo de que alguien escuche el audio dentro de la propia red.
  - **Recomendación:** en redes no confiables (públicas, compartidas o con desconocidos), usar una VPN de malla como WireGuard o Tailscale en lugar de transportar el audio en claro.

## Repository Layout

```text
cellphone-speaker/
├── mobile_emisor/        # Emisor Android: Flutter/Dart + proyecto Android (Kotlin/Gradle)
├── receptor/             # Receptor Windows: Python 3.12 (empaquetado con PyInstaller)
├── README.md             # Documentación general y contrato del protocolo
├── AGENTS.md             # Guía para agentes/colaboradores
└── LICENSE               # Licencia del proyecto
```

[← Emisor README](mobile_emisor/README.md) · [Receptor README →](receptor/README.md)
