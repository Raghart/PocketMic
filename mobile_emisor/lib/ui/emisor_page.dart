import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../audio/udp_audio_sender.dart';

/// Pantalla principal del emisor.
///
/// El usuario pulsa "Connect", la app comprueba con el sondeo `CSPKPING`
/// que el receptor responde `CSPKPONG` y, solo si la respuesta es correcta,
/// habilita el botón para empezar a grabar y enviar audio.
class EmisorPage extends StatefulWidget {
  const EmisorPage({super.key});

  @override
  State<EmisorPage> createState() => _EmisorPageState();
}

/// Estado informativo que se muestra al usuario en la sección de estado.
enum _AppState { disconnected, searching, connected, streaming, error }

class _EmisorPageState extends State<EmisorPage> {
  final AudioUdpSender _sender = AudioUdpSender();
  StreamSubscription<Object>? _errorsSubscription;

  _AppState _state = _AppState.disconnected;
  DiscoveredReceiver? _receiver;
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

  bool get _hasReceiver =>
      _state == _AppState.connected || _state == _AppState.streaming;

  Future<void> _connect() async {
    if (_state == _AppState.searching) {
      return;
    }

    setState(() {
      _state = _AppState.searching;
      _statusMessage = 'Searching for a receiver on the local network…';
    });

    final receiver = await discoverReceiver();
    if (!mounted) {
      return;
    }

    setState(() {
      _receiver = receiver;
      _state = receiver != null ? _AppState.connected : _AppState.disconnected;
      _statusMessage = receiver != null
          ? 'Connected to ${receiver.label}'
          : 'The receiver did not respond. Check that it is running and on '
                'the same network.';
    });
  }

  Future<void> _toggleRecording() async {
    final receiver = _receiver;
    if (_isBusy || !_hasReceiver || receiver == null) {
      return;
    }
    setState(() => _isBusy = true);

    try {
      if (_state == _AppState.streaming) {
        await _sender.stop();
        if (mounted) {
          setState(() {
            _state = _AppState.connected;
            _statusMessage = 'Connected to ${receiver.label}';
          });
        }
      } else {
        await _sender.start(
          receiverAddress: receiver.address,
          port: receiver.port,
        );
        if (mounted) {
          setState(() {
            _state = _AppState.streaming;
            _statusMessage = 'Sending audio to ${receiver.label}';
          });
        }
      }
    } on AudioSenderException catch (error) {
      _setError(error.message);
    } on Exception catch (error) {
      _setError('Could not use the microphone: $error');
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
      _state = _AppState.disconnected;
      _receiver = null;
      _statusMessage = 'Connection closed';
    });
  }

  void _onSenderError(Object error) {
    _setError('Audio error: $error');
  }

  void _setError(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _state = _AppState.error;
      _receiver = null;
      _statusMessage = message;
    });
    _showMessage(message);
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
          if (_hasReceiver)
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
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _AppStateSection(state: _state),
                      const SizedBox(height: 16),
                      _StatusCard(state: _state, message: _statusMessage),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: _ConnectionAction(
                state: _state,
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

/// Sección compacta que resume el estado actual de la app para el usuario.
class _AppStateSection extends StatelessWidget {
  const _AppStateSection({required this.state});

  final _AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color, label, description) = switch (state) {
      _AppState.disconnected => (
        Icons.wifi_off,
        theme.colorScheme.outline,
        'Disconnected',
        'No receiver is connected. Tap Connect to search your network.',
      ),
      _AppState.searching => (
        Icons.wifi_find,
        theme.colorScheme.primary,
        'Searching',
        'Looking for a receiver on the local network…',
      ),
      _AppState.connected => (
        Icons.link,
        Colors.green,
        'Connected',
        'Receiver found and ready. Tap the microphone to start sending audio.',
      ),
      _AppState.streaming => (
        Icons.graphic_eq,
        Colors.red,
        'Streaming',
        'Sending live microphone audio to the receiver over UDP.',
      ),
      _AppState.error => (
        Icons.error_outline,
        theme.colorScheme.error,
        'Error',
        'Something went wrong. Check the message below and try again.',
      ),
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
              'APP STATUS',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.outline,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(description, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.state, required this.message});

  final _AppState state;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color, title) = switch (state) {
      _AppState.searching => (
        Icons.wifi_find,
        theme.colorScheme.primary,
        'Checking receiver…',
      ),
      _AppState.connected => (
        Icons.check_circle,
        Colors.green,
        'Connection established',
      ),
      _AppState.streaming => (
        Icons.graphic_eq,
        Colors.red,
        'Streaming audio',
      ),
      _AppState.error => (
        Icons.error_outline,
        theme.colorScheme.error,
        'Unexpected error',
      ),
      _AppState.disconnected => (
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
          ],
        ),
      ),
    );
  }
}

class _ConnectionAction extends StatelessWidget {
  const _ConnectionAction({
    required this.state,
    required this.isBusy,
    required this.onConnect,
    required this.onToggleRecording,
  });

  final _AppState state;
  final bool isBusy;
  final VoidCallback onConnect;
  final VoidCallback onToggleRecording;

  @override
  Widget build(BuildContext context) {
    final isRecording = state == _AppState.streaming;
    final hasReceiver =
        state == _AppState.connected || state == _AppState.streaming;

    if (!hasReceiver) {
      final connecting = state == _AppState.searching;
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
            child: Icon(isRecording ? Icons.stop : Icons.mic, size: 40),
          ),
        ),
      ],
    );
  }
}
