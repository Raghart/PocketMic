# AGENTS.md — Emisor (Flutter/Android)

App Android que captura el micrófono y envía PCM por UDP al receptor de la PC.
Contexto general y contrato de protocolo: [`../AGENTS.md`](../AGENTS.md) y
[`../README.md`](../README.md). Aquí solo el detalle del emisor.

## Estructura de `lib/`

| Archivo | Responsabilidad |
| --- | --- |
| `main.dart` | Arranque de `EmisorApp` y tema. Sin lógica de audio. |
| `audio/audio_protocol.dart` | Constantes del protocolo (formato, tamaño de paquete, puerto fijo, `CSPKPING`/`CSPKPONG` y cadencia/timeout del latido). Espejo de `receptor/protocol.py`. |
| `audio/pcm_packetizer.dart` | `PcmPacketizer`: acumula trozos arbitrarios y emite bloques de tamaño fijo. |
| `audio/udp_audio_sender.dart` | `discoverReceiver()` por broadcast y `AudioUdpSender` (captura + socket + envío + latido). |
| `ui/emisor_page.dart` | Composición de la pantalla: observa al controlador y arma los widgets. Sin lógica de conexión. |
| `ui/emisor_controller.dart` | `EmisorController`: estado de conexión/grabación, acciones (`connect`, `toggleRecording`, `closeConnection`), avisos de error y bucle de reconexión. |
| `ui/emisor_state.dart` | `EmisorState` (`disconnected` / `searching` / `connected` / `streaming` / `reconnecting` / `error`), compartido por controlador y widgets. |
| `ui/widgets/` | Widgets de presentación: `EmisorAppBar`, `AppStateSection`, `StatusCard` y `ConnectionAction`. |

## Flujo de datos

1. `EmisorPage._connect()` llama a `discoverReceiver()`.
2. `discoverReceiver` ata un `RawDatagramSocket` efímero (puerto 0), habilita
   broadcast, envía el ping 3 veces a `255.255.255.255:5005` y espera
   `CSPKPONG` hasta 2 s. Devuelve la IP y el puerto del datagrama de respuesta,
   o `null` ante timeout o `SocketException`.
3. Al grabar, `AudioUdpSender.start()` realiza: permiso de micrófono →
   socket UDP → `AudioRecorder.startStream` con PCM16 mono 48 kHz. El destino
   es la dirección devuelta por el descubrimiento.
4. Cada trozo del stream entra en `PcmPacketizer` y cada paquete completo se
   envía al receptor. Los bytes sobrantes quedan para el siguiente trozo.
5. En paralelo, un `Timer.periodic` envía `CSPKPING` cada 1 s por el mismo
   socket y escucha `CSPKPONG`. Si pasan 3 s sin respuesta (o falla el envío),
   `AudioUdpSender` emite `connectionLost` una sola vez.
6. `EmisorController` reacciona a `connectionLost`: pasa a `reconnecting`,
   detiene el envío y reintenta `discoverReceiver()` con espera creciente hasta
   recuperar al receptor; entonces reinicia el envío. `closeConnection()` y
   `dispose()` cancelan ese bucle.
7. `stop()` cancela el latido y las suscripciones, detiene el grabador, cierra
   el socket y descarta el resto incompleto. `dispose()` además libera el
   grabador.

## Convenciones y puntos delicados del emisor

- **Import de UI:** el proyecto importa `package:material_ui/material_ui.dart`
  (dependencia `material_ui` en `pubspec.yaml`), no `package:flutter/material.dart`.
  Mantén ese import para no romper la compilación.
- **Chunks del micrófono:** `record` no garantiza tamaños. Nunca envíes un trozo
  directamente; todo pasa por `PcmPacketizer` con `AudioProtocol.bytesPerPacket`.
- **Errores posteriores a `start`:** los fallos del micrófono se publican en
  `AudioUdpSender.errors`; `EmisorController` los escucha, pasa a `error` y
  emite el aviso por su stream `messages`. Las caídas de red se publican en
  `AudioUdpSender.connectionLost` y pasan a `reconnecting`, no a `error`; la
  reconexión no muestra snackbar, el estado de la UI ya la indica. No lances
  excepciones desde los callbacks.
- **Suscripciones y ciclo de vida:** `EmisorController.dispose()` cancela su
  suscripción a errores, cierra el stream de avisos y libera el sender;
  `EmisorPage` solo cancela su suscripción a `messages`. El controlador ignora
  los `await` que terminan tras `dispose()`.
- **Idioma de la interfaz:** todo texto visible para el usuario (títulos,
  botones, mensajes, tooltips y la sección de estado) va **en inglés**. Es una
  preferencia de producto del emisor. Los comentarios y la documentación pueden
  seguir en español.
- **Estado de UI:** `EmisorState` define `disconnected` / `searching` /
  `connected` / `streaming` / `reconnecting` / `error`. `AppStateSection`
  muestra el estado con icono, color y etiqueta (sin descripción larga);
  `StatusCard` añade el detalle de la conexión o del error. `isBusy` deshabilita
  botones durante operaciones asíncronas. Al pasar a `error` se olvida el
  receptor y el botón vuelve a ser **Connect** para reintentar. Durante
  `reconnecting` el botón inferior queda deshabilitado y **Close connection**
  sigue visible para cancelar la reconexión.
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

Para correr la app:

```bash
flutter run
```

Éxito = el receptor imprime `Emisor conectado` y `Audio recibido`. Si no
aparecen, revisa que el receptor esté en marcha, en la misma red WiFi y que el
firewall permita UDP en el puerto 5005.
