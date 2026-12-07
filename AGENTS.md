# AGENTS.md

Guía para agentes que trabajen en este repositorio.

## Contexto del proyecto

- **Emisor:** app Android en Flutter/Dart, ubicada en [`mobile_emisor/`](mobile_emisor/). Captura el micrófono del usuario y transmite el audio en streaming por UDP.
- **Receptor:** aplicación de escritorio en Python 3.12 para Windows, usando `sounddevice` y la voz SAPI de Windows.
- El receptor vive en [`receptor/`](receptor/) y se ejecuta con el Python de Windows, no con el de WSL, porque WSL no puede abrir los dispositivos de audio de Windows.
- **VB-CABLE es obligatorio:** el receptor siempre reproduce en la salida `CABLE Input` y falla si no la encuentra o no puede reproducir en ella. No hay opción para elegir otra salida.
- La lógica de captura de micrófono y envío UDP está implementada en [`mobile_emisor/lib/audio/`](mobile_emisor/lib/audio/) y conectada a la interfaz en [`mobile_emisor/lib/ui/`](mobile_emisor/lib/ui/). La IP y el puerto del receptor se pasan con `--dart-define` (ver README).
- Antes de asumir detalles de arquitectura, protocolo o formato de audio, consulta el [README.md](README.md). Es la fuente de verdad sobre las decisiones de diseño.
- El receptor está separado por responsabilidades: [`receptor/receptor.py`](receptor/receptor.py) es el flujo principal y los argumentos; [`receptor/protocol.py`](receptor/protocol.py) define el formato y los paquetes UDP; [`receptor/audio/`](receptor/audio/) agrupa VB-CABLE, reproducción y TTS; [`receptor/net/udp_receiver.py`](receptor/net/udp_receiver.py) implementa el socket UDP y la respuesta a `CSPKPING`.
- Sin argumentos, el receptor escucha al emisor por UDP. La síntesis de voz se conserva con `--text`.

## Buenas prácticas de código

- **Cambios pequeños y enfocados:** una tarea por cambio; evita refactors no relacionados.
- **Sigue el estilo existente:** nombres, estructura de carpetas y convenciones del lenguaje (Dart/Flutter, Kotlin/Android y Python).
- **Legibilidad primero:** código claro antes que soluciones "ingeniosas". Nombres descriptivos.
- **Sin código muerto ni duplicación:** elimina lo que no se use; extrae lógica repetida.
- **Manejo de errores explícito:** no ignores errores. No silencies excepciones con `except` vacíos; captura solo lo que sepas manejar. En Dart/Kotlin, evita `!`/`!!` salvo que sea seguro.
- **Concurrencia con cuidado:** en Flutter/Kotlin respeta el ciclo de vida y no bloquees el hilo principal; en Python no dejes hilos o streams de audio sin cerrar.
- **Recursos y red:** cierra sockets/streams y libera recursos (`with`, `try-with-resources`). No asumas que UDP entrega todo.
- **Pruebas:** agrega o actualiza tests cuando cambies lógica. Si no hay infraestructura de tests, dilo en lugar de inventarla.
- **Dependencias:** justifica cualquier dependencia nueva; prefiere la librería estándar cuando alcance.
- **Seguridad y configuración:** no hardcodees secretos ni IPs; usa configuración o argumentos.

## Ejecución del emisor (Flutter)

El emisor se desarrolla y ejecuta desde [`mobile_emisor/`](mobile_emisor/) con el SDK de
Flutter, sobre un dispositivo o emulador Android:

```bash
cd mobile_emisor
flutter pub get
flutter run
```

## Ejecución del receptor

El receptor se lanza desde Windows o desde WSL con interop hacia el Python de
Windows:

```bash
py.exe -3.12 receptor/receptor.py --list-devices
py.exe -3.12 receptor/receptor.py --text "hola mundo"
```

Tests del receptor (locales, con `sounddevice` simulado; no abren VB-CABLE ni
tocan dispositivos de audio):

```bash
cd receptor
py.exe -3.12 -m unittest discover -s tests -v
```

### Prueba de envío de audio (flujo positivo)

El receptor ya registra en consola la llegada real de audio: `Emisor
conectado`, `Audio recibido: primer paquete de ... desde IP:puerto`, un resumen
cada 2 segundos (`Recibiendo audio: N paquetes ...`) y `Recepción terminada`
con el total al cerrar. Si vas a crear un script en Dart para enviar audio de
prueba, usa ese registro como señal de éxito en lugar de reinventar la
verificación. Un envío correcto debe mostrar al menos `Emisor conectado` y
`Audio recibido`; si no aparecen, revisa IP/puerto, que el emisor envíe
paquetes de exactamente `BYTES_PER_PACKET` (1920 bytes) y que el receptor
escuche en la interfaz correcta. No hace falta tocar los tests para probar el
flujo real: los tests usan `sounddevice` simulado y no abren VB-CABLE.

## Documentación

- **Revisa siempre el [README.md](README.md)** al terminar un cambio: si el comportamiento, la arquitectura, el protocolo o los requisitos cambiaron, actualízalo en el mismo cambio.
- **Actualiza este AGENTS.md** cuando se introduzcan cambios grandes (nueva app/componente, cambio de lenguaje o stack, nuevas convenciones, flujo de build distinto).
- Mantén la documentación breve y al día; no toques TODO.md, es documentacion personal del usuario.
