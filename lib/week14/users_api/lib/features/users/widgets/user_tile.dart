import 'package:flutter/material.dart';

import '../user.dart';
import '../user_detail_screen.dart';

/// One row of the list. A widget (not a _buildRow method) so it can be const,
/// rebuild on its own, appear by name in DevTools, and be tested in isolation.
class UserTile extends StatelessWidget {
  const UserTile({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        child: Text(user.name.isEmpty ? '?' : user.name[0]),
      ),
      title: Text(user.name),
      subtitle: Text('${user.email} - ${user.city}'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => UserDetailScreen(user: user)),
      ),
    );
  }
}
