import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import 'streaming_task_handler.dart';

/// Servicio en primer plano que mantiene la captura activa con la pantalla
/// apagada y muestra una notificación permanente mientras se transmite.
///
/// El trabajo de audio sigue en el isolate principal; este servicio solo evita
/// que Android suspenda el proceso y ofrece un botón "Stop" en la notificación.
class ForegroundTaskService {
  ForegroundTaskService() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: _channelId,
        channelName: 'Microphone streaming',
        channelDescription:
            'Shown while the app captures your microphone and sends it to '
            'the receiver.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: true,
        allowWifiLock: true,
        stopWithTask: false,
      ),
    );
    FlutterForegroundTask.initCommunicationPort();
    FlutterForegroundTask.addTaskDataCallback(_onTaskData);
  }

  static const String _channelId = 'microphone_streaming';
  static const int _serviceId = 5005;
  static const String _notificationWarning =
      'Notifications are disabled. Enable them to see the microphone notice '
      'while streaming.';
  static const String _serviceWarning =
      'Could not start the background microphone service. Audio may stop '
      'when the screen is off.';

  final StreamController<void> _stopRequests =
      StreamController<void>.broadcast();
  bool _running = false;
  bool _disposed = false;

  /// Se emite cuando el usuario pulsa "Stop" en la notificación.
  Stream<void> get stopRequests => _stopRequests.stream;

  /// Arranca el servicio si aún no está activo.
  ///
  /// Devuelve un aviso para la UI si no se pudo mostrar la notificación o si
  /// el servicio no arrancó. La captura y el envío siguen siendo responsabilidad
  /// del llamador; un fallo del servicio no detiene la transmisión.
  Future<String?> start({required String receiverLabel}) async {
    if (_disposed) {
      return null;
    }
    if (_running) {
      await update(receiverLabel: receiverLabel);
      return null;
    }

    String? permissionWarning;
    try {
      permissionWarning = await _ensureNotificationPermission();
    } on Exception catch (error) {
      debugPrint('Could not request notification permission: $error');
      permissionWarning = _notificationWarning;
    }

    final ServiceRequestResult result;
    try {
      result = await FlutterForegroundTask.startService(
        serviceId: _serviceId,
        serviceTypes: const [ForegroundServiceTypes.microphone],
        notificationTitle: 'Microphone active',
        notificationText: _streamingText(receiverLabel),
        notificationButtons: const [
          NotificationButton(id: stopStreamingButtonId, text: 'Stop'),
        ],
        callback: startStreamingTask,
      );
    } on Exception catch (error) {
      debugPrint('Could not start the foreground service: $error');
      return _serviceWarning;
    }

    if (result is ServiceRequestFailure) {
      debugPrint('Could not start the foreground service: ${result.error}');
      return _serviceWarning;
    }

    _running = true;
    return permissionWarning;
  }

  /// Actualiza el texto de la notificación con el estado actual.
  Future<void> update({required String receiverLabel}) async {
    if (!_running || _disposed) {
      return;
    }
    await _updateNotification(_streamingText(receiverLabel));
  }

  /// Cambia la notificación al estado de reconexión.
  Future<void> showReconnecting() async {
    if (!_running || _disposed) {
      return;
    }
    await _updateNotification('Connection lost. Reconnecting…');
  }

  /// Detiene el servicio y retira la notificación.
  Future<void> stop() async {
    if (!_running) {
      return;
    }
    _running = false;

    try {
      final result = await FlutterForegroundTask.stopService();
      if (result is ServiceRequestFailure) {
        debugPrint('Could not stop the foreground service: ${result.error}');
      }
    } on Exception catch (error) {
      debugPrint('Could not stop the foreground service: $error');
    }
  }

  /// Detiene el servicio y libera el puerto de comunicación del plugin.
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;

    FlutterForegroundTask.removeTaskDataCallback(_onTaskData);
    await stop();
    await _stopRequests.close();
  }

  Future<String?> _ensureNotificationPermission() async {
    if (!Platform.isAndroid) {
      return null;
    }

    final permission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (permission == NotificationPermission.granted) {
      return null;
    }

    final requested =
        await FlutterForegroundTask.requestNotificationPermission();
    if (requested == NotificationPermission.granted) {
      return null;
    }

    return _notificationWarning;
  }

  Future<void> _updateNotification(String text) async {
    try {
      final result = await FlutterForegroundTask.updateService(
        notificationTitle: 'Microphone active',
        notificationText: text,
      );
      if (result is ServiceRequestFailure) {
        debugPrint(
          'Could not update the foreground notification: '
          '${result.error}',
        );
      }
    } on Exception catch (error) {
      debugPrint('Could not update the foreground notification: $error');
    }
  }

  void _onTaskData(Object data) {
    if (data == stopStreamingMessage && !_stopRequests.isClosed) {
      _stopRequests.add(null);
    }
  }

  String _streamingText(String receiverLabel) =>
      'Streaming audio to $receiverLabel';
}
