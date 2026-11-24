import 'package:flutter/material.dart';

/// The filter row: All + every city the loaded users have.
class CityFilter extends StatelessWidget {
  const CityFilter({
    super.key,
    required this.cities,
    required this.selected,
    required this.onChanged,
  });

  final List<String> cities;
  final String? selected;
  final Future<void> Function(String? city) onChanged;

  @override
  Widget build(BuildContext context) {
    if (cities.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: selected == null,
            onSelected: (_) => onChanged(null),
          ),
          for (final city in cities) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(city),
              selected: selected == city,
              onSelected: (_) => onChanged(city),
            ),
          ],
        ],
      ),
    );
  }
}
