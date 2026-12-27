import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/domain/auth_state.dart';
import '../../core/providers/app_provider_container.dart';

import '../../features/hubs/presentation/pages/hub_pages.dart';
import '../../features/auth/presentation/pages/email_verification_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/business/presentation/pages/business_detail_page.dart';
import '../../features/business/presentation/pages/business_dashboard_route_page.dart';
import '../../features/business/presentation/pages/owner_dashboard_page.dart';
import '../../features/business/presentation/pages/owner_products_page.dart';
import '../../features/business/presentation/pages/business_profile_page.dart';
import '../../features/business/presentation/pages/business_registration_page.dart';
import '../../features/community/presentation/pages/create_post_page.dart';
import '../../features/community/presentation/pages/my_posts_page.dart';
import '../../features/community/presentation/pages/create_story_page.dart';
import '../../features/favorites/presentation/pages/favorites_page.dart';
import '../../features/chat/presentation/pages/chat_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/search/presentation/pages/search_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/offers/presentation/pages/offers_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/product/presentation/pages/product_list_page.dart';
import '../../features/product/presentation/pages/product_details_page.dart';

import '../../features/product/presentation/pages/products_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/change_password_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/support/presentation/pages/help_support_page.dart';
import '../../features/service/presentation/pages/create_service_page.dart';
import '../../features/service/presentation/pages/service_list_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String explore = '/explore';
  static const String b2b = '/b2b';
  static const String blogNews = '/blog-news';
  static const String about = '/about';
  static const String legal = '/legal';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String emailVerification = '/email-verification';
  static const String home = '/home';
  static const String businessRegistration = '/business/register';
  static const String search = '/search';
  static const String businesses = '/businesses';
  static const String ownerDashboard = '/owner';
  static const String ownerProducts = '/owner/products';
  static const String community = '/community';
  static const String createPost = '/community/create-post';
  static const String createStory = '/community/create-story';
  static const String myPosts = '/my-posts';
  static const String notifications = '/notifications';
  static const String messages = '/messages';
  static const String shareProfile = '/profile';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String saved = '/saved';
  static const String products = '/products';
  static const String services = '/my-services';
  static const String offers = '/offers';
  static const String settings = '/settings';
  static const String helpSupport = '/help-support';
  static const String changePassword = '/change-password';

  static String businessDashboardFor(String id) => '/business/$id/dashboard';
  static String businessProductsFor(String id) => '/business/$id/products';
  static String businessEditFor(String id) => '/business/$id/edit';
  static String businessDetailFor(String id) => '/business/$id';
  static String productDetailFor(String id) => '/product/$id';
  static String messageReturnPath(String path) => '${AppRoutes.login}?from=${Uri.encodeComponent(path)}';
}


class AppTabDestination {
  const AppTabDestination(this.label, this.route);

  final String label;
  final String? route;
}

abstract final class AppShellTabs {
  static const items = <AppTabDestination>[
    AppTabDestination('Home', AppRoutes.home),
    AppTabDestination('Explore', AppRoutes.explore),
    AppTabDestination('Create', null),
    AppTabDestination('Community', AppRoutes.community),
    AppTabDestination('Business', AppRoutes.businesses),
  ];
}

/// Pure route access policy shared by the router and its unit tests.
class AuthRoutePolicy {
  AuthRoutePolicy._();

  static AuthStatus statusForSession({
    required bool hasSession,
    required bool emailVerified,
  }) {
    if (!hasSession) return AuthStatus.unauthenticated;
    return emailVerified
        ? AuthStatus.authenticated
        : AuthStatus.emailVerificationPending;
  }

  static String? redirect({
    required AuthStatus status,
    required String location,
    required Uri uri,
  }) {
    const publicRoutes = <String>{
      AppRoutes.splash,
      AppRoutes.onboarding,
      AppRoutes.login,
      AppRoutes.register,
      AppRoutes.forgotPassword,
      AppRoutes.emailVerification,
    };
    final isPublic = publicRoutes.contains(location);
    final isVerified = status == AuthStatus.authenticated;
    final verificationPending = status == AuthStatus.emailVerificationPending;

    if (status == AuthStatus.initial || status == AuthStatus.loading) {
      return null;
    }
    if (verificationPending && location != AppRoutes.emailVerification) {
      return AppRoutes.emailVerification;
    }
    if (!isVerified && !isPublic) {
      return '${AppRoutes.login}?from=${Uri.encodeComponent(uri.toString())}';
    }
    if (isVerified &&
        (location == AppRoutes.login ||
            location == AppRoutes.register ||
            location == AppRoutes.onboarding ||
            location == AppRoutes.emailVerification)) {
      final from = uri.queryParameters['from'];
      return from != null && from.startsWith('/') ? from : AppRoutes.home;
    }
    return null;
  }
}

/// Notifies GoRouter when the Riverpod auth state changes.
class AuthRouterRefreshNotifier extends ChangeNotifier {
  AuthRouterRefreshNotifier() {
    _subscription = appProviderContainer.listen<AuthState>(
      authProvider,
      (previous, next) => notifyListeners(),
    );
  }

  late final ProviderSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

String? authRouteRedirect(BuildContext context, GoRouterState state) {
  final authState = appProviderContainer.read(authProvider);
  return AuthRoutePolicy.redirect(
    status: authState.status,
    location: state.matchedLocation,
    uri: state.uri,
  );
}

class HubNoticePage extends StatelessWidget {
  const HubNoticePage({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(message, textAlign: TextAlign.center),
          ),
        ),
      );
}

final GoRouter appRouter = GoRouter(
  debugLogDiagnostics: false,
  refreshListenable: AuthRouterRefreshNotifier(),
  redirect: authRouteRedirect,
  errorBuilder: (context, state) => HubErrorPage(
    error: state.error ?? Exception('Unknown route: ${state.uri.path}'),
  ),
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(path: AppRoutes.explore, name: 'explore',
      builder: (context, state) => const HomePage(initialTabIndex: 1)),
    GoRoute(path: AppRoutes.b2b, name: 'b2b',
      builder: (context, state) => const B2BHubPage()),
    GoRoute(path: AppRoutes.blogNews, name: 'blogNews',
      builder: (context, state) => const BlogNewsHubPage()),
    GoRoute(path: AppRoutes.about, name: 'about',
      builder: (context, state) => const AboutHubPage()),
    GoRoute(path: AppRoutes.legal, name: 'legal',
      builder: (context, state) => const LegalHubPage()),
    GoRoute(
      path: AppRoutes.splash,
      name: 'splash',
      builder: (context, state) => const SplashPage(),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      name: 'onboarding',
      builder: (context, state) => const OnboardingPage(),
    ),
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: AppRoutes.register,
      name: 'register',
      builder: (context, state) => const RegisterPage(),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      name: 'forgotPassword',
      builder: (context, state) => const ForgotPasswordPage(),
    ),
    GoRoute(
      path: AppRoutes.emailVerification,
      name: 'emailVerification',
      builder: (context, state) => const EmailVerificationPage(),
    ),
    GoRoute(
      path: AppRoutes.search,
      name: 'search',
      builder: (context, state) {
        final extra = state.extra;
        final query = extra is Map ? extra['query']?.toString() : null;
        final entityType = extra is Map ? extra['entityType']?.toString() : null;
        return SearchPage(
          initialQuery: query ?? state.uri.queryParameters['q'] ?? '',
          initialCategory: entityType ?? state.uri.queryParameters['type'],
        );
      },
    ),
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => const HomePage(initialTabIndex: 0),
    ),
    GoRoute(
      path: AppRoutes.businessRegistration,
      name: 'businessRegistration',
      builder: (context, state) => const BusinessRegistrationPage(),
    ),
    GoRoute(
      path: AppRoutes.ownerDashboard,
      name: 'ownerDashboard',
      builder: (context, state) => const OwnerDashboardPage(),
    ),
    GoRoute(
      path: AppRoutes.ownerProducts,
      name: 'ownerProducts',
      builder: (context, state) => const OwnerProductsPage(),
    ),
    GoRoute(
      path: AppRoutes.businesses,
      name: 'businesses',
      builder: (context, state) => const HomePage(initialTabIndex: 4),
    ),
    GoRoute(
      path: AppRoutes.community,
      name: 'community',
      builder: (context, state) => const HomePage(initialTabIndex: 3),
    ),
    GoRoute(
      path: AppRoutes.createPost,
      name: 'createPost',
      builder: (context, state) => const CreatePostPage(),
    ),
    GoRoute(
      path: AppRoutes.myPosts,
      name: 'myPosts',
      builder: (context, state) => const MyPostsPage(),
    ),
    GoRoute(
      path: AppRoutes.createStory,
      name: 'createStory',
      builder: (context, state) => const CreateStoryPage(),
    ),
    GoRoute(
      path: AppRoutes.messages,
      name: 'messages',
      builder: (context, state) => const ChatPage(),
    ),
    GoRoute(
      path: AppRoutes.notifications,
      name: 'notifications',
      builder: (context, state) => const NotificationsPage(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      name: 'profile',
      builder: (context, state) => const ProfilePage(),
    ),
    GoRoute(
      path: AppRoutes.editProfile,
      name: 'editProfile',
      builder: (context, state) => const EditProfilePage(),
    ),
    GoRoute(
      path: AppRoutes.saved,
      name: 'saved',
      builder: (context, state) => const FavoritesPage(),
    ),
    GoRoute(
      path: '/product/:id',
      name: 'productDetails',
      builder: (context, state) => ProductDetailsPage(
        productId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/service-discovery-unavailable',
      name: 'serviceDiscoveryUnavailable',
      builder: (context, state) => const HubNoticePage(
        title: 'Service details unavailable',
        message: 'Public service detail pages are not implemented in this app yet. This discovery result cannot open the owner-only service manager.',
      ),
    ),
    GoRoute(
      path: AppRoutes.products,
      name: 'products',
      builder: (context, state) => const ProductsPage(),
    ),
    GoRoute(
      path: AppRoutes.services,
      name: 'myServices',
      builder: (context, state) => const ServiceListPage(),
    ),
    GoRoute(
      path: AppRoutes.settings,
      name: 'settings',
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: AppRoutes.helpSupport,
      name: 'helpSupport',
      builder: (context, state) => const HelpSupportPage(),
    ),
    GoRoute(
      path: AppRoutes.changePassword,
      name: 'changePassword',
      builder: (context, state) => const ChangePasswordPage(),
    ),
    GoRoute(
      path: AppRoutes.offers,
      name: 'offers',
      builder: (context, state) => const OffersPage(),
    ),
    GoRoute(
      path: '/business/:id',
      name: 'businessDetail',
      builder: (context, state) => BusinessDetailPage(
        businessId: state.pathParameters['id']!,
      ),
      routes: [
        GoRoute(
          path: 'edit',
          name: 'editBusiness',
          builder: (context, state) => BusinessProfilePage(businessId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: 'dashboard',
          name: 'businessDashboard',
          builder: (context, state) => BusinessDashboardRoutePage(
            businessId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: 'products',
          name: 'businessProducts',
          builder: (context, state) => ProductListPage(
            businessId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: 'services/create',
          name: 'createService',
          builder: (context, state) => CreateServicePage(
            businessId: state.pathParameters['id']!,
          ),
        ),
      ],
    ),
  ],
);
