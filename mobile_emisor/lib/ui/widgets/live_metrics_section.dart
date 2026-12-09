import 'package:material_ui/material_ui.dart';

import '../../audio/link_metrics.dart';

/// Sección compacta con la latencia, la pérdida y la calidad del enlace.
/// Solo se muestra mientras la app transmite audio.
class LiveMetricsSection extends StatelessWidget {
  const LiveMetricsSection({super.key, required this.metrics});

  final AudioLinkMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final latency = metrics.latencyMs;
    final (qualityLabel, qualityColor) = switch (metrics.quality) {
      LinkQuality.good => ('Good', Colors.green),
      LinkQuality.fair => ('Fair', Colors.orange),
      LinkQuality.poor => ('Poor', theme.colorScheme.error),
    };

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'LIVE METRICS',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.outline,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetricValue(
                  label: 'Latency',
                  value: latency == null ? '—' : '$latency ms',
                ),
                _MetricValue(
                  label: 'Packet loss',
                  value: '${metrics.lossPercent.toStringAsFixed(1)}%',
                ),
                _MetricValue(
                  label: 'Link',
                  value: qualityLabel,
                  color: qualityColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricValue extends StatelessWidget {
  const _MetricValue({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}
