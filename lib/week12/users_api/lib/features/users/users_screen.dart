import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/settings/settings_model.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import 'user_detail_screen.dart';
import 'users_model.dart';

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<UsersModel>();
    final city = context.watch<SettingsModel>().city;

    final visible = city == null
        ? model.items
        : model.items.where((u) => u.city == city).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(city == null ? 'Users' : 'Users · $city'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            tooltip: 'Profile',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: switch (model.status) {
        LoadStatus.loading => const Center(child: CircularProgressIndicator()),
        LoadStatus.offline => _Message(
          icon: Icons.wifi_off,
          text: 'Offline. No saved data yet.',
          onRetry: model.load,
        ),
        LoadStatus.error => _Message(
          icon: Icons.error_outline,
          text: model.error ?? 'Something went wrong',
          onRetry: model.load,
        ),
        LoadStatus.ready => Column(
          children: [
            if (model.fromCache)
              MaterialBanner(
                leading: const Icon(Icons.cloud_off),
                content: const Text('Saved data · no connection'),
                actions: [
                  TextButton(onPressed: model.load, child: const Text('Retry')),
                ],
              ),
            Expanded(
              child: visible.isEmpty
                  ? const Center(child: Text('No users for this city'))
                  : ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, i) {
                        final u = visible[i];
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(u.name.isEmpty ? '?' : u.name[0]),
                          ),
                          title: Text(u.name),
                          subtitle: Text('${u.email} · ${u.city}'),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => UserDetailScreen(user: u),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.text,
    required this.onRetry,
  });

  final IconData icon;
  final String text;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56),
          const SizedBox(height: 12),
          Text(text),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
