import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/ui/app_routes.dart';
import '../trips/trip_form_args.dart';
import 'country.dart';

class CountryDetailScreen extends StatelessWidget {
  const CountryDetailScreen({super.key, required this.country});

  final Country country;

  Future<void> _openMap(BuildContext context) async {
    final raw = country.mapUrl;
    if (raw == null || raw.isEmpty) {
      _say(context, 'No coordinates for ${country.name}.');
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
      _say(context, '${country.name} added to your trips.');
    }
  }

  void _say(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(country.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: _flag()),
          const SizedBox(height: 16),
          Text(
            country.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            '${country.codeLabel} · ${country.region.label}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          ..._facts(),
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

  Widget _flag() => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: country.flagUrl.isEmpty
        ? const SizedBox(
            height: 160,
            width: 240,
            child: ColoredBox(color: Colors.black12),
          )
        : Image.network(
            country.flagUrl,
            height: 160,
            fit: BoxFit.contain,
            semanticLabel: country.flagAlt,
            errorBuilder: (_, _, _) => const SizedBox(
              height: 160,
              width: 240,
              child: ColoredBox(
                color: Colors.black12,
                child: Icon(Icons.flag_outlined, size: 48),
              ),
            ),
          ),
  );

  List<Widget> _facts() => [
    _InfoRow(
      icon: Icons.location_city,
      label: 'Capital',
      value: country.capitalLabel,
    ),
    _InfoRow(icon: Icons.public, label: 'Region', value: country.region.label),
    if (!country.adminRegion.isEmpty)
      _InfoRow(
        icon: Icons.account_balance,
        label: 'Admin region',
        value: country.adminRegion.label,
      ),
    _InfoRow(
      icon: Icons.trending_up,
      label: 'Income level',
      value: country.incomeLevel.label,
    ),
    _InfoRow(
      icon: Icons.account_balance_wallet_outlined,
      label: 'Lending type',
      value: country.lendingType.label,
    ),
    _InfoRow(
      icon: Icons.place_outlined,
      label: 'Coordinates',
      value: country.coordinatesLabel,
    ),
  ];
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
