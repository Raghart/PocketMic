# AGENTS.md

Guía para agentes que trabajen en este repositorio.

## Contexto del proyecto

- **Emisor:** app Android en Flutter/Dart, ubicada en [`mobile_emisor/`](mobile_emisor/). Capturará el micrófono del usuario y transmitirá el audio en streaming por UDP.
- **Receptor:** aplicación de escritorio en Python 3.12 para Windows, usando `sounddevice` y la voz SAPI de Windows.
- El receptor vive en [`receptor/`](receptor/) y se ejecuta con el Python de Windows, no con el de WSL, porque WSL no puede abrir los dispositivos de audio de Windows.
- **VB-CABLE es obligatorio:** el receptor siempre reproduce en la salida `CABLE Input` y falla si no la encuentra o no puede reproducir en ella. No hay opción para elegir otra salida.
- La lógica de captura de micrófono y envío UDP está implementada en [`mobile_emisor/lib/audio/`](mobile_emisor/lib/audio/) y conectada a la interfaz en [`mobile_emisor/lib/ui/`](mobile_emisor/lib/ui/). La IP y el puerto del receptor se pasan con `--dart-define` (ver README).
- Antes de asumir detalles de arquitectura, protocolo o formato de audio, consulta el [README.md](README.md). Es la fuente de verdad sobre las decisiones de diseño.
- La recepción UDP todavía no está implementada en el receptor; por ahora valida la síntesis y la reproducción de audio.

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

## Documentación

- **Revisa siempre el [README.md](README.md)** al terminar un cambio: si el comportamiento, la arquitectura, el protocolo o los requisitos cambiaron, actualízalo en el mismo cambio.
- **Actualiza este AGENTS.md** cuando se introduzcan cambios grandes (nueva app/componente, cambio de lenguaje o stack, nuevas convenciones, flujo de build distinto).
- Mantén la documentación breve y al día; no toques TODO.md, es documentacion personal del usuario.
