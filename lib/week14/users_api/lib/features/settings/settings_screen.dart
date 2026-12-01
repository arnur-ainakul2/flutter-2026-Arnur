import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/env.dart';
import '../auth/auth_model.dart';
import '../users/users_model.dart';
import 'about_screen.dart';
import 'settings_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Debug-only: change the host the app talks to, persist it, and reload.
  /// The app is compiled with one Env.host; this is the escape hatch for a
  /// tester who needs a laptop or a dead host without rebuilding.
  Future<void> _pickHost(BuildContext context) async {
    final api = context.read<ApiClient>();
    final settings = context.read<SettingsModel>();
    final users = context.read<UsersModel>();
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController(text: api.host);

    final picked = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Developer: API host'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Host',
                hintText: 'jsonplaceholder.typicode.com',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Takes effect immediately and is stored in shared_preferences.\n'
              'Presets: jsonplaceholder.typicode.com, example.invalid, '
              '10.0.2.2:8080',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, Env.host),
            child: const Text('Build default'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (picked == null || picked.isEmpty) return;

    api.host = picked;
    await settings.setDevApiHost(picked == Env.host ? null : picked);
    await users.load();
    messenger.showSnackBar(SnackBar(content: Text('API host: ${api.host}')));
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    final users = context.watch<UsersModel>();
    final cities = users.cities;
    final selected = users.city;
    final apiHost = context.watch<ApiClient>().host;

    // The dropdown asserts if the value is not among the items.
    final options = <String>[
      ...cities,
      if (selected != null && !cities.contains(selected)) selected,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Dark mode'),
            value: settings.dark,
            onChanged: settings.setDark,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: DropdownButtonFormField<String?>(
              initialValue: selected,
              decoration: const InputDecoration(
                labelText: 'City filter',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All cities'),
                ),
                for (final c in options)
                  DropdownMenuItem<String?>(value: c, child: Text(c)),
              ],
              onChanged: users.setCity,
            ),
          ),
          if (kDebugMode) ...[
            const Divider(),
            ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Developer: API host'),
              subtitle: Text(apiHost),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _pickHost(context),
            ),
          ],
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            subtitle: const Text('Version, build mode and environment'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () async {
              final nav = Navigator.of(context);
              await context.read<AuthModel>().logout();
              nav.popUntil((r) => r.isFirst);
            },
          ),
        ],
      ),
    );
  }
}
