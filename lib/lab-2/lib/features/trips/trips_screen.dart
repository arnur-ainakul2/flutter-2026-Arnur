import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/ui/app_routes.dart';
import '../../core/ui/state_views.dart';
import 'trip.dart';
import 'trip_form_args.dart';
import 'trips_model.dart';
import 'widgets/trip_tile.dart';

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final model = context.read<TripsModel>();
      if (model.items.isEmpty && !model.loading) {
        unawaited(model.load());
      }
    });
  }

  Future<void> _openForm({Trip? trip}) async {
    final saved = await Navigator.of(context)
        .pushNamed(Routes.tripForm, arguments: TripFormArgs(trip: trip));
    if (saved != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(trip == null ? 'Trip added.' : 'Trip updated.')),
      );
    }
  }

  Future<bool> _confirm(Trip trip) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this trip?'),
        content: Text(
          '${trip.countryName} will be removed from the server too.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  /// Returns true only when the server confirmed the delete.
  Future<bool> _delete(Trip trip) async {
    if (!await _confirm(trip)) return false;
    if (!mounted) return false;
    try {
      return await context.read<TripsModel>().delete(trip.id);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(apiMessage(error))));
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<TripsModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('My trips')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => unawaited(_openForm()),
        icon: const Icon(Icons.add),
        label: const Text('Trip'),
      ),
      body: _body(model),
    );
  }

  Widget _body(TripsModel model) {
    if (model.loading && model.items.isEmpty) {
      return const LoadingView(label: 'Loading your trips...');
    }
    if (model.error != null) {
      return ErrorView(message: apiMessage(model.error!), onRetry: model.retry);
    }
    if (model.items.isEmpty) {
      return EmptyView(
        title: 'No trips yet',
        message: 'Open a country and add it, or create a trip here.',
        icon: Icons.luggage_outlined,
        actionLabel: 'Add a trip',
        onAction: () => unawaited(_openForm()),
      );
    }
    return RefreshIndicator(
      onRefresh: model.load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        itemCount: model.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final trip = model.items[index];
          return Dismissible(
            key: ValueKey(trip.id),
            direction: DismissDirection.endToStart,
            confirmDismiss: (_) => _delete(trip),
            background: ColoredBox(
              color: Theme.of(context).colorScheme.errorContainer,
              child: const Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: EdgeInsets.only(right: 24),
                  child: Icon(Icons.delete_outline),
                ),
              ),
            ),
            child: TripTile(
              trip: trip,
              onEdit: () => unawaited(_openForm(trip: trip)),
              onDelete: () => unawaited(_delete(trip)),
            ),
          );
        },
      ),
    );
  }
}
