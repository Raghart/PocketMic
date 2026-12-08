import 'package:material_ui/material_ui.dart';

/// Barra superior de la pantalla del emisor.
class EmisorAppBar extends StatelessWidget implements PreferredSizeWidget {
  const EmisorAppBar({
    super.key,
    required this.hasReceiver,
    required this.isBusy,
    required this.onCloseConnection,
  });

  final bool hasReceiver;
  final bool isBusy;
  final VoidCallback onCloseConnection;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppBar(
      backgroundColor: theme.colorScheme.inversePrimary,
      title: const Text('Sender'),
      actions: [
        if (hasReceiver)
          IconButton(
            onPressed: isBusy ? null : onCloseConnection,
            tooltip: 'Close connection',
            icon: const Icon(Icons.link_off),
          ),
      ],
    );
  }
}
