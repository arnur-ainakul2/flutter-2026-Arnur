import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../catalogue/catalogue_screen.dart';
import '../settings/settings_screen.dart';
import '../trips/trips_model.dart';
import '../trips/trips_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // select: only the badge depends on the count, so a rating edit in the
    // same model does not rebuild the whole navigation bar.
    final tripCount = context.select<TripsModel, int>((model) => model.count);

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [CatalogueScreen(), TripsScreen(), SettingsScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: tripCount > 0,
              label: Text('$tripCount'),
              child: const Icon(Icons.luggage_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: tripCount > 0,
              label: Text('$tripCount'),
              child: const Icon(Icons.luggage),
            ),
            label: 'Trips',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
