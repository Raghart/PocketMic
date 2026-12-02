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

## Estado del proyecto

🚧 En desarrollo. Por ahora solo existen las decisiones de diseño y la estructura inicial.

## Requisitos

- Android (versión mínima por definir).
- Go instalado para compilar el receptor.
- Teléfono y PC en la misma red WiFi.

## Licencia

MIT. Ver [LICENSE](LICENSE).
