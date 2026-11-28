import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gunsonu/core/router/routes.dart';
import 'package:gunsonu/features/auth/presentation/widgets/auth_page.dart';

void main() {
  testWidgets('AuthPage: geri oku pop edilemiyorsa girişe götürür', (tester) async {
    final router = GoRouter(
      initialLocation: '/x',
      routes: [
        GoRoute(
          path: '/x',
          builder: (_, _) => const AuthPage(showBack: true, children: [Text('içerik')]),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const Scaffold(body: Text('O2')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.text('O2'), findsOneWidget);
  });
}
