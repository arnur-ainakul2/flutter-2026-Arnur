import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:users_api/features/settings/about_screen.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Users',
      packageName: 'kz.arnur.users',
      version: '1.0.1',
      buildNumber: '2',
      buildSignature: '',
    );
  });

  testWidgets('About shows the version, mode, environment and host', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Version 1.0.1 (2)'), findsOneWidget);
    expect(find.text('debug'), findsOneWidget);
    expect(find.text('local'), findsOneWidget);
    expect(find.text('jsonplaceholder.typicode.com'), findsOneWidget);
    expect(find.text('Open-source licences'), findsOneWidget);
  });
}
