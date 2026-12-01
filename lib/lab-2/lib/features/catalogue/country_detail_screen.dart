import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/ui/app_routes.dart';
import 'country.dart';

class CountryDetailScreen extends StatelessWidget {
  const CountryDetailScreen({super.key, required this.country});

  final Country country;

  Future<void> _openMap(BuildContext context) async {
    final raw = country.mapUrl;
    if (raw == null || raw.isEmpty) {
      _say(context, 'No map link for ${country.name.common}.');
      return;
    }
    final opened = await launchUrl(
      Uri.parse(raw),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      _say(context, 'Could not open the map link.');
    }
  }

  Future<void> _addTrip(BuildContext context) async {
    final saved = await Navigator.of(context)
        .pushNamed(Routes.tripForm, arguments: TripFormArgs(country: country));
    if (saved != null && context.mounted) {
      _say(context, '${country.name.common} added to your trips.');
    }
  }

  void _say(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final number = NumberFormat.decimalPattern();

    return Scaffold(
      appBar: AppBar(title: Text(country.name.common)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: country.flags.png.isEmpty
                  ? const SizedBox(
                      height: 160,
                      width: 240,
                      child: ColoredBox(color: Colors.black12),
                    )
                  : Image.network(
                      country.flags.png,
                      height: 160,
                      fit: BoxFit.contain,
                      semanticLabel: country.flags.alt,
                      errorBuilder: (_, _, _) => const SizedBox(
                        height: 160,
                        width: 240,
                        child: ColoredBox(
                          color: Colors.black12,
                          child: Icon(Icons.flag_outlined, size: 48),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            country.name.official,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            '${country.code} · ${country.region}'
            '${country.subregion == null ? '' : ' · ${country.subregion}'}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          _InfoRow(
            icon: Icons.location_city,
            label: 'Capital',
            value: country.capitalLabel,
          ),
          _InfoRow(
            icon: Icons.groups,
            label: 'Population',
            value: number.format(country.population),
          ),
          _InfoRow(
            icon: Icons.map_outlined,
            label: 'Area',
            value: country.area == null
                ? 'Unknown'
                : '${number.format(country.area)} km²',
          ),
          _InfoRow(
            icon: Icons.density_small,
            label: 'Density',
            value: country.populationPerKm2 == null
                ? 'Unknown'
                : '${country.populationPerKm2!.toStringAsFixed(1)} /km²',
          ),
          _InfoRow(
            icon: Icons.payments_outlined,
            label: 'Currency',
            value: country.currencyLabel,
          ),
          _InfoRow(
            icon: Icons.translate,
            label: 'Languages',
            value: country.languageLabel,
          ),
          _InfoRow(
            icon: Icons.schedule,
            label: 'Timezones',
            value: country.timezones.isEmpty
                ? 'Unknown'
                : country.timezones.join(', '),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => unawaited(_addTrip(context)),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Add to my collection'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => unawaited(_openMap(context)),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open map link'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        SizedBox(
          width: 92,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}
