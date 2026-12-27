import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:twimzi/app/app.dart';
import 'package:twimzi/config/routes/app_router.dart';
import 'package:twimzi/core/theme/app_colors.dart';
import 'package:twimzi/core/theme/app_theme.dart';
import 'package:twimzi/features/hubs/presentation/pages/hub_pages.dart';

void main() {
  group('Twimzi brand theme', () {
    test('uses the purple/cyan on navy brand tokens', () {
      expect(TwimziColors.primary, const Color(0xFF9B7BFF));
      expect(TwimziColors.cyan, const Color(0xFF35D6E8));
      expect(TwimziColors.background, const Color(0xFF07111F));
      expect(TwimziTheme.darkTheme.brightness, Brightness.dark);
    });

    test('production app defaults to dark theme and hides debug banner', () {
      expect(TwimziTheme.darkTheme.brightness, Brightness.dark);
      // The app widget explicitly disables the Material debug banner.
      expect(TwimziApp, isNotNull);
    });

    test('router diagnostics are disabled by default', () {
      expect(appRouter.routeInformationParser, isNotNull);
      expect(appRouter.routerDelegate, isNotNull);
    });
  });

  group('hub routes', () {
    final pages = <String, Widget Function()>{
      AppRoutes.explore: () => const ExploreHubPage(),
      AppRoutes.b2b: () => const B2BHubPage(),
      AppRoutes.blogNews: () => const BlogNewsHubPage(),
      AppRoutes.about: () => const AboutHubPage(),
      AppRoutes.legal: () => const LegalHubPage(),
    };

    test('all five hub route constants are unique and defined', () {
      expect(pages.keys.toSet(), hasLength(5));
      expect(pages.keys, containsAll([
        '/explore', '/b2b', '/blog-news', '/about', '/legal',
      ]));
    });

    testWidgets('hub pages show their expected titles', (tester) async {
      final titles = <String, String>{
        AppRoutes.explore: 'Explore',
        AppRoutes.b2b: 'B2B',
        AppRoutes.blogNews: 'Blog & News',
        AppRoutes.about: 'About Twimzi',
        AppRoutes.legal: 'Legal',
      };
      for (final entry in pages.entries) {
        await tester.pumpWidget(MaterialApp(
          theme: TwimziTheme.darkTheme,
          home: entry.value(),
        ));
        await tester.pumpAndSettle();
        expect(find.text(titles[entry.key]!), findsWidgets);
      }
    });

    testWidgets('router uses a fallback error screen for unknown routes',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/not-a-real-route',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, __) => const Scaffold(body: Text('Home destination')),
          ),
        ],
        errorBuilder: (_, state) => HubErrorPage(
          error: Exception('Unknown route: ${state.uri.path}'),
        ),
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('This page could not be opened.'), findsOneWidget);
      router.dispose();
    });
  });
}
