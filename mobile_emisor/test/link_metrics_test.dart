import 'package:app_movil/audio/link_metrics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LinkMetricsTracker', () {
    test('sin pings no hay latencia ni pérdida', () {
      final metrics = LinkMetricsTracker().metrics;

      expect(metrics.latencyMs, isNull);
      expect(metrics.lossPercent, 0);
      expect(metrics.quality, LinkQuality.good);
    });

    test('calcula la latencia de un sentido a partir del RTT', () {
      final tracker = LinkMetricsTracker()
        ..onPingSent(1000)
        ..onPongReceived(1040);

      expect(tracker.metrics.latencyMs, 20);
      expect(tracker.metrics.lossPercent, 0);
      expect(tracker.metrics.quality, LinkQuality.good);
    });

    test('el ping pendiente no cuenta como resuelto', () {
      final tracker = LinkMetricsTracker()
        ..onPingSent(0)
        ..onPongReceived(30)
        ..onPingSent(1000);

      expect(tracker.metrics.lossPercent, 0);
    });

    test('un ping sin respuesta antes del siguiente cuenta como perdido', () {
      final tracker = LinkMetricsTracker()
        ..onPingSent(0)
        ..onPongReceived(20)
        ..onPingSent(1000)
        ..onPingSent(2000);

      // Dos pings resueltos y uno respondido.
      expect(tracker.metrics.lossPercent, 50);
      expect(tracker.metrics.quality, LinkQuality.poor);
    });

    test('ignora pongs sin ping pendiente', () {
      final tracker = LinkMetricsTracker()
        ..onPingSent(0)
        ..onPongReceived(20)
        ..onPongReceived(40);

      expect(tracker.metrics.latencyMs, 10);
      expect(tracker.metrics.lossPercent, 0);
    });

    test('reset descarta el historial acumulado', () {
      final tracker = LinkMetricsTracker()
        ..onPingSent(0)
        ..onPingSent(1000)
        ..reset();

      expect(tracker.metrics.latencyMs, isNull);
      expect(tracker.metrics.lossPercent, 0);
    });

    test('clasifica el enlace según latencia y pérdida', () {
      expect(
        (LinkMetricsTracker()
              ..onPingSent(0)
              ..onPongReceived(100))
            .metrics
            .quality,
        LinkQuality.good,
      );
      expect(
        (LinkMetricsTracker()
              ..onPingSent(0)
              ..onPongReceived(200))
            .metrics
            .quality,
        LinkQuality.fair,
      );
      expect(
        (LinkMetricsTracker()
              ..onPingSent(0)
              ..onPongReceived(400))
            .metrics
            .quality,
        LinkQuality.poor,
      );
    });
  });
}
