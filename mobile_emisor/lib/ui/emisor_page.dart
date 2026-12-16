import 'package:material_ui/material_ui.dart';

import '../theme/emisor_theme.dart';
import 'emisor_controller.dart';
import 'widgets/connection_action.dart';
import 'widgets/discovery_panel.dart';
import 'widgets/emisor_app_bar.dart';
import 'widgets/streaming_panel.dart';

/// Pantalla principal del emisor.
class EmisorPage extends StatefulWidget {
  const EmisorPage({super.key});

  @override
  State<EmisorPage> createState() => _EmisorPageState();
}

class _EmisorPageState extends State<EmisorPage> {
  late final EmisorController _controller = EmisorController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: EmisorColors.backgroundGradient,
          ),
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: _controller.hasReceiver ? const EmisorAppBar() : null,
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        // Sin margen horizontal: el visualizador de audio del
                        // panel llega hasta los bordes de la pantalla. El
                        // encabezado y el pie conservan su margen en
                        // `PanelFrame`.
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 380),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final offset = Tween<Offset>(
                              begin: const Offset(0, 0.03),
                              end: Offset.zero,
                            ).animate(animation);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: offset,
                                child: child,
                              ),
                            );
                          },
                          child: _controller.hasReceiver
                              ? StreamingPanel(
                                  key: const ValueKey('streaming-panel'),
                                  state: _controller.state,
                                  elapsed: _controller.streamingElapsed,
                                  linkMetrics: _controller.linkMetrics,
                                  audioLevel: _controller.audioLevel,
                                )
                              : DiscoveryPanel(
                                  key: const ValueKey('discovery-panel'),
                                  state: _controller.state,
                                  message: _controller.statusMessage,
                                  messageIsError:
                                      _controller.statusMessageIsError,
                                  errorTitle: _controller.errorTitle,
                                ),
                        ),
                      ),
                    ),
                  ),
                  if (_controller.alertMessage case final alert?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                      child: Text(
                        alert,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: EmisorColors.error,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: ConnectionAction(
                        key: ValueKey(
                          'connection-${_controller.hasReceiver ? 'receiver' : 'discovery'}',
                        ),
                        state: _controller.state,
                        isBusy: _controller.isBusy,
                        onConnect: _controller.connect,
                        onToggleRecording: _controller.toggleRecording,
                        onCloseConnection: _controller.closeConnection,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
