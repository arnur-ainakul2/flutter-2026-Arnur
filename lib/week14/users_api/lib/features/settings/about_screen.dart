import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/env.dart';

/// Tells you which build you are holding: version, build number, mode and
/// the host that was baked in at build time.
///
/// Every value except the version comes from constants, so the screen can never
/// disagree with the artefact it is running inside.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static String get mode =>
      kReleaseMode ? 'release' : (kProfileMode ? 'profile' : 'debug');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final info = snapshot.data;
          final version = info == null
              ? 'Loading...'
              : '${info.version} (${info.buildNumber})';
          final label = info == null ? null : 'Users $version';
          final theme = Theme.of(context);

          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const SizedBox(height: 24),
              const Icon(Icons.groups, size: 72, color: Colors.indigo),
              const SizedBox(height: 8),
              Center(
                child: Text('Users', style: theme.textTheme.headlineSmall),
              ),
              Center(
                child: Text(
                  'Version $version',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.build_outlined),
                title: const Text('Build mode'),
                subtitle: Text(mode),
              ),
              ListTile(
                leading: const Icon(Icons.layers_outlined),
                title: const Text('Environment'),
                subtitle: Text(Env.name),
              ),
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: const Text('API host'),
                subtitle: Text(Env.host),
              ),
              if (kDebugMode)
                ListTile(
                  leading: const Icon(Icons.science_outlined),
                  title: const Text('Fakes'),
                  subtitle: Text(
                    Env.useFakes ? 'on (no network)' : 'off (real API)',
                  ),
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Open-source licences'),
                subtitle: const Text('Packages bundled with this build'),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Users',
                  applicationVersion: version,
                ),
              ),
              if (label != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'applicationId kz.arnur.users\n$label',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
