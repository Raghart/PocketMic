import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'emisor_controller.dart';
import 'emisor_state.dart';
import 'widgets/connection_action.dart';
import 'widgets/discovery_panel.dart';
import 'widgets/emisor_app_bar.dart';
import 'widgets/live_metrics_section.dart';
import 'widgets/status_card.dart';
import 'widgets/streaming_timer_card.dart';

/// Pantalla principal del emisor.
class EmisorPage extends StatefulWidget {
  const EmisorPage({super.key});

  @override
  State<EmisorPage> createState() => _EmisorPageState();
}

class _EmisorPageState extends State<EmisorPage> {
  late final EmisorController _controller;
  StreamSubscription<String>? _messagesSubscription;

  @override
  void initState() {
    super.initState();
    _controller = EmisorController();
    _messagesSubscription = _controller.messages.listen(_showMessage);
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    _controller.dispose();
    super.dispose();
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          appBar: EmisorAppBar(
            hasReceiver: _controller.hasReceiver,
            isBusy: _controller.isBusy,
            onCloseConnection: _controller.closeConnection,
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
                          if (_controller.hasReceiver)
                            StatusCard(
                              state: _controller.state,
                              message: _controller.statusMessage,
                              errorTitle: _controller.errorTitle,
                            )
                          else
                            DiscoveryPanel(
                              state: _controller.state,
                              message: _controller.statusMessage,
                              errorTitle: _controller.errorTitle,
                            ),
                          if (_controller.hasReceiver) ...[
                            const SizedBox(height: 16),
                            StreamingTimerCard(
                              elapsed: _controller.streamingElapsed,
                            ),
                          ],
                          if (_controller.state == EmisorState.streaming) ...[
                            const SizedBox(height: 16),
                            LiveMetricsSection(
                              metrics: _controller.linkMetrics,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                  child: ConnectionAction(
                    state: _controller.state,
                    isBusy: _controller.isBusy,
                    onConnect: _controller.connect,
                    onToggleRecording: _controller.toggleRecording,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
