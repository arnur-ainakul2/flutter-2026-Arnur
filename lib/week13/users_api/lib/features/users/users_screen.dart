import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import 'users_model.dart';
import 'widgets/city_filter.dart';
import 'widgets/empty_view.dart';
import 'widgets/error_view.dart';
import 'widgets/offline_banner.dart';
import 'widgets/offline_view.dart';
import 'widgets/user_tile.dart';
import 'widgets/users_header.dart';

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<UsersModel>();
    return Scaffold(
      appBar: const UsersHeader(),
      body: Column(
        children: [
          CityFilter(
            cities: model.cities,
            selected: model.city,
            onChanged: model.setCity,
          ),
          if (model.fromCache && model.error == null)
            OfflineBanner(onRetry: model.load),
          Expanded(child: _content(model)),
        ],
      ),
    );
  }

  Widget _content(UsersModel model) {
    if (model.loading && model.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = model.error;
    if (error is NoConnectionException) {
      return OfflineView(onRetry: model.load);
    }
    if (error is ApiException) {
      return ErrorView(message: error.message, onRetry: model.load);
    }
    if (error != null) {
      return ErrorView(message: '$error', onRetry: model.load);
    }
    final visible = model.visibleItems;
    if (visible.isEmpty) return const EmptyView();
    return ListView.builder(
      itemCount: visible.length,
      itemBuilder: (context, index) => UserTile(user: visible[index]),
    );
  }
}
