// Configuración del emisor, inyectada en tiempo de compilación.
///
/// Se define con `--dart-define`, por ejemplo:
/// `flutter run --dart-define=RECEIVER_IP=192.168.1.50`
/// `--dart-define=RECEIVER_PORT=5005`
///
/// No se usa un valor por defecto para la IP: si falta, la interfaz indica
/// que hay que configurarla en lugar de intentar conectarse a una dirección
/// inventada.
abstract final class AppConfig {
  static const String receiverIp = String.fromEnvironment('RECEIVER_IP');

  static const int receiverPort = int.fromEnvironment(
    'RECEIVER_PORT',
    defaultValue: 5005,
  );

  /// `true` cuando la IP del receptor está configurada.
  static bool get hasReceiverIp => receiverIp.trim().isNotEmpty;

  static String get receiverLabel => '$receiverIp:$receiverPort';
}
