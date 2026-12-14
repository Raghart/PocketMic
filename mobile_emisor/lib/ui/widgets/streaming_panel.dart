import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../audio/link_metrics.dart';
import '../../theme/emisor_theme.dart';
import '../emisor_state.dart';
import '../streaming_time.dart';
import 'level_waveform.dart';
import 'panel_frame.dart';
import 'status_pill.dart';

/// Panel central mientras hay un receptor: estado y tiempo arriba, forma de
/// onda a todo el ancho y métricas del enlace en cuadritos abajo.
class StreamingPanel extends StatelessWidget {
  const StreamingPanel({
    super.key,
    required this.state,
    required this.elapsed,
    required this.linkMetrics,
    required this.audioWaveform,
  });

  final EmisorState state;

  /// Historial de niveles del micrófono (0..1) para la forma de onda.
  final ValueListenable<List<double>> audioWaveform;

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
            child: _InfoCard(
              label: 'STATUS',
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: StatusPill(
                    label: label,
                    color: pillColor,
                    animate: isActive,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _InfoCard(
              label: 'STREAMING TIME',
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatStreamingDuration(elapsed),
                  maxLines: 1,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: EmisorColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: LevelWaveform(
          color: visualColor,
          isActive: isActive,
          levels: audioWaveform,
        ),
      ),
      footer: _LinkMetricsRow(metrics: metrics),
    );
  }
}

/// Tarjeta pequeña con una etiqueta y su contenido.
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.label,
    required this.child,
    this.alignment = CrossAxisAlignment.start,
  });

  final String label;
  final Widget child;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        color: EmisorColors.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EmisorColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: alignment,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: EmisorColors.outline,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// Fila con los cuadritos de latencia, pérdida y calidad del enlace.
///
/// Sin métricas (Standby o Reconnecting) muestra guiones para evitar datos
/// obsoletos.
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

    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            label: 'LATENCY',
            value: latency == null ? '—' : '$latency ms',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            label: 'LOSS',
            value: loss == null ? '—' : '${loss.toStringAsFixed(1)}%',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            label: 'QUALITY',
            value: qualityLabel,
            valueColor: qualityColor,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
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
    return _InfoCard(
      label: label,
      alignment: CrossAxisAlignment.center,
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: valueColor ?? EmisorColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
