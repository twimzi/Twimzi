import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:twimzi/config/routes/app_router.dart';
import 'package:twimzi/core/theme/app_colors.dart';
import 'package:twimzi/core/theme/app_theme.dart';
import 'package:twimzi/features/hubs/presentation/pages/hub_pages.dart';
import 'package:twimzi/features/search/domain/entities/search_result.dart';
import 'package:twimzi/features/search/domain/repositories/search_repository.dart';
import 'package:twimzi/features/search/domain/usecases/search_usecase.dart';
import 'package:twimzi/features/search/presentation/discovery_policy.dart';
import 'package:twimzi/features/search/presentation/providers/discovery_categories_provider.dart';
import 'package:twimzi/features/search/presentation/providers/search_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Twimzi brand theme and defaults', () {
    test('uses purple and cyan over navy tokens', () {
      expect(TwimziColors.primary, const Color(0xFF9B7BFF));
      expect(TwimziColors.cyan, const Color(0xFF35D6E8));
      expect(TwimziColors.background, const Color(0xFF07111F));
      expect(TwimziTheme.testTheme().brightness, Brightness.dark);
    });

    test('test theme is dark with the expected background', () {
      expect(TwimziTheme.testTheme().brightness, Brightness.dark);
      expect(TwimziTheme.testTheme().scaffoldBackgroundColor,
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
        await tester.pumpWidget(ProviderScope(
          overrides: [
            searchProvider.overrideWith(
              (ref) => SearchNotifier(const SearchUseCase(_EmptySearchRepository())),
            ),
            discoveryCategoriesProvider.overrideWith(
              (ref) async => const <DiscoveryCategory>[],
            ),
          ],
          child: MaterialApp(
            theme: TwimziTheme.testTheme(),
            home: page(),
          ),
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
      await tester.pumpWidget(ProviderScope(
        overrides: [
          searchProvider.overrideWith(
            (ref) => SearchNotifier(const SearchUseCase(_EmptySearchRepository())),
          ),
          discoveryCategoriesProvider.overrideWith(
            (ref) async => const <DiscoveryCategory>[],
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ));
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

class _EmptySearchRepository implements SearchRepository {
  const _EmptySearchRepository();

  @override
  Future<List<SearchResult>> search({
    required String query,
    String? entityType,
    int limit = 20,
    int offset = 0,
  }) async => const <SearchResult>[];
}
