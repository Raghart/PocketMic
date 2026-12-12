import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/link_metrics.dart';
import '../../theme/emisor_theme.dart';
import '../emisor_state.dart';
import '../streaming_time.dart';
import 'panel_frame.dart';
import 'status_pill.dart';
import 'voice_input_visual.dart';

/// Panel central mientras hay un receptor: estado del micrófono, visual de
/// entrada de voz, tiempo de streaming y calidad del enlace en una sola tarjeta.
class StreamingPanel extends StatelessWidget {
  const StreamingPanel({
    super.key,
    required this.state,
    required this.elapsed,
    required this.linkMetrics,
    required this.audioLevel,
  });

  final EmisorState state;

  /// Nivel de volumen del micrófono (0..1) para las barras del visual.
  final ValueListenable<double> audioLevel;

  /// Tiempo acumulado de streaming; se congela al reconectar.
  final Duration elapsed;

  /// Métricas del latido; solo se muestran mientras se transmite.
  final AudioLinkMetrics linkMetrics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, pillColor, visualColor, isActive) = switch (state) {
      EmisorState.streaming => (
        'Streaming',
        EmisorColors.accent,
        EmisorColors.accent,
        true,
      ),
      EmisorState.reconnecting => (
        'Reconnecting',
        EmisorColors.warning,
        EmisorColors.warning,
        false,
      ),
      _ => ('Standby', EmisorColors.accent, EmisorColors.accent, false),
    };
    final metrics = state == EmisorState.streaming ? linkMetrics : null;

    return PanelFrame(
      header: Row(
        children: [
          Expanded(
            child: Text(
              'VOICE INPUT',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: EmisorColors.outline,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 12),
          StatusPill(label: label, color: pillColor, animate: isActive),
        ],
      ),
      body: Center(
        child: VoiceInputVisual(
          color: visualColor,
          isActive: isActive,
          level: audioLevel,
        ),
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatStreamingDuration(elapsed),
            style: theme.textTheme.headlineSmall?.copyWith(
              color: EmisorColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Streaming time',
            style: theme.textTheme.bodySmall?.copyWith(
              color: EmisorColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          _LinkMetricsRow(metrics: metrics),
        ],
      ),
    );
  }
}

/// Fila compacta con latencia, pérdida y calidad del enlace.
///
/// Sin métricas (Standby o Reconnecting) muestra guiones para conservar la
/// altura y evitar datos obsoletos.
class _LinkMetricsRow extends StatelessWidget {
  const _LinkMetricsRow({required this.metrics});

  final AudioLinkMetrics? metrics;

  @override
  Widget build(BuildContext context) {
    final latency = metrics?.latencyMs;
    final loss = metrics?.lossPercent;
    final (qualityLabel, qualityColor) = switch (metrics?.quality) {
      LinkQuality.good => ('Good', EmisorColors.accent),
      LinkQuality.fair => ('Fair', EmisorColors.warning),
      LinkQuality.poor => ('Poor', EmisorColors.error),
      null => ('—', EmisorColors.outline),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: EmisorColors.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EmisorColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _MetricColumn(
              label: 'LATENCY',
              value: latency == null ? '—' : '$latency ms',
            ),
          ),
          const _MetricDivider(),
          Expanded(
            child: _MetricColumn(
              label: 'LOSS',
              value: loss == null ? '—' : '${loss.toStringAsFixed(1)}%',
            ),
          ),
          const _MetricDivider(),
          Expanded(
            child: _MetricColumn(
              label: 'QUALITY',
              value: qualityLabel,
              valueColor: qualityColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: EmisorColors.outline,
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: valueColor ?? EmisorColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 24, color: EmisorColors.border);
  }
}
