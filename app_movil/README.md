# app_movil — Emisor (Flutter)

Emisor del proyecto [Cellphone Speaker](../README.md): app Android en Flutter
que capturará la voz del usuario y la transmitirá en streaming por UDP al
receptor de la PC.

## Estado actual

Solo está el proyecto Flutter inicial generado con `flutter create` (app de
ejemplo con un contador). **Todavía no graba audio ni envía UDP.**

## Objetivo

- Capturar el micrófono del teléfono.
- Empaquetar el audio y enviarlo por UDP a la IP/puerto del receptor.
- Seguir capturando con la pantalla apagada mediante un servicio en primer
  plano (pendiente).

El formato de audio y el protocolo deben coincidir con el receptor; consulta el
[README principal](../README.md).

## Ejecución

Requiere el SDK de Flutter y un dispositivo o emulador Android:

```bash
flutter pub get
flutter run
```

## Pendiente de definir

- Plugin o paquete para capturar el micrófono.
- Envío UDP en Dart puro o mediante canal nativo.
- Frecuencia de muestreo y tamaño de paquete.
