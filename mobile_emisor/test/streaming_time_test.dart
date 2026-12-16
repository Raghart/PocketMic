import 'package:flutter_test/flutter_test.dart';
import 'package:app_movil/ui/streaming_time.dart';

void main() {
  group('formatStreamingDuration', () {
    test('empieza en 0:00', () {
      expect(formatStreamingDuration(Duration.zero), '0:00');
    });

    test('muestra minutos y segundos con dos dígitos', () {
      expect(formatStreamingDuration(const Duration(seconds: 5)), '0:05');
      expect(formatStreamingDuration(const Duration(seconds: 65)), '1:05');
      expect(formatStreamingDuration(const Duration(minutes: 12)), '12:00');
    });

    test('incluye las horas al pasar de una hora', () {
      expect(
        formatStreamingDuration(const Duration(hours: 1)),
        '1:00:00',
      );
      expect(
        formatStreamingDuration(
          const Duration(hours: 2, minutes: 3, seconds: 4),
        ),
        '2:03:04',
      );
    });

    test('ignora fracciones de segundo', () {
      expect(
        formatStreamingDuration(const Duration(seconds: 3, milliseconds: 900)),
        '0:03',
      );
    });
  });

  group('formatStreamingNotification', () {
    test('incluye el mensaje y el tiempo formateado', () {
      expect(
        formatStreamingNotification(const Duration(seconds: 32)),
        'Streaming to local receiver (0:32).',
      );
      expect(
        formatStreamingNotification(
          const Duration(hours: 1, minutes: 2, seconds: 3),
        ),
        'Streaming to local receiver (1:02:03).',
      );
    });
  });
}
