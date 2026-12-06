import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../audio/udp_audio_sender.dart';
import '../config.dart';

/// Pantalla principal del emisor.
///
/// El usuario pulsa "Conectar", la app comprueba con el sondeo `CSPKPING`
/// que el receptor responde `CSPKPONG` y, solo si la respuesta es correcta,
/// habilita el botón para empezar a grabar y enviar audio.
class EmisorPage extends StatefulWidget {
  const EmisorPage({super.key});

  @override
  State<EmisorPage> createState() => _EmisorPageState();
}

enum _Phase { disconnected, connecting, connected }

class _EmisorPageState extends State<EmisorPage> {
  final AudioUdpSender _sender = AudioUdpSender();
  StreamSubscription<Object>? _errorsSubscription;

  _Phase _phase = _Phase.disconnected;
  bool _isRecording = false;
  bool _isBusy = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _errorsSubscription = _sender.errors.listen(_onSenderError);
  }

  @override
  void dispose() {
    _errorsSubscription?.cancel();
    _sender.dispose();
    super.dispose();
  }

  bool get _isConnected => _phase == _Phase.connected;

  Future<void> _connect() async {
    if (_phase == _Phase.connecting) {
      return;
    }
    if (!AppConfig.hasReceiverIp) {
      _showMessage(
        'Set the receiver IP with --dart-define=RECEIVER_IP=...',
      );
      return;
    }

    setState(() {
      _phase = _Phase.connecting;
      _statusMessage = null;
    });

    final reachable = await checkUdpReachability(
      AppConfig.receiverIp,
      AppConfig.receiverPort,
    );
    if (!mounted) {
      return;
    }

    setState(() {
      _phase = reachable ? _Phase.connected : _Phase.disconnected;
      _statusMessage = reachable
          ? 'Connected to ${AppConfig.receiverLabel}'
          : 'The receiver did not respond. Check the IP, port and network.';
    });
  }

  Future<void> _toggleRecording() async {
    if (_isBusy || !_isConnected) {
      return;
    }
    setState(() => _isBusy = true);

    try {
      if (_isRecording) {
        await _sender.stop();
        if (mounted) {
          setState(() {
            _isRecording = false;
            _statusMessage = 'Connected to ${AppConfig.receiverLabel}';
          });
        }
      } else {
        await _sender.start(
          ip: AppConfig.receiverIp,
          port: AppConfig.receiverPort,
        );
        if (mounted) {
          setState(() {
            _isRecording = true;
            _statusMessage = 'Sending audio to ${AppConfig.receiverLabel}';
          });
        }
      }
    } on AudioSenderException catch (error) {
      _showMessage(error.message);
    } on Exception catch (error) {
      _showMessage('Could not use the microphone: $error');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _closeConnection() async {
    if (_isBusy) {
      return;
    }
    setState(() => _isBusy = true);

    await _sender.stop();
    if (!mounted) {
      return;
    }

    setState(() {
      _isBusy = false;
      _isRecording = false;
      _phase = _Phase.disconnected;
      _statusMessage = 'Connection closed';
    });
  }

  void _onSenderError(Object error) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isRecording = false;
      _statusMessage = 'Streaming stopped due to an error.';
    });
    _showMessage('Audio error: $error');
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.inversePrimary,
        title: const Text('Sender'),
        actions: [
          if (_isConnected)
            IconButton(
              onPressed: _isBusy ? null : _closeConnection,
              tooltip: 'Close connection',
              icon: const Icon(Icons.link_off),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: _StatusCard(
                    phase: _phase,
                    isRecording: _isRecording,
                    message: _statusMessage,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: _ConnectionAction(
                phase: _phase,
                isRecording: _isRecording,
                isBusy: _isBusy,
                onConnect: _connect,
                onToggleRecording: _toggleRecording,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.phase,
    required this.isRecording,
    required this.message,
  });

  final _Phase phase;
  final bool isRecording;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color, title) = switch (phase) {
      _Phase.connecting => (
        Icons.wifi_find,
        theme.colorScheme.primary,
        'Checking receiver…',
      ),
      _Phase.connected => (
        Icons.check_circle,
        Colors.green,
        'Connection established',
      ),
      _Phase.disconnected => (
        Icons.wifi_off,
        theme.colorScheme.outline,
        'Disconnected',
      ),
    };

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: color),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleLarge),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            if (isRecording) ...[
              const SizedBox(height: 16),
              Chip(
                avatar: const Icon(Icons.mic, color: Colors.red, size: 18),
                label: const Text('Recording'),
                backgroundColor: Colors.red.withValues(alpha: 0.1),
              ),
            ],
            if (!AppConfig.hasReceiverIp) ...[
              const SizedBox(height: 16),
              Text(
                'Missing RECEIVER_IP. Build with '
                '--dart-define=RECEIVER_IP=<receiver-ip>.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConnectionAction extends StatelessWidget {
  const _ConnectionAction({
    required this.phase,
    required this.isRecording,
    required this.isBusy,
    required this.onConnect,
    required this.onToggleRecording,
  });

  final _Phase phase;
  final bool isRecording;
  final bool isBusy;
  final VoidCallback onConnect;
  final VoidCallback onToggleRecording;

  @override
  Widget build(BuildContext context) {
    if (phase != _Phase.connected) {
      final connecting = phase == _Phase.connecting;
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: connecting || isBusy ? null : onConnect,
          icon: connecting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.link),
          label: Text(connecting ? 'Connecting…' : 'Connect'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      );
    }

    final background = isRecording ? Colors.red : Colors.blueGrey;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          isRecording ? 'Tap to stop' : 'Tap to record',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 96,
          height: 96,
          child: FilledButton(
            onPressed: isBusy ? null : onToggleRecording,
            style: FilledButton.styleFrom(
              shape: const CircleBorder(),
              backgroundColor: background,
              foregroundColor: Colors.white,
            ),
            child: Icon(
              isRecording ? Icons.stop : Icons.mic,
              size: 40,
            ),
          ),
        ),
      ],
    );
  }
}
