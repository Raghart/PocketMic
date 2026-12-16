import '../audio/audio_error.dart';

/// Errores que la UI puede mostrar al usuario.
///
/// Los textos son deliberadamente genéricos y accionables: no incluyen
/// excepciones, nombres de plugins, códigos ni detalles técnicos. El detalle
/// real se conserva solo en los logs de diagnóstico.
enum EmisorError {
  microphonePermission(
    title: 'Microphone access needed',
    message:
        'Allow microphone access for this app in Android settings, then try '
        'again.',
  ),
  microphoneUnavailable(
    title: 'Microphone unavailable',
    message:
        'The microphone could not be started. Close any app that may be '
        'using it and try again.',
  ),
  microphoneStopped(
    title: 'Microphone stopped',
    message: 'Audio capture stopped unexpectedly. Tap Connect to try again.',
  ),
  network(
    title: 'Network problem',
    message:
        'The network connection was interrupted. Check that the phone and '
        'the receiver are on the same Wi-Fi network and try again.',
  ),
  receiverNotFound(
    title: 'No receiver found',
    message:
        'Make sure the receiver is running on a computer connected to the '
        'same Wi-Fi network, then try again.',
  ),
  unexpected(
    title: 'Something went wrong',
    message: 'An unexpected problem occurred. Please try again.',
  );

  const EmisorError({required this.title, required this.message});

  final String title;
  final String message;
}

/// Traduce un error técnico del emisor a un mensaje seguro para el usuario.
EmisorError emisorErrorForSender(AudioSenderException error) {
  return switch (error.kind) {
    AudioSenderErrorKind.permissionDenied => EmisorError.microphonePermission,
    AudioSenderErrorKind.microphoneUnavailable =>
      EmisorError.microphoneUnavailable,
    AudioSenderErrorKind.capture => EmisorError.microphoneStopped,
    AudioSenderErrorKind.network => EmisorError.network,
    AudioSenderErrorKind.disposed ||
    AudioSenderErrorKind.alreadyStreaming ||
    AudioSenderErrorKind.invalidPort => EmisorError.unexpected,
  };
}
