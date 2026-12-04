# AGENTS.md

Guía para agentes que trabajen en este repositorio.

## Contexto del proyecto

- **Emisor:** app Android en Kotlin (captura de micrófono y envío por UDP).
- **Receptor:** app de escritorio en C# (.NET 8, Windows) usando NAudio y System.Speech.
- **Prototipo:** [`receptor_python/`](receptor_python/) conserva el prototipo en Python que validó VB-CABLE; no es el código definitivo.
- Antes de asumir detalles de arquitectura, protocolo o formato de audio, consulta el [README.md](README.md). Es la fuente de verdad sobre las decisiones de diseño.
- El receptor se compila desde WSL, pero solo puede ejecutarse en Windows: usa `receptor/run-from-wsl.sh` para verificarlo mediante interop.

## Buenas prácticas de código

- **Cambios pequeños y enfocados:** una tarea por cambio; evita refactors no relacionados.
- **Sigue el estilo existente:** nombres, estructura de carpetas y convenciones del lenguaje (Kotlin/Android y C#/.NET).
- **Legibilidad primero:** código claro antes que soluciones "ingeniosas". Nombres descriptivos.
- **Sin código muerto ni duplicación:** elimina lo que no se use; extrae lógica repetida.
- **Manejo de errores explícito:** no ignores errores. En C# no silencies excepciones con `catch` vacíos; en Kotlin, evita `!!` salvo que sea seguro.
- **Concurrencia con cuidado:** en Android respeta el ciclo de vida y no bloquees el hilo principal; en C# no bloquees la interfaz ni dejes hilos sin terminar.
- **Recursos y red:** cierra sockets/streams y libera recursos (`using`, `use`, `try-with-resources`). No asumas que UDP entrega todo.
- **Pruebas:** agrega o actualiza tests cuando cambies lógica. Si no hay infraestructura de tests, dilo en lugar de inventarla.
- **Dependencias:** justifica cualquier dependencia nueva; prefiere la librería estándar cuando alcance.
- **Seguridad y configuración:** no hardcodees secretos ni IPs; usa configuración o argumentos.

## Documentación

- **Revisa siempre el [README.md](README.md)** al terminar un cambio: si el comportamiento, la arquitectura, el protocolo o los requisitos cambiaron, actualízalo en el mismo cambio.
- **Actualiza este AGENTS.md** cuando se introduzcan cambios grandes (nueva app/componente, cambio de lenguaje o stack, nuevas convenciones, flujo de build distinto).
- Mantén la documentación breve y al día; no dejes TODOs sin contexto.
