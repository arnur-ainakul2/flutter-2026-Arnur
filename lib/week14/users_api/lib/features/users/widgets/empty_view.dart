import 'package:flutter/material.dart';

/// The ready-but-empty state (for example: no users in the chosen city).
class EmptyView extends StatelessWidget {
  const EmptyView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('No users for this city'));
  }
}
