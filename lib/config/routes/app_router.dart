import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/pages/email_verification_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/business/presentation/pages/business_detail_page.dart';
import '../../features/business/presentation/pages/business_registration_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';

class AppRoutes {
  AppRoutes._();
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String emailVerification = '/email-verification';
  static const String home = '/home';
  static const String businessRegistration = '/business/register';
}

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  debugLogDiagnostics: true,
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(path: AppRoutes.splash, name: 'splash',
      builder: (context, state) => const SplashPage()),
    GoRoute(path: AppRoutes.onboarding, name: 'onboarding',
      builder: (context, state) => const OnboardingPage()),
    GoRoute(path: AppRoutes.login, name: 'login',
      builder: (context, state) => const LoginPage()),
    GoRoute(path: AppRoutes.register, name: 'register',
      builder: (context, state) => const RegisterPage()),
    GoRoute(path: AppRoutes.forgotPassword, name: 'forgotPassword',
      builder: (context, state) => const ForgotPasswordPage()),
    GoRoute(path: AppRoutes.emailVerification, name: 'emailVerification',
      builder: (context, state) => const EmailVerificationPage()),
    GoRoute(path: AppRoutes.home, name: 'home',
      builder: (context, state) => const HomePage()),
    GoRoute(path: AppRoutes.businessRegistration, name: 'businessRegistration',
      builder: (context, state) => const BusinessRegistrationPage()),
    GoRoute(path: '/business/:id', name: 'businessDetail',
      builder: (context, state) => BusinessDetailPage(
        businessId: state.pathParameters['id']!)),
  ],
);