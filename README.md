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

> La recepción UDP del receptor está implementada: responde el sondeo del emisor y reproduce el PCM recibido en VB-CABLE. Falta la prueba extremo a extremo entre el teléfono y la PC.

## Decisiones de diseño

- **Protocolo de transporte: UDP.** Prioriza baja latencia sobre fiabilidad; se tolera la pérdida de algún paquete antes que introducir retrasos.
- **Emisor en Flutter.** La app Android se desarrolla en Flutter/Dart dentro de [`mobile_emisor/`](mobile_emisor/), para tener una base multiplataforma y una UI declarativa.
- **Configuración:** no hay que configurar la IP del receptor. Al pulsar el botón de búsqueda (una lupa azul), el emisor envía el sondeo `CSPKPING` por broadcast UDP al puerto fijo `5005` y usa la IP de origen de la respuesta `CSPKPONG` como destino del audio.
- **Captura de audio:** se usa el paquete [`record`](https://pub.dev/packages/record) (`record 7.2.0`), que soporta Android, gestiona el permiso de micrófono y permite capturar en streaming PCM.
- **Envío por UDP:** se implementa con `RawDatagramSocket` de `dart:io` (sin dependencias adicionales), reempaquetando el PCM en paquetes de tamaño fijo.
- **Comprobación de disponibilidad:** como UDP no tiene conexión, el emisor envía `CSPKPING` por broadcast y espera `CSPKPONG` con un timeout antes de empezar. La respuesta identifica al receptor y aporta su IP. El receptor responde ese sondeo desde el mismo puerto de escucha.
- **Detección de caídas y reconexión:** mientras transmite, el emisor repite `CSPKPING` cada segundo por el mismo socket de audio. Si pasan 3 s sin `CSPKPONG` (por ejemplo, al perderse el WiFi), detiene el envío, pasa a estado *Reconnecting* y reintenta el descubrimiento periódicamente hasta recuperar al receptor, sin intervención del usuario.
- **Servicio en primer plano** con notificación, para seguir capturando con la pantalla apagada. Se inicia al empezar a transmitir y muestra un aviso permanente con el tiempo de streaming (`Streaming to local receiver (0:32)`), sincronizado con el cronómetro de la pantalla; el servicio se detiene al parar el envío, cerrar la conexión o producirse un error.
- **Receptor en Python 3.12 (Windows).** Usa [`sounddevice`](https://python-sounddevice.readthedocs.io/) para reproducir en las salidas de Windows y la API de voz SAPI (vía PowerShell) para sintetizar texto. Se eligió Python por ser más directo y sencillo de ejecutar, sin necesidad de .NET.
- **Siempre reproduce en VB-CABLE** (`CABLE Input`), porque el objetivo del proyecto es enrutar el audio a otra aplicación como micrófono virtual.
  - Si VB-CABLE no está instalado, deshabilitado o no puede reproducir audio, el receptor falla con un error explícito en lugar de usar otra salida.
- **Formato de audio:** PCM 16 bits con signo, mono, 48 kHz, sin cabecera. Cada datagrama UDP lleva 20 ms de audio (1920 bytes). El receptor y el emisor deben respetar este formato.
- **Red:** pensado para WiFi local; emisor y receptor deben estar en la misma red.
- **Seguridad: el audio viaja sin cifrar por UDP.** Es una decisión deliberada, no una omisión. El objetivo es una red doméstica de confianza y el flujo debe seguir siendo *abrir la app y pulsar un botón*.
  - **Alcance:** pensado para redes locales de confianza; el sondeo y el audio se mueven dentro de la misma WiFi.
  - **Tradeoff:** cifrar el UDP añade emparejamiento (por ejemplo, generar y escanear un QR desde la terminal), gestión de claves y más superficie de error. Para una prueba local, ese coste de usabilidad pesa más que el riesgo de que alguien escuche el audio dentro de la propia red.
  - **Recomendación:** en redes no confiables (públicas, compartidas o con desconocidos), usar una VPN de malla como WireGuard o Tailscale en lugar de transportar el audio en claro.

## Licencia

MIT. Ver [LICENSE](LICENSE).
