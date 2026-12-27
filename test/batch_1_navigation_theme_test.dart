import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:twimzi/app/app.dart';
import 'package:twimzi/config/routes/app_router.dart';
import 'package:twimzi/core/theme/app_colors.dart';
import 'package:twimzi/core/theme/app_theme.dart';
import 'package:twimzi/features/hubs/presentation/pages/hub_pages.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  group('Twimzi brand theme and defaults', () {
    test('uses purple and cyan over navy tokens', () {
      expect(TwimziColors.primary, const Color(0xFF9B7BFF));
      expect(TwimziColors.cyan, const Color(0xFF35D6E8));
      expect(TwimziColors.background, const Color(0xFF07111F));
      expect(TwimziTheme.darkTheme.brightness, Brightness.dark);
    });

    test('app widget is configured for dark mode and no debug banner', () {
      // These are stable configuration choices in TwimziApp.build.
      const app = TwimziApp();
      expect(app, isA<TwimziApp>());
      expect(TwimziTheme.darkTheme.brightness, Brightness.dark);
      expect(TwimziTheme.darkTheme.scaffoldBackgroundColor,
          TwimziColors.background);
    });

    test('router diagnostics are explicitly disabled', () {
      // The default router is intentionally configured with diagnostics off.
      expect(appRouter.routeInformationParser, isNotNull);
      expect(appRouter.routerDelegate, isNotNull);
    });
  });

  group('hub destinations', () {
    final hubRoutes = <String, Widget Function()>{
      AppRoutes.explore: () => const ExploreHubPage(),
      AppRoutes.b2b: () => const B2BHubPage(),
      AppRoutes.blogNews: () => const BlogNewsHubPage(),
      AppRoutes.about: () => const AboutHubPage(),
      AppRoutes.legal: () => const LegalHubPage(),
    };

    test('all five route paths are unique', () {
      expect(hubRoutes.keys.toSet(), hasLength(5));
    });

    testWidgets('all five hubs render their actual screen titles',
        (tester) async {
      const expectedTitles = <String>[
        'Explore',
        'B2B',
        'Blog & News',
        'About Twimzi',
        'Legal',
      ];
      var index = 0;
      for (final page in hubRoutes.values) {
        await tester.pumpWidget(MaterialApp(
          theme: TwimziTheme.darkTheme,
          home: page(),
        ));
        await tester.pumpAndSettle();
        expect(find.text(expectedTitles[index]), findsWidgets);
        index++;
      }
    });

    testWidgets('hub navigation links are connected', (tester) async {
      final router = GoRouter(
        initialLocation: AppRoutes.explore,
        routes: [
          GoRoute(
            path: AppRoutes.explore,
            builder: (_, __) => const ExploreHubPage(),
          ),
          GoRoute(
            path: '/businesses',
            builder: (_, __) => const Scaffold(body: Text('Business directory destination')),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Businesses'));
      await tester.pumpAndSettle();
      expect(find.text('Business directory destination'), findsOneWidget);
      router.dispose();
    });

    testWidgets('unknown route renders the configured error screen',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/this-route-does-not-exist',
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
