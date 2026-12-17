# Emisor en Flutter (Android)

La carpeta [`mobile_emisor/`](mobile_emisor/) contiene el emisor. La lógica de captura y transmisión está conectada a una interfaz sencilla con este flujo:

1. El usuario pulsa el botón circular de búsqueda (solo lupa). La app envía el sondeo `CSPKPING` por broadcast UDP al puerto `5005` y espera `CSPKPONG` durante 5 s, repitiendo el sondeo cada segundo. Si no encuentra receptor, la tarjeta muestra el aviso en rojo de que no se encontró receptor y vuelve al estado inicial.
2. Si algún receptor responde, se guarda su IP y aparece el panel de streaming; el botón inferior pasa a ser el botón circular de **record**.
3. Una pulsación empieza a enviar audio por UDP a ese receptor; otra lo detiene.
4. Si el receptor deja de responder al sondeo periódico, el emisor pasa a *Reconnecting* y vuelve a buscar al receptor automáticamente. Cuando lo encuentra, reanuda el envío sin que el usuario haga nada.
5. Mientras hay conexión (o se está reconectando), un pequeño botón rojo de **Close connection** aparece abajo, a la izquierda del botón de grabar. Al pulsarlo se cancela la reconexión, se detiene la transmisión y se vuelve al estado inicial.
6. Mientras se transmite, un servicio en primer plano mantiene la captura activa con la pantalla apagada. La notificación permanente muestra `Streaming to local receiver (0:32)` con el mismo tiempo de streaming que la pantalla, sin botones adicionales. Durante una reconexión el texto cambia a *Connection lost. Reconnecting…*.

Las métricas del enlace (latencia, porcentaje de pérdida y calidad) se calculan con el ida y vuelta del latido `CSPKPING`/`CSPKPONG` y se muestran en cuadritos dentro del panel mientras se transmite. La latencia es una estimación de un sentido (RTT/2) y la pérdida es el porcentaje de pings sin respuesta, no de paquetes de audio (el audio no lleva número de secuencia).

## How to run Mobile APP

- Se ejecuta en un teléfono Android.
- Requiere el SDK de Flutter instalado en el entorno de desarrollo.
- Ejecución durante el desarrollo:

```bash
cd mobile_emisor
flutter run
```

## Project structure files

La lógica vive en [`mobile_emisor/lib/`](mobile_emisor/lib/):

- `audio_protocol.dart`: formato de audio, puerto fijo y paquetes de sondeo (`CSPKPING` / `CSPKPONG`).
- `pcm_packetizer.dart`: reagrupa los trozos del micrófono en paquetes de 1920 bytes.
- `audio_level.dart`: calcula el nivel RMS en dBFS y lo suaviza; ese nivel actual alimenta la onda estilo Siri del visualizador de audio del emisor.
- `link_metrics.dart`: acumula los pings del latido y calcula latencia, pérdida y calidad del enlace.
- `audio_error.dart`: categorías internas de error (permiso, micrófono, red, captura) y el detalle técnico reservado para diagnóstico.
- `udp_audio_sender.dart`: `discoverReceiver()` para encontrar al receptor por broadcast, y `AudioUdpSender` para abrir el socket, capturar, enviar y comprobar la conexión con un sondeo periódico.
- `background/foreground_task_service.dart`: inicia, actualiza y detiene el servicio en primer plano y su notificación.
- `background/streaming_task_handler.dart`: `TaskHandler` mínimo del servicio; mantiene el isolate del plugin sin lógica adicional.
- `ui/emisor_page.dart`: composición de la pantalla; delega la lógica en `ui/emisor_controller.dart` y los widgets en `ui/widgets/`.
- `ui/emisor_error.dart`: traduce errores internos a mensajes seguros en inglés para la tarjeta de estado y los avisos de la app.
- `ui/streaming_time.dart`: formatea el tiempo acumulado en streaming y el mensaje de la notificación.

## Dependencias

- [`record`](https://pub.dev/packages/record) (`^7.2.0`) para capturar el micrófono.
- [`flutter_foreground_task`](https://pub.dev/packages/flutter_foreground_task) (`^11.0.3`) para el servicio en primer plano con notificación.
- [`google_fonts`](https://pub.dev/packages/google_fonts) (`^9.0.0`) para la tipografía del diseño (Space Grotesk en títulos, Barlow Condensed en el cronómetro y Manrope en textos secundarios y controles).
- [`flutter_animate`](https://pub.dev/packages/flutter_animate) (`^4.5.2`) para animaciones declarativas.
- [`phosphor_flutter`](https://pub.dev/packages/phosphor_flutter) (`^2.1.0`) para los iconos. 
- [`flutter_svg`](https://pub.dev/packages/flutter_svg) (`^2.5.1`) para ilustraciones vectoriales.

## Permisos requeridos

- `android.permission.RECORD_AUDIO`. 
- `android.permission.INTERNET`.
- `android.permission.FOREGROUND_SERVICE`. 
- `android.permission.FOREGROUND_SERVICE_MICROPHONE`. 
- `android.permission.POST_NOTIFICATIONS`. 

Todos los permisos estan declarados en `android/app/src/main/AndroidManifest.xml`, junto con el `<service>` del plugin con `foregroundServiceType="microphone"`.