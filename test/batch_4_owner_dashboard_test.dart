import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:twimzi/config/routes/app_router.dart';
import 'package:twimzi/core/theme/app_theme.dart';
import 'package:twimzi/features/auth/domain/auth_state.dart';
import 'package:twimzi/features/business/data/models/business_model.dart';
import 'package:twimzi/features/business/presentation/pages/owner_dashboard_page.dart';
import 'package:twimzi/features/business/presentation/pages/owner_products_page.dart';
import 'package:twimzi/features/business/presentation/providers/business_provider.dart';
import 'package:twimzi/features/business/presentation/providers/owner_products_provider.dart';
import 'package:twimzi/features/service/presentation/providers/owner_service_provider.dart';

void main() {
  group('Batch 4 owner route policy', () {
    test('signed-out users are redirected to login with owner route preserved', () {
      expect(
        AuthRoutePolicy.redirect(
          status: AuthStatus.unauthenticated,
          location: AppRoutes.ownerDashboard,
          uri: Uri.parse(AppRoutes.ownerDashboard),
        ),
        '/login?from=%2Fowner',
      );
    });

    test('unverified users are redirected to email verification', () {
      expect(
        AuthRoutePolicy.redirect(
          status: AuthStatus.emailVerificationPending,
          location: AppRoutes.ownerDashboard,
          uri: Uri.parse(AppRoutes.ownerDashboard),
        ),
        AppRoutes.emailVerification,
      );
    });
  });

  group('Owner dashboard', () {
    testWidgets('signed-in non-owner sees clear create-business state',
        (tester) async {
      await tester.pumpWidget(_dashboardApp(
        businesses: const [],
        productCount: 0,
        services: const [],
      ));
      await tester.pumpAndSettle();

      expect(find.text('Start managing a business'), findsOneWidget);
      expect(find.text('Create business profile'), findsOneWidget);
      expect(find.text('No business profile yet'), findsNothing);
    });

    testWidgets('renders owned business, product and service summaries',
        (tester) async {
      await tester.pumpWidget(_dashboardApp(
        businesses: [_business()],
        productCount: 4,
        services: [_service()],
      ));
      await tester.pumpAndSettle();

      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Acme Tools'), findsOneWidget);
      expect(find.text('Products'), findsWidgets);
      expect(find.text('Services'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('4'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('4'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Lead and enquiry summaries'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Lead and enquiry summaries'), findsOneWidget);
    });

    testWidgets('dashboard business card navigates to existing business dashboard',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/owner',
        routes: [
          GoRoute(
            path: '/owner',
            builder: (_, __) => const OwnerDashboardPage(),
          ),
          GoRoute(
            path: '/business/:id/dashboard',
            builder: (_, state) => Scaffold(
              body: Text('Business dashboard ${state.pathParameters['id']}'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(ProviderScope(
        overrides: [
          myBusinessesProvider.overrideWith((ref) async => [_business()]),
          ownerProductsSummaryProvider.overrideWith((ref) async => 4),
          ownerServicesProvider.overrideWith((ref) async => [_service()]),
        ],
        child: MaterialApp.router(
          theme: TwimziTheme.testTheme(),
          routerConfig: router,
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Acme Tools'));
      await tester.pumpAndSettle();

      expect(find.text('Business dashboard business-1'), findsOneWidget);
      router.dispose();
    });

    testWidgets('business loading failure exposes retry affordance',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(ProviderScope(
        overrides: [
          myBusinessesProvider.overrideWith((ref) async {
            calls++;
            if (calls == 1) throw StateError('offline');
            return [_business()];
          }),
          ownerProductsSummaryProvider.overrideWith((ref) async => 0),
          ownerServicesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: TwimziTheme.testTheme(),
          home: const OwnerDashboardPage(),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Businesses could not be loaded'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Acme Tools'), findsOneWidget);
      expect(calls, 2);
    });
  });

  group('Owner product management entry', () {
    testWidgets('lists owned businesses and navigates to existing product manager',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/owner/products',
        routes: [
          GoRoute(
            path: '/owner/products',
            builder: (_, __) => const OwnerProductsPage(),
          ),
          GoRoute(
            path: '/business/:id/products',
            builder: (_, state) => Scaffold(
              body: Text('Manage products ${state.pathParameters['id']}'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(ProviderScope(
        overrides: [
          myBusinessesProvider.overrideWith((ref) async => [_business()]),
        ],
        child: MaterialApp.router(
          theme: TwimziTheme.testTheme(),
          routerConfig: router,
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Acme Tools'), findsOneWidget);
      await tester.tap(find.text('Acme Tools'));
      await tester.pumpAndSettle();
      expect(find.text('Manage products business-1'), findsOneWidget);
      router.dispose();
    });

    testWidgets('empty product-management selection offers create business',
        (tester) async {
      await tester.pumpWidget(ProviderScope(
        overrides: [
          myBusinessesProvider.overrideWith((ref) async => const []),
        ],
        child: MaterialApp(
          theme: TwimziTheme.testTheme(),
          home: const OwnerProductsPage(),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('No business profiles yet'), findsOneWidget);
      expect(find.text('Create business'), findsOneWidget);
    });

    testWidgets('product-management selection shows retry on owner-list error',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(ProviderScope(
        overrides: [
          myBusinessesProvider.overrideWith((ref) async {
            calls++;
            if (calls == 1) throw StateError('offline');
            return [_business()];
          }),
        ],
        child: MaterialApp(
          theme: TwimziTheme.testTheme(),
          home: const OwnerProductsPage(),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Businesses could not be loaded'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Acme Tools'), findsOneWidget);
    });
  });
}

Widget _dashboardApp({
  required List<BusinessModel> businesses,
  required int productCount,
  required List<Map<String, dynamic>> services,
}) {
  return ProviderScope(
    overrides: [
      myBusinessesProvider.overrideWith((ref) async => businesses),
      ownerProductsSummaryProvider.overrideWith((ref) async => productCount),
      ownerServicesProvider.overrideWith((ref) async => services),
    ],
    child: MaterialApp(
      theme: TwimziTheme.testTheme(),
      home: const OwnerDashboardPage(),
    ),
  );
}

BusinessModel _business() => BusinessModel(
      id: 'business-1',
      ownerProfileId: 'owner-1',
      businessCode: 'ACM-001',
      businessName: 'Acme Tools',
      businessType: 'Manufacturer',
      verificationStatus: 'verified',
      businessStatus: 'active',
      averageRating: 4.5,
      totalReviews: 7,
      totalFollowers: 18,
      totalViews: 100,
      isActive: true,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    );

Map<String, dynamic> _service() => <String, dynamic>{
      'id': 'service-1',
      'business_id': 'business-1',
      'service_name': 'Installation',
      'short_description': 'Equipment installation',
      'description': 'Equipment installation service',
      'starting_price': 250,
      'duration_minutes': 60,
      'is_active': true,
      'is_featured': false,
      'created_at': '2026-01-01T00:00:00Z',
    };
