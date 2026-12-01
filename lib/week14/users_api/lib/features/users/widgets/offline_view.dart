import 'package:flutter/material.dart';

/// The offline state: no data, no connection, one action.
class OfflineView extends StatelessWidget {
  const OfflineView({super.key, required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off, size: 56),
          const SizedBox(height: 12),
          const Text('No connection'),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
