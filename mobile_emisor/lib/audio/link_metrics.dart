/// Estado resumido del enlace emisor→receptor según el latido.
enum LinkQuality { good, fair, poor }

/// Métricas del enlace que la UI muestra mientras se transmite audio.
class AudioLinkMetrics {
  const AudioLinkMetrics({
    required this.latencyMs,
    required this.lossPercent,
    required this.quality,
  });

  /// Estimación de latencia en un sentido: RTT del latido dividido entre 2.
  /// Es `null` hasta recibir el primer `CSPKPONG`.
  final int? latencyMs;

  /// Porcentaje de pings resueltos que quedaron sin respuesta.
  final double lossPercent;

  final LinkQuality quality;

  static const AudioLinkMetrics empty = AudioLinkMetrics(
    latencyMs: null,
    lossPercent: 0,
    quality: LinkQuality.good,
  );
}

/// Acumula los pings del latido y sus respuestas.
///
/// Solo hay un ping pendiente a la vez: si se envía un ping nuevo antes de
/// recibir el pong anterior, ese anterior cuenta como perdido. Los pongs
/// duplicados o sin ping pendiente se ignoran.
class LinkMetricsTracker {
  /// Umbrales de [LinkQuality]; se comparan con la latencia de un sentido y la
  /// pérdida acumulada del latido.
  static const int _goodMaxLatencyMs = 60;
  static const double _goodMaxLossPercent = 2;
  static const int _fairMaxLatencyMs = 150;
  static const double _fairMaxLossPercent = 10;

  int _pingsSent = 0;
  int _pongsReceived = 0;
  int? _pendingPingAtMs;
  int? _lastLatencyMs;

  AudioLinkMetrics get metrics {
    // El ping pendiente aún puede responderse, así que no cuenta como resuelto.
    final resolved = _pingsSent - (_pendingPingAtMs == null ? 0 : 1);
    final lost = resolved - _pongsReceived;
    final lossPercent = resolved <= 0 ? 0.0 : lost / resolved * 100;
    final latencyMs = _lastLatencyMs;
    return AudioLinkMetrics(
      latencyMs: latencyMs,
      lossPercent: lossPercent,
      quality: _qualityFor(latencyMs, lossPercent),
    );
  }

  void reset() {
    _pingsSent = 0;
    _pongsReceived = 0;
    _pendingPingAtMs = null;
    _lastLatencyMs = null;
  }

  /// Registra un ping enviado en [nowMs] (tiempo monótono en milisegundos).
  void onPingSent(int nowMs) {
    _pingsSent++;
    _pendingPingAtMs = nowMs;
  }

  /// Registra la respuesta del ping pendiente, recibida en [nowMs].
  void onPongReceived(int nowMs) {
    final sentAtMs = _pendingPingAtMs;
    if (sentAtMs == null) {
      return;
    }
    _pendingPingAtMs = null;
    _pongsReceived++;
    _lastLatencyMs = ((nowMs - sentAtMs) / 2).round();
  }

  LinkQuality _qualityFor(int? latencyMs, double lossPercent) {
    if (lossPercent >= _fairMaxLossPercent ||
        (latencyMs != null && latencyMs > _fairMaxLatencyMs)) {
      return LinkQuality.poor;
    }
    if (lossPercent >= _goodMaxLossPercent ||
        (latencyMs != null && latencyMs > _goodMaxLatencyMs)) {
      return LinkQuality.fair;
    }
    return LinkQuality.good;
  }
}
