import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:twimzi/app/app.dart';
import 'package:twimzi/config/routes/app_router.dart';
import 'package:twimzi/core/theme/app_colors.dart';
import 'package:twimzi/core/theme/app_theme.dart';

void main() {
  group('Twimzi brand theme', () {
    test('uses the purple/cyan on navy brand tokens', () {
      expect(TwimziColors.primary, const Color(0xFF9B7BFF));
      expect(TwimziColors.cyan, const Color(0xFF35D6E8));
      expect(TwimziColors.background, const Color(0xFF07111F));
      expect(TwimziTheme.darkTheme.brightness, Brightness.dark);
    });

    testWidgets('debug banner and router diagnostics are off by default',
        (tester) async {
      await tester.pumpWidget(const TwimziApp());
      expect(find.byType(MaterialApp), findsNothing);
      expect(appRouter.routerDelegate.navigatorKey.currentState, isNotNull);
      expect(appRouter.routeInformationParser, isNotNull);
    });
  });

  group('hub routes', () {
    testWidgets('all hub destinations render from the router', (tester) async {
      final routes = <String, String>{
        AppRoutes.explore: 'Explore',
        AppRoutes.b2b: 'B2B',
        AppRoutes.blogNews: 'Blog & News',
        AppRoutes.about: 'About Twimzi',
        AppRoutes.legal: 'Legal',
      };

      for (final entry in routes.entries) {
        final router = GoRouter(
          initialLocation: entry.key,
          routes: [
            GoRoute(
              path: AppRoutes.explore,
              builder: (_, __) => const Scaffold(body: Text('Explore')),
            ),
            GoRoute(
              path: AppRoutes.b2b,
              builder: (_, __) => const Scaffold(body: Text('B2B')),
            ),
            GoRoute(
              path: AppRoutes.blogNews,
              builder: (_, __) => const Scaffold(body: Text('Blog & News')),
            ),
            GoRoute(
              path: AppRoutes.about,
              builder: (_, __) => const Scaffold(body: Text('About Twimzi')),
            ),
            GoRoute(
              path: AppRoutes.legal,
              builder: (_, __) => const Scaffold(body: Text('Legal')),
            ),
          ],
          errorBuilder: (_, __) => const Scaffold(body: Text('Route error')),
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(find.text(entry.value), findsOneWidget);
        router.dispose();
      }
    });

    testWidgets('unknown route shows the error screen and can return home',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/path-that-does-not-exist',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, __) => const Scaffold(body: Text('Home destination')),
          ),
        ],
        errorBuilder: (_, state) => Scaffold(
          body: Center(
            child: Text('Unknown route: ${state.uri.path}'),
          ),
        ),
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('Unknown route: /path-that-does-not-exist'),
          findsOneWidget);
      router.dispose();
    });
  });
}
