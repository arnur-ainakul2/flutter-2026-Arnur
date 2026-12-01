import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/ui/app_routes.dart';
import '../auth/auth_model.dart';
import 'settings_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickPhoto(BuildContext context) async {
    final status = await Permission.photos.request();
    if (status.isPermanentlyDenied) {
      if (!context.mounted) return;
      final open = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Photo permission is blocked'),
          content: const Text(
            'Allow photo access in the system settings to choose a profile photo.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Open settings'),
            ),
          ],
        ),
      );
      if (open == true) await openAppSettings();
      return;
    }
    if (!status.isGranted && !status.isLimited) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo permission is required.')),
        );
      }
      return;
    }
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null || !context.mounted) return; // Cancel -> null
    await context.read<SettingsModel>().setAvatarPath(picked.path);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    final theme = Theme.of(context);
    final avatarPath = settings.avatarPath;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: theme.colorScheme.secondaryContainer,
              backgroundImage: avatarPath == null
                  ? null
                  : FileImage(File(avatarPath)),
              child: avatarPath == null
                  ? const Icon(Icons.person, size: 44)
                  : null,
            ),
          ),
          Center(
            child: TextButton.icon(
              onPressed: () => unawaited(_pickPhoto(context)),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Change photo'),
            ),
          ),
          const Divider(),
          SwitchListTile(
            value: settings.dark,
            onChanged: (value) => unawaited(settings.setDark(value)),
            title: const Text('Dark mode'),
            secondary: const Icon(Icons.dark_mode_outlined),
          ),
          ListTile(
            leading: const Icon(Icons.public),
            title: const Text('Default region'),
            subtitle: Text(settings.defaultRegion ?? 'No default filter'),
            trailing: DropdownButton<String>(
              value: settings.defaultRegion ?? '',
              underline: const SizedBox.shrink(),
              items: [
                const DropdownMenuItem(value: '', child: Text('None')),
                for (final region in SettingsModel.regions)
                  DropdownMenuItem(value: region, child: Text(region)),
              ],
              onChanged: (value) => unawaited(
                settings.setDefaultRegion(
                  value == null || value.isEmpty ? null : value,
                ),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            subtitle: const Text('Version, build mode and environment'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                unawaited(Navigator.of(context).pushNamed(Routes.about)),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => unawaited(context.read<AuthModel>().signOut()),
          ),
        ],
      ),
    );
  }
}
