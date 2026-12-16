import 'package:flutter_foreground_task/flutter_foreground_task.dart';

/// Punto de entrada del servicio en primer plano.
///
/// El servicio no hace trabajo propio: solo mantiene vivo el proceso mientras
/// el isolate principal captura y envía el audio.
@pragma('vm:entry-point')
void startStreamingTask() {
  FlutterForegroundTask.setTaskHandler(StreamingTaskHandler());
}

class StreamingTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}
}
