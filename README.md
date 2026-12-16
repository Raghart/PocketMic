# Cellphone Speaker

Usar un teléfono Android como micrófono inalámbrico a través de la red WiFi local. El teléfono captura el audio y lo envía a la PC, que lo reproduce.

## Cómo funciona

El proyecto se compone de dos aplicaciones:

| Componente | Plataforma | Rol |
| --- | --- | --- |
| **Emisor** | Android (Flutter/Dart) | Captura el micrófono y envía el audio por una red local |
| **Receptor** | PC (Python 3.12 / Windows) | Recibe el audio y lo reproduce |

Flujo básico:

1. El usuario pulsa el botón de búsqueda y el emisor busca un receptor por broadcast UDP.
2. El receptor responde y el emisor guarda su IP.
3. El emisor captura el audio del micrófono, lo empaqueta y lo envía por UDP.
4. El receptor recibe los paquetes y reproduce el audio.

La idea de uso es simple: abrir la app en el teléfono, pulsar un botón y que la PC empiece a escuchar.

> La recepción UDP del receptor está implementada: responde el sondeo del
> emisor y reproduce el PCM recibido en VB-CABLE. Falta la prueba extremo a
> extremo entre el teléfono y la PC.

## Decisiones de diseño

> Estado inicial. Nada está puesto en piedra; esto es una guía, no un contrato.

- **Protocolo de transporte: UDP.** Prioriza baja latencia sobre fiabilidad; se tolera la pérdida de algún paquete antes que introducir retrasos.
- **Emisor en Flutter.** La app Android se desarrolla en Flutter/Dart dentro de [`mobile_emisor/`](mobile_emisor/), para tener una base multiplataforma y una UI declarativa.
  - **Estado actual:** la lógica de captura y envío UDP está implementada en [`mobile_emisor/lib/audio/`](mobile_emisor/lib/audio/) y conectada a la interfaz de [`mobile_emisor/lib/ui/emisor_page.dart`](mobile_emisor/lib/ui/emisor_page.dart).
  - **Configuración:** no hay que configurar la IP del receptor. Al pulsar el botón de búsqueda (una lupa azul), el emisor envía el sondeo `CSPKPING` por broadcast UDP al puerto fijo `5005` y usa la IP de origen de la respuesta `CSPKPONG` como destino del audio.
  - **Captura de audio:** se usa el paquete [`record`](https://pub.dev/packages/record) (`record 7.2.0`), que soporta Android, gestiona el permiso de micrófono y permite capturar en streaming PCM.
  - **Envío por UDP:** se implementa con `RawDatagramSocket` de `dart:io` (sin dependencias adicionales), reempaquetando el PCM en paquetes de tamaño fijo.
  - **Comprobación de disponibilidad:** como UDP no tiene conexión, el emisor envía `CSPKPING` por broadcast y espera `CSPKPONG` con un timeout antes de empezar. La respuesta identifica al receptor y aporta su IP. El receptor responde ese sondeo desde el mismo puerto de escucha.
  - **Detección de caídas y reconexión:** mientras transmite, el emisor repite `CSPKPING` cada segundo por el mismo socket de audio. Si pasan 3 s sin `CSPKPONG` (por ejemplo, al perderse el WiFi), detiene el envío, pasa a estado *Reconnecting* y reintenta el descubrimiento periódicamente hasta recuperar al receptor, sin intervención del usuario.
  - **Servicio en primer plano** con notificación, para seguir capturando con la pantalla apagada. Se inicia al empezar a transmitir y muestra un aviso permanente con el tiempo de streaming (`Streaming to local receiver (0:32).`), sincronizado con el cronómetro de la pantalla; el servicio se detiene al parar el envío, cerrar la conexión o producirse un error.
- **Receptor en Python 3.12 (Windows).** Usa [`sounddevice`](https://python-sounddevice.readthedocs.io/) para reproducir en las salidas de Windows y la API de voz SAPI (vía PowerShell) para sintetizar texto. Se eligió Python por ser más directo y sencillo de ejecutar, sin necesidad de .NET.
  - **Siempre reproduce en VB-CABLE** (`CABLE Input`), porque el objetivo del proyecto es enrutar el audio a otra aplicación como micrófono virtual.
  - Si VB-CABLE no está instalado, deshabilitado o no puede reproducir audio, el receptor falla con un error explícito en lugar de usar otra salida.
  - Alternativas consideradas: C# (.NET 8 con NAudio, descartado por su complejidad) y Go (el plan original, con más trabajo para integrarse con el audio de Windows).
- **Formato de audio:** PCM 16 bits con signo, mono, 48 kHz, sin cabecera. Cada datagrama UDP lleva 20 ms de audio (1920 bytes). El receptor y el emisor deben respetar este formato.
- **Red:** pensado para WiFi local; emisor y receptor deben estar en la misma red.
- **Seguridad: el audio viaja sin cifrar por UDP.** Es una decisión deliberada, no una omisión. El objetivo es una red doméstica de confianza y el flujo debe seguir siendo *abrir la app y pulsar un botón*.
  - **Alcance:** pensado para redes locales de confianza; el sondeo y el audio se mueven dentro de la misma WiFi.
  - **Tradeoff:** cifrar el UDP añade emparejamiento (por ejemplo, generar y escanear un QR desde la terminal), gestión de claves y más superficie de error. Para una prueba local, ese coste de usabilidad pesa más que el riesgo de que alguien escuche el audio dentro de la propia red.
  - **Recomendación:** en redes no confiables (públicas, compartidas o con desconocidos), usar una VPN de malla como WireGuard o Tailscale en lugar de transportar el audio en claro.

## Emisor en Flutter (Android)

La carpeta [`mobile_emisor/`](mobile_emisor/) contiene el emisor. La lógica de
captura y transmisión está conectada a una interfaz sencilla con este flujo:

1. El usuario pulsa el botón circular de búsqueda (solo lupa). La app envía el
   sondeo `CSPKPING` por broadcast UDP al puerto `5005` y espera `CSPKPONG`
   durante 5 s, repitiendo el sondeo cada segundo. Si no encuentra receptor,
   la tarjeta muestra el aviso en rojo de que no se encontró receptor y vuelve
   al estado inicial.
2. Si algún receptor responde, se guarda su IP y aparece el panel de streaming;
   el botón inferior pasa a ser el botón circular de **record**.
3. Una pulsación empieza a enviar audio por UDP a ese receptor; otra lo detiene.
4. Si el receptor deja de responder al sondeo periódico, el emisor pasa a
   *Reconnecting* y vuelve a buscar al receptor automáticamente. Cuando lo
   encuentra, reanuda el envío sin que el usuario haga nada.
5. Mientras hay conexión (o se está reconectando), un pequeño botón rojo de
   **Close connection** aparece abajo, a la izquierda del botón de grabar. Al
   pulsarlo se cancela la reconexión, se detiene la transmisión y se vuelve al
   estado inicial.
6. Mientras se transmite, un servicio en primer plano mantiene la captura
   activa con la pantalla apagada. La notificación permanente muestra
   `Streaming to local receiver (0:32).` con el mismo tiempo de streaming que
   la pantalla, sin botones adicionales. Durante una reconexión el texto cambia
   a *Connection lost. Reconnecting…*.

Mientras no hay receptor, la pantalla no muestra barra superior: una tarjeta
central con la animación Lottie del logo WiFi (el asset `WiFi Connecting.json`,
en bucle) y, debajo centrados, el nombre **PocketMic**, su bajada **Use your
phone as a wireless mic.** y el consejo **Connect to the nearest receiver on
your local Wi-Fi.** El botón inferior de búsqueda es una píldora azul con una
lupa de Lucide y el texto **Find a receiver**. El botón circular de grabar
usa un degradado violeta con halo pulsante y el icono de micrófono de Lucide
(cuadrado al detener). La tarjeta no
tiene etiqueta **LOCAL NETWORK** ni píldora de estado: esa información era
redundante. Si falla, la tarjeta muestra el título y el mensaje seguros del
error, con el detalle en rojo para que resalte; el aviso de receptor no
encontrado también aparece en rojo aunque vuelva al estado inicial. No hay avisos emergentes
(snackbars): los errores y avisos se leen dentro de la propia pantalla. En
cuanto hay
receptor, aparece la barra superior con **PocketMic** (con el mismo degradado
del título de la pantalla inicial) y la tarjeta se funde con
un panel con el tiempo de streaming en números grandes arriba, un visualizador
del nivel actual del micrófono de borde a borde en el centro y las métricas del
enlace en cuadritos abajo. El visualizador no guarda historial y
usa una onda estilo Siri (`siri_wave`): en reposo o en silencio muestra una
línea quieta y, cuando se detecta voz, la onda crece y se desplaza según el
volumen que se está captando en ese momento. Ambas tarjetas comparten la misma altura para que el diseño no salte
entre estados; la animación se encoge si un mensaje de error necesita más espacio.
Los mensajes de error son genéricos, accionables y no exponen detalles técnicos;
el diagnóstico completo queda solo en los logs. Todos los textos de la interfaz
del emisor están en inglés. El medidor de nivel se calcula en el emisor a partir
del mismo PCM antes de empaquetarlo, así que no añade campos ni cambia el
protocolo UDP.

En cuanto hay receptor, el panel muestra el tiempo de streaming en números
grandes (`0:00`); al empezar a transmitir el contador avanza cada segundo
(`m:ss`, o `h:mm:ss` al pasar de una hora). Si se pierde la conexión, el tiempo se pausa durante
*Reconnecting* y se reanuda desde el mismo valor al recuperar el receptor. Al
detener la transmisión vuelve a `0:00`.

Las métricas del enlace (latencia, porcentaje de pérdida y calidad) se calculan
con el ida y vuelta del latido `CSPKPING`/`CSPKPONG` y se muestran en cuadritos
dentro del panel mientras se transmite; en *Standby* y *Reconnecting*
aparecen como guiones para no enseñar datos obsoletos. La latencia es una
estimación de un sentido (RTT/2) y la pérdida es el porcentaje de pings sin
respuesta, no de paquetes de audio (el audio no lleva número de secuencia).

No hay que configurar la IP ni el puerto: el descubrimiento es automático y el
puerto del receptor es fijo (`5005`). La búsqueda repite el sondeo durante 5 s;
si nadie responde, la tarjeta recuerda que el receptor debe estar en marcha en
la misma red WiFi hasta el siguiente intento.

- Se ejecuta en un teléfono Android.
- Requiere el SDK de Flutter instalado en el entorno de desarrollo.
- Ejecución durante el desarrollo:

  ```bash
  cd mobile_emisor
  flutter run
  ```

La lógica vive en [`mobile_emisor/lib/`](mobile_emisor/lib/):

- `audio_protocol.dart`: formato de audio, puerto fijo y paquetes de sondeo (`CSPKPING` / `CSPKPONG`).
- `pcm_packetizer.dart`: reagrupa los trozos del micrófono en paquetes de 1920 bytes.
- `audio_level.dart`: calcula el nivel RMS en dBFS y lo suaviza; ese nivel
  actual alimenta la onda estilo Siri del visualizador de audio del emisor.
- `link_metrics.dart`: acumula los pings del latido y calcula latencia, pérdida y calidad del enlace.
- `audio_error.dart`: categorías internas de error (permiso, micrófono, red,
  captura) y el detalle técnico reservado para diagnóstico.
- `udp_audio_sender.dart`: `discoverReceiver()` para encontrar al receptor por
  broadcast, y `AudioUdpSender` para abrir el socket, capturar, enviar y
  comprobar la conexión con un sondeo periódico.
- `background/foreground_task_service.dart`: inicia, actualiza y detiene el
  servicio en primer plano y su notificación.
- `background/streaming_task_handler.dart`: `TaskHandler` mínimo del servicio;
  mantiene el isolate del plugin sin lógica adicional.
- `ui/emisor_page.dart`: composición de la pantalla; delega la lógica en
  `ui/emisor_controller.dart` y los widgets en `ui/widgets/`.
- `ui/emisor_error.dart`: traduce errores internos a mensajes seguros en inglés
  para la tarjeta de estado y los avisos de la app.
- `ui/streaming_time.dart`: formatea el tiempo acumulado en streaming y el
  mensaje de la notificación.

Dependencias y permisos necesarios:

- [`record`](https://pub.dev/packages/record) (`^7.2.0`) para capturar el micrófono.
- [`flutter_foreground_task`](https://pub.dev/packages/flutter_foreground_task)
  (`^11.0.3`) para el servicio en primer plano con notificación.
- [`google_fonts`](https://pub.dev/packages/google_fonts) (`^9.0.0`) para la
  tipografía del diseño (Space Grotesk en títulos, Barlow Condensed en el
  cronómetro y Manrope en textos secundarios y controles),
  [`flutter_animate`](https://pub.dev/packages/flutter_animate)
  (`^4.5.2`) para animaciones declarativas,
  [`phosphor_flutter`](https://pub.dev/packages/phosphor_flutter) (`^2.1.0`)
  para los iconos y [`flutter_svg`](https://pub.dev/packages/flutter_svg)
  (`^2.5.1`) para ilustraciones vectoriales.
- `android.permission.RECORD_AUDIO`, `android.permission.INTERNET`,
  `android.permission.FOREGROUND_SERVICE`,
  `android.permission.FOREGROUND_SERVICE_MICROPHONE` y
  `android.permission.POST_NOTIFICATIONS` declarados en
  `android/app/src/main/AndroidManifest.xml`, junto con el `<service>` del
  plugin con `foregroundServiceType="microphone"`.

## Receptor en Python (Windows)

La carpeta [`receptor/`](receptor/) contiene el receptor. Escucha al emisor por
UDP, responde su sondeo (`CSPKPING` → `CSPKPONG`) y reproduce el PCM recibido
en VB-CABLE. También conserva la síntesis de voz con SAPI para pruebas.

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

### Versión de producción (`.exe`)

`production.py` es la versión pensada para distribuirse como ejecutable. No
acepta argumentos ni escribe en consola: escucha en el puerto `5005`, reproduce
en VB-CABLE y, si no puede arrancar, muestra un cuadro de diálogo nativo de
Windows con el error. `receptor.py` se mantiene como versión de desarrollo,
con sus mensajes y opciones, para seguir probando con el emisor.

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

El resultado queda en `receptor/dist/CellphoneSpeakerReceptor.exe`. El spec
incluye `sounddevice` y su DLL de PortAudio (`_sounddevice_data`), y genera un
único archivo sin ventana de consola. Los directorios `build/` y `dist/` están
ignorados por git.

### Tests

Los tests son locales y no necesitan Windows, VB-CABLE ni dispositivos de
audio: `sounddevice` se sustituye por un doble en memoria que guarda lo que se
habría reproducido. Cubren el flujo principal (sondeo `CSPKPING`, filtrado y
tamaño de los paquetes, conversión a estéreo y búfer de salida), no el CLI ni
las opciones de desarrollo.

```bash
cd receptor
python3 -m unittest discover -s tests -v
```

Desde Windows, con el Python del receptor:

```bash
py.exe -3.12 -m unittest discover -s tests -v
```

WSL no puede abrir los dispositivos de audio de Windows, así que el receptor
debe ejecutarse con el Python de Windows (invocado desde WSL mediante interop):

```bash
py.exe -3.12 receptor/receptor.py
```

Sin argumentos, el receptor abre el puerto UDP `5005` y se queda escuchando al
emisor; el audio recibido se reproduce en VB-CABLE. `Ctrl+C` termina.

Opciones útiles:

- `-t`, `--text "palabra"`: sintetiza y reproduce una sola frase y termina.
- `--listen`: fuerza el modo de escucha (es el predeterminado).
- `-p`, `--port`: puerto UDP donde escuchar (predeterminado: `5005`).
- `--host`: interfaz local donde escuchar (predeterminado: todas).
- `-l`, `--list-devices`: lista los dispositivos de salida disponibles.

Registro en consola durante el desarrollo: cuando llega audio, el receptor
muestra `Emisor conectado`, luego `Audio recibido: primer paquete de ... desde
IP:puerto` y, cada 2 segundos, un resumen `Recibiendo audio: N paquetes (...)`
para confirmar que el flujo sigue vivo. Al desconectarse el emisor o cerrar con
`Ctrl+C` imprime `Recepción terminada` con el total de paquetes y bytes. Esto
permite comprobar de un vistazo que un emisor (por ejemplo, el emisor de
prueba) llegó sin perderse por el camino.

Para verificar el enlace sin el teléfono, [`herramientas/emisor_prueba.py`](herramientas/emisor_prueba.py)
hace el sondeo y envía un tono de 440 Hz con el mismo formato y cadencia que la
app. Ejecútalo desde la raíz del repositorio mientras el receptor escucha:

```bash
py.exe -3.12 herramientas/emisor_prueba.py 127.0.0.1
# o desde otro equipo de la red:
py.exe -3.12 herramientas/emisor_prueba.py 192.168.1.50 -d 5
```

Si el sondeo falla, el script lo indica; si funciona, el receptor muestra sus
mensajes habituales y el tono se reproduce en VB-CABLE.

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
