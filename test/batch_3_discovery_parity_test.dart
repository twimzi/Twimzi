import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:twimzi/core/theme/app_theme.dart';
import 'package:twimzi/features/hubs/presentation/pages/hub_pages.dart';
import 'package:twimzi/features/search/domain/entities/search_result.dart';
import 'package:twimzi/features/search/domain/repositories/search_repository.dart';
import 'package:twimzi/features/search/domain/usecases/search_usecase.dart';
import 'package:twimzi/features/search/presentation/providers/search_provider.dart';
import 'package:twimzi/features/search/presentation/providers/discovery_categories_provider.dart';
import 'package:twimzi/features/search/presentation/discovery_policy.dart';
import 'package:twimzi/features/search/presentation/widgets/discovery_category_chips.dart';
import 'package:twimzi/features/search/presentation/widgets/discovery_result_card.dart';
import 'package:twimzi/features/search/presentation/widgets/discovery_state_view.dart';

void main() {
  group('Discovery query parity', () {
    test('trims query input and matches case-insensitively', () {
      expect(DiscoverySearchPolicy.normalizeQuery('  Coffee  '), 'Coffee');
      expect(
        DiscoverySearchPolicy.matchesQuery(
          query: '  COFFEE ',
          title: 'Coffee House',
          subtitle: 'Fresh Tea',
        ),
        isTrue,
      );
      expect(
        DiscoverySearchPolicy.matchesQuery(
          query: ' tea ',
          title: 'Coffee House',
          subtitle: 'Fresh Tea',
        ),
        isTrue,
      );
      expect(
        DiscoverySearchPolicy.matchesQuery(
          query: 'tools',
          title: 'Coffee House',
          subtitle: 'Fresh Tea',
        ),
        isFalse,
      );
    });

    test('entity filters behave consistently for all entry points', () {
      expect(DiscoverySearchPolicy.matchesEntityType(' ALL ', 'product'), isTrue);
      expect(DiscoverySearchPolicy.matchesEntityType('BUSINESS', 'business'), isTrue);
      expect(DiscoverySearchPolicy.matchesEntityType('business', 'product'), isFalse);
      expect(DiscoverySearchPolicy.matchesEntityType(null, 'service'), isTrue);
    });

    test('category labels are canonical and reset to All', () {
      expect(DiscoveryCategories.entityFilters.map((item) => item.label), [
        'All',
        'Businesses',
        'Products',
        'Services',
      ]);
      expect(DiscoverySearchPolicy.normalizeCategory('All'), '');
    });
  });

  group('Discovery result routes and cards', () {
    SearchResult makeResult({
      String id = 'business-1',
      String type = 'business',
      String title = 'Demo business',
    }) =>
        SearchResult(
          id: id,
          entityType: type,
          title: title,
          subtitle: 'Ludhiana',
          businessId: type == 'business' ? id : 'business-1',
          thumbnail: null,
          rating: 4.5,
          featured: true,
          score: 0.9,
        );

    test('each entity routes only to its supported detail destination', () {
      expect(discoveryRouteFor(makeResult()), '/business/business-1');
      expect(
        discoveryRouteFor(makeResult(id: 'product-8', type: 'product')),
        '/product/product-8',
      );
      expect(
        discoveryRouteFor(makeResult(id: 'service-3', type: 'service')),
        '/service-discovery-unavailable',
      );
    });

    testWidgets('shared card renders title, subtitle, rating and featured badge',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: Scaffold(
          body: DiscoveryResultCard(result: makeResult()),
        ),
      ));
      expect(find.text('Demo business'), findsOneWidget);
      expect(find.text('Ludhiana'), findsOneWidget);
      expect(find.text('4.5'), findsOneWidget);
      expect(find.byIcon(Icons.workspace_premium_rounded), findsOneWidget);
    });

    testWidgets('shared card tap invokes the supplied detail navigation',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: Scaffold(
          body: DiscoveryResultCard(
            result: makeResult(),
            onTap: () => tapped = true,
          ),
        ),
      ));
      await tester.tap(find.text('Demo business'));
      expect(tapped, isTrue);
    });

    testWidgets('card can drive an existing GoRouter detail route',
        (tester) async {
      late final GoRouter router;
      router = GoRouter(
        initialLocation: '/results',
        routes: [
          GoRoute(
            path: '/results',
            builder: (_, __) => Scaffold(
              body: DiscoveryResultCard(
                result: makeResult(),
                onTap: () => router.go('/business/business-1'),
              ),
            ),
          ),
          GoRoute(
            path: '/business/:id',
            builder: (_, state) =>
                Scaffold(body: Text('Business detail ${state.pathParameters['id']}')),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(
        theme: TwimziTheme.testTheme(),
        routerConfig: router,
      ));
      await tester.tap(find.text('Demo business'));
      await tester.pumpAndSettle();
      expect(find.text('Business detail business-1'), findsOneWidget);
      router.dispose();
    });
  });

  group('Discovery category and states', () {
    testWidgets('Explore uses the shared search and category controls offline',
        (tester) async {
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
          home: const ExploreHubPage(),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('explore-discovery-search')), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Businesses'), findsOneWidget);
      expect(find.text('Products'), findsOneWidget);
      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Discover on Twimzi'), findsOneWidget);
    });
    testWidgets('category chip tap returns the same canonical filter',
        (tester) async {
      DiscoveryCategory? selected;
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: Scaffold(
          body: DiscoveryCategoryChips(
            selectedId: DiscoveryCategories.all.id,
            onSelected: (category) => selected = category,
          ),
        ),
      ));
      await tester.tap(find.text('Products'));
      expect(selected?.id, DiscoveryCategories.products.id);
      expect(selected?.entityType, 'product');
    });

    testWidgets('empty state offers a clear action when filters are active',
        (tester) async {
      var cleared = false;
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: Scaffold(
          body: DiscoveryStateView(
            icon: Icons.search_off_rounded,
            title: 'No matching results',
            message: 'Try another keyword or clear your filters.',
            actionLabel: DiscoveryLabels.clearFilters,
            onAction: () => cleared = true,
          ),
        ),
      ));
      await tester.tap(find.text(DiscoveryLabels.clearFilters));
      expect(cleared, isTrue);
    });

    testWidgets('error state provides retry and clear actions', (tester) async {
      var retried = false;
      var cleared = false;
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: Scaffold(
          body: DiscoveryStateView.error(
            message: 'Could not load discovery data.',
            retryLabel: DiscoveryLabels.retry,
            onRetry: () => retried = true,
            clearLabel: DiscoveryLabels.clearFilters,
            onClear: () => cleared = true,
          ),
        ),
      ));
      await tester.tap(find.text(DiscoveryLabels.retry));
      await tester.tap(find.text(DiscoveryLabels.clearFilters));
      expect(retried, isTrue);
      expect(cleared, isTrue);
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
