import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siri_wave/siri_wave.dart';

/// Visualizador en vivo del nivel del micrófono con una onda estilo Siri.
class AudioVisualizer extends StatefulWidget {
  const AudioVisualizer({
    super.key,
    required this.color,
    required this.level,
    this.isActive = false,
  });

  /// Color de la onda.
  final Color color;

  /// Nivel actual (0..1).
  ///
  /// El estado escucha este [ValueListenable] directamente, así cada cambio de
  /// nivel actualiza la onda sin reconstruir la pantalla completa.
  final ValueListenable<double> level;

  /// Solo mientras se transmite el visual responde al nivel; en pausa queda en
  /// reposo.
  final bool isActive;

  @override
  State<AudioVisualizer> createState() => _AudioVisualizerState();
}

class _AudioVisualizerState extends State<AudioVisualizer>
    with SingleTickerProviderStateMixin {
  /// Nivel a partir del cual se considera que hay voz y la onda se mueve.
  static const double _enterVoiceLevel = 0.2;

  /// Nivel por debajo del cual la onda vuelve al reposo una vez detectada la
  /// voz. Es menor que [_enterVoiceLevel] para evitar parpadeos en el umbral.
  static const double _exitVoiceLevel = 0.12;

  /// Amplitud mínima visible al detectar voz, para que el cambio se note.
  static const double _minVoiceAmplitude = 0.2;

  /// Fracción del salto que se aplica a la amplitud en cada frame.
  static const double _amplitudeSmoothing = 0.3;

  late final AnimationController _wave = AnimationController(
    vsync: this,
    // La duración no afecta al dibujo: el pintor de siri_wave solo usa el
    // ticker para repintar y avanzar su propia fase.
    duration: const Duration(seconds: 1),
  );

  late final IOS7SiriWaveformController _controller =
      IOS7SiriWaveformController(
        amplitude: 0,
        speed: 0.2,
        color: widget.color,
        frequency: 5,
      );

  late final IOS7SiriWaveformPainter _painter = IOS7SiriWaveformPainter(
    animationController: _wave,
    controller: _controller,
  );

  double _targetAmplitude = 0;
  bool _hasVoice = false;

  @override
  void initState() {
    super.initState();
    // Desactiva la interpolación interna del controlador: la amplitud la
    // controla el nivel del micrófono, no el valor inicial.
    _controller.lerp();
    _wave.addListener(_smoothAmplitude);
    widget.level.addListener(_onLevelChanged);
    _onLevelChanged();
  }

  @override
  void didUpdateWidget(AudioVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level) {
      oldWidget.level.removeListener(_onLevelChanged);
      widget.level.addListener(_onLevelChanged);
    }
    if (oldWidget.color != widget.color) {
      _controller.color = widget.color;
      // Si la onda está quieta no se repinta con el ticker; fuerza un repintado
      // para que la línea en reposo use el color nuevo.
      if (!_wave.isAnimating) {
        _repaint();
      }
    }
    if (oldWidget.level != widget.level ||
        oldWidget.isActive != widget.isActive) {
      _onLevelChanged();
    }
  }

  @override
  void dispose() {
    widget.level.removeListener(_onLevelChanged);
    _wave.removeListener(_smoothAmplitude);
    _wave.dispose();
    super.dispose();
  }

  /// La onda solo se mueve cuando hay voz; en silencio queda como una línea
  /// quieta para no gastar CPU durante toda la transmisión.
  void _onLevelChanged() {
    final level = widget.level.value;
    final threshold = _hasVoice ? _exitVoiceLevel : _enterVoiceLevel;
    _hasVoice = widget.isActive && level >= threshold;

    if (!_hasVoice) {
      _targetAmplitude = 0;
      _stopWave();
      return;
    }

    final normalized = ((level - _enterVoiceLevel) / (1 - _enterVoiceLevel))
        .clamp(0.0, 1.0);
    _targetAmplitude =
        _minVoiceAmplitude + (1 - _minVoiceAmplitude) * normalized;
    _startWave();
  }

  /// Suaviza la amplitud entre frames para que la entrada y la salida de voz
  /// no se noten como saltos.
  void _smoothAmplitude() {
    _controller.amplitude +=
        (_targetAmplitude - _controller.amplitude) * _amplitudeSmoothing;
  }

  void _startWave() {
    if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  void _stopWave() {
    if (_wave.isAnimating) {
      _wave.stop();
    }
    if (_controller.amplitude != 0) {
      _controller.amplitude = 0;
      _repaint();
    }
  }

  /// Notifica al pintor para que repinte con el estado actual sin avanzar su
  /// fase.
  void _repaint() {
    _wave.value = _wave.value;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 150,
      child: CustomPaint(painter: _painter),
    );
  }
}
