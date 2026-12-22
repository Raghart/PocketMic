/// Formatea un tiempo de streaming como `m:ss`, o `h:mm:ss` a partir de una
/// hora. Ejemplos: `0:00`, `1:05`, `1:00:00`.
String formatStreamingDuration(Duration duration) {
  final totalSeconds = duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final paddedSeconds = seconds.toString().padLeft(2, '0');

  if (hours > 0) {
    final paddedMinutes = minutes.toString().padLeft(2, '0');
    return '$hours:$paddedMinutes:$paddedSeconds';
  }
  return '$minutes:$paddedSeconds';
}

/// Texto de la notificación permanente durante el streaming.
String formatStreamingNotification(Duration duration) =>
    'Streaming to local receiver (${formatStreamingDuration(duration)}).';
