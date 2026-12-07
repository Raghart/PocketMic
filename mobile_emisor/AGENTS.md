# AGENTS.md — Emisor (Flutter/Android)

App Android que captura el micrófono y envía PCM por UDP al receptor de la PC.
Contexto general y contrato de protocolo: [`../AGENTS.md`](../AGENTS.md) y
[`../README.md`](../README.md). Aquí solo el detalle del emisor.

## Estructura de `lib/`

| Archivo | Responsabilidad |
| --- | --- |
| `main.dart` | Arranque de `EmisorApp` y tema. Sin lógica de audio. |
| `config.dart` | `AppConfig`: lee `RECEIVER_IP` (obligatoria) y `RECEIVER_PORT` (por defecto `5005`) desde `--dart-define`. |
| `audio/audio_protocol.dart` | Constantes del protocolo (formato, tamaño de paquete, `CSPKPING`/`CSPKPONG`). Espejo de `receptor/protocol.py`. |
| `audio/pcm_packetizer.dart` | `PcmPacketizer`: acumula trozos arbitrarios y emite bloques de tamaño fijo. |
| `audio/udp_audio_sender.dart` | `checkUdpReachability()` y `AudioUdpSender` (captura + socket + envío). |
| `ui/emisor_page.dart` | Pantalla, estados de conexión/grabación y botones. |

## Flujo de datos

1. `EmisorPage._connect()` valida `AppConfig.hasReceiverIp` y llama a
   `checkUdpReachability(ip, port)`.
2. `checkUdpReachability` ata un `RawDatagramSocket` efímero (puerto 0), envía
   el ping 3 veces por si se pierde y espera `CSPKPONG` hasta 2 s. Devuelve
   `false` ante timeout, `SocketException` o puerto inválido.
3. Al grabar, `AudioUdpSender.start()` realiza: permiso de micrófono →
   resolver IP → socket UDP → `AudioRecorder.startStream` con PCM16 mono 48 kHz.
4. Cada trozo del stream entra en `PcmPacketizer` y cada paquete completo se
   envía al receptor. Los bytes sobrantes quedan para el siguiente trozo.
5. `stop()` cancela la suscripción, detiene el grabador, cierra el socket y
   descarta el resto incompleto. `dispose()` además libera el grabador.

## Convenciones y puntos delicados del emisor

- **Import de UI:** el proyecto importa `package:material_ui/material_ui.dart`
  (dependencia `material_ui` en `pubspec.yaml`), no `package:flutter/material.dart`.
  Mantén ese import para no romper la compilación.
- **Chunks del micrófono:** `record` no garantiza tamaños. Nunca envíes un trozo
  directamente; todo pasa por `PcmPacketizer` con `AudioProtocol.bytesPerPacket`.
- **Errores posteriores a `start`:** se publican en `AudioUdpSender.errors`
  (socket o stream). `EmisorPage` los escucha y detiene la grabación. No los
  lances como excepción desde el callback.
- **Suscripciones y ciclo de vida:** cancela `_errorsSubscription` en `dispose()`
  de la página y usa `mounted` antes de `setState` tras un `await`.
- **Estado de UI:** fases `disconnected` / `connecting` / `connected` en
  `_Phase`; `_isBusy` deshabilita botones durante operaciones asíncronas.
- **Permisos:** `RECORD_AUDIO` e `INTERNET` están en
  `android/app/src/main/AndroidManifest.xml`. Un permiso nuevo debe ir ahí.
- **Pendiente conocido:** no hay servicio en primer plano; la captura puede
  detenerse con la pantalla apagada. No lo presentes como implementado.

## Pruebas y verificación

Solo se prueba el empaquetador; no hay tests de socket ni de UI:

```bash
cd mobile_emisor
flutter test          # test/pcm_packetizer_test.dart
flutter analyze       # lints de flutter_lints (excluye build/ y android/)
```

Para el flujo real, arranca el receptor y ejecuta el emisor con la IP:

```bash
flutter run --dart-define=RECEIVER_IP=192.168.1.50 \
  --dart-define=RECEIVER_PORT=5005
```

Éxito = el receptor imprime `Emisor conectado` y `Audio recibido`. Si no
aparecen, revisa IP/puerto, red y que lleguen paquetes de 1920 bytes.
