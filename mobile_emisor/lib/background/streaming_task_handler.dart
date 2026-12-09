import 'package:flutter_foreground_task/flutter_foreground_task.dart';

/// Identificador del botón "Stop" de la notificación del servicio.
const String stopStreamingButtonId = 'stop_streaming';

/// Mensaje que el [StreamingTaskHandler] envía al isolate principal cuando el
/// usuario pulsa "Stop" en la notificación.
const String stopStreamingMessage = 'stop_streaming';

/// Punto de entrada del servicio en primer plano.
///
/// El servicio no hace trabajo propio: solo mantiene vivo el proceso mientras
/// el isolate principal captura y envía el audio, y reenvía la acción del
/// botón "Stop".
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

  @override
  void onNotificationButtonPressed(String id) {
    if (id == stopStreamingButtonId) {
      FlutterForegroundTask.sendDataToMain(stopStreamingMessage);
    }
  }
}
