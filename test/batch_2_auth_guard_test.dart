import 'package:flutter_test/flutter_test.dart';
import 'package:twimzi/config/routes/app_router.dart';
import 'package:twimzi/features/auth/domain/auth_state.dart';

void main() {
  group('Batch 2 five-tab shell', () {
    test('uses the original five destinations in their intended order', () {
      expect(AppShellTabs.items.map((tab) => tab.label), [
        'Home', 'Explore', 'Create', 'Community', 'Business',
      ]);
    });
  });

  group('Batch 2 auth route guard', () {
    test('signed-out guests are redirected and keep their requested path', () {
      final location = AuthRoutePolicy.redirect(
        status: AuthStatus.unauthenticated,
        location: '/products',
        uri: Uri.parse('/products?category=tools'),
      );
      expect(location, '/login?from=%2Fproducts%3Fcategory%3Dtools');
    });

    test('unverified accounts are restricted to email verification', () {
      expect(
        AuthRoutePolicy.redirect(
          status: AuthStatus.emailVerificationPending,
          location: '/home',
          uri: Uri.parse('/home'),
        ),
        AppRoutes.emailVerification,
      );
    });

    test('verified users returning from login resume original route', () {
      expect(
        AuthRoutePolicy.redirect(
          status: AuthStatus.authenticated,
          location: '/login',
          uri: Uri.parse('/login?from=%2Fproducts'),
        ),
        '/products',
      );
    });

    test('verified users cannot remain on login or onboarding', () {
      expect(
        AuthRoutePolicy.redirect(
          status: AuthStatus.authenticated,
          location: '/onboarding',
          uri: Uri.parse('/onboarding'),
        ),
        AppRoutes.home,
      );
    });

    test('initial and loading auth states do not redirect', () {
      expect(AuthRoutePolicy.redirect(
        status: AuthStatus.initial, location: '/home', uri: Uri.parse('/home'),
      ), isNull);
      expect(AuthRoutePolicy.redirect(
        status: AuthStatus.loading, location: '/home', uri: Uri.parse('/home'),
      ), isNull);
    });

    test('auth state initialisation distinguishes unverified sessions', () {
      expect(
        AuthRoutePolicy.statusForSession(
          hasSession: true,
          emailVerified: false,
        ),
        AuthStatus.emailVerificationPending,
      );
      expect(
        AuthRoutePolicy.statusForSession(
          hasSession: true,
          emailVerified: true,
        ),
        AuthStatus.authenticated,
      );
    });
  });
}
