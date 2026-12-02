import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ui/app_routes.dart';
import '../../core/ui/state_views.dart';
import '../settings/settings_model.dart';
import 'catalogue_model.dart';
import 'country.dart';
import 'country_args.dart';
import 'widgets/country_card.dart';

class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key});

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final model = context.read<CatalogueModel>();
      if (model.items.isEmpty && !model.loading) {
        unawaited(model.load());
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) unawaited(context.read<CatalogueModel>().load(query: value));
    });
  }

  void _submit(String value) {
    _debounce?.cancel();
    unawaited(context.read<CatalogueModel>().load(query: value));
  }

  void _clearFilters() {
    _search.clear();
    final model = context.read<CatalogueModel>();
    model.setRegion(null);
    unawaited(model.load(query: ''));
  }

  void _open(Country country) {
    unawaited(
      Navigator.of(context)
          .pushNamed(Routes.country, arguments: CountryArgs(country)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CatalogueModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Explore')),
      body: Column(
        children: [
          _searchField(),
          _regionRow(model),
          if (model.fromCache) StaleBanner(savedAt: model.savedAt),
          Expanded(child: _body(model)),
        ],
      ),
    );
  }

  Widget _searchField() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
    child: TextField(
      controller: _search,
      textInputAction: TextInputAction.search,
      onChanged: _onQueryChanged,
      onSubmitted: _submit,
      decoration: InputDecoration(
        hintText: 'Search countries',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                onPressed: _clearFilters,
                icon: const Icon(Icons.clear),
              ),
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    ),
  );

  Widget _regionRow(CatalogueModel model) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      children: [
        const Icon(Icons.public, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButton<String>(
            value: model.region ?? '',
            isExpanded: true,
            underline: const SizedBox.shrink(),
            items: [
              const DropdownMenuItem(value: '', child: Text('All regions')),
              for (final region in SettingsModel.regions)
                DropdownMenuItem(
                  value: region,
                  child: Text(region, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) =>
                model.setRegion(value == null || value.isEmpty ? null : value),
          ),
        ),
        const SizedBox(width: 8),
        if (model.items.isNotEmpty) Text('${model.items.length} countries'),
      ],
    ),
  );

  Widget _body(CatalogueModel model) {
    if (model.loading && model.items.isEmpty) {
      return const LoadingView(label: 'Loading countries...');
    }
    if (model.error != null) {
      return ErrorView(message: apiMessage(model.error!), onRetry: model.retry);
    }
    if (model.items.isEmpty) {
      return EmptyView(
        title: model.query.isEmpty ? 'No countries' : 'Nothing matches',
        message: model.query.isEmpty
            ? 'The catalogue came back empty.'
            : 'No country matches "${model.query}".',
        icon: Icons.public_off,
        actionLabel: 'Clear filters',
        onAction: _clearFilters,
      );
    }
    return RefreshIndicator(
      onRefresh: model.load,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 600) {
            return _grid(constraints.maxWidth, model.items);
          }
          return _list(model.items);
        },
      ),
    );
  }

  Widget _grid(double width, List<Country> items) {
    final columns = (width / 360).floor().clamp(2, 4);
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: 96,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) =>
          CountryCard(country: items[index], onTap: () => _open(items[index])),
    );
  }

  Widget _list(List<Country> items) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(12),
    itemCount: items.length,
    separatorBuilder: (_, _) => const SizedBox(height: 8),
    itemBuilder: (context, index) =>
        CountryCard(country: items[index], onTap: () => _open(items[index])),
  );
}
