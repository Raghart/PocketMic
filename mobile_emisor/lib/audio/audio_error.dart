/// Motivos por los que puede fallar la captura o el envío de audio.
enum AudioSenderErrorKind {
  /// El sender ya fue liberado.
  disposed,

  /// Ya hay una transmisión en curso.
  alreadyStreaming,

  /// El puerto indicado no es válido.
  invalidPort,

  /// El usuario no concedió el permiso de micrófono.
  permissionDenied,

  /// El micrófono no pudo abrirse o configurarse.
  microphoneUnavailable,

  /// El socket UDP no pudo abrirse o enviar.
  network,

  /// La captura falló después de empezar a transmitir.
  capture,
}

/// Error interno de la lógica de emisión.
///
/// [kind] describe la categoría para la UI y [cause] conserva el detalle
/// técnico solo para diagnóstico (logs).
class AudioSenderException implements Exception {
  const AudioSenderException(this.kind, {this.cause});

  final AudioSenderErrorKind kind;
  final Object? cause;

  @override
  String toString() =>
      'AudioSenderException(${kind.name})'
      '${cause == null ? '' : ': $cause'}';
}
