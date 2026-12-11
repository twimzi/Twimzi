import 'package:flutter/material.dart';

import '../config/routes/app_router.dart';
import '../core/services/push_notification_service.dart';
import '../features/home/presentation/pages/twimzi_hub_pages.dart';
import '../core/theme/app_theme.dart';

class TwimziApp extends StatelessWidget {
  const TwimziApp({super.key});

  @override
  Widget build(BuildContext context) {
    PushNotificationService.setNotificationOpenHandler((message) {
      rootNavigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => const HubNotificationsPage(),
        ),
      );
    });
    return MaterialApp.router(
      title: 'Twimzi',
      debugShowCheckedModeBanner: false,

      theme: TwimziTheme.lightTheme,

      themeMode: ThemeMode.system,

      routerConfig: appRouter,
    );
  }
}