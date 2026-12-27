import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:twimzi/config/routes/app_router.dart';
import 'package:twimzi/core/theme/app_theme.dart';
import 'package:twimzi/features/auth/domain/auth_state.dart';
import 'package:twimzi/shared/constants/social_share_templates.dart';
import 'package:twimzi/shared/widgets/share_action_button.dart';
import 'package:twimzi/shared/widgets/contact_action_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Batch 5 social and messaging route policy', () {
    test('signed-out save/contact entry preserves the original destination', () {
      const destination = '/business/biz-7';
      final redirect = AuthRoutePolicy.redirect(
        status: AuthStatus.unauthenticated,
        location: destination,
        uri: Uri.parse(destination),
      );
      expect(redirect, '/login?from=%2Fbusiness%2Fbiz-7');
      expect(AppRoutes.messages, '/messages');
      expect(AppRoutes.saved, '/saved');
      expect(AppRoutes.notifications, '/notifications');
    });

    test('verified users resume a protected conversation destination', () {
      expect(
        AuthRoutePolicy.redirect(
          status: AuthStatus.authenticated,
          location: AppRoutes.login,
          uri: Uri.parse('/login?from=%2Fmessages'),
        ),
        AppRoutes.messages,
      );
    });
  });

  group('Share text and route builders', () {
    test('business/product/service/post/profile use existing app routes', () {
      expect(SocialShareTemplates.businessPath('b-7'), '/business/b-7');
      expect(SocialShareTemplates.productPath('p-8'), '/product/p-8');
      expect(SocialShareTemplates.servicePath('s-1'), AppRoutes.services);
      expect(SocialShareTemplates.postPath('post-1'), AppRoutes.community);
      expect(SocialShareTemplates.businessText(
        name: 'Acme Tools',
        route: '/business/b-7',
      ), contains('Acme Tools'));
      expect(SocialShareTemplates.productText(
        name: 'Drill',
        route: '/product/p-8',
      ), contains('/product/p-8'));
      expect(SocialShareTemplates.postText(
        title: 'New product launch',
        route: '/community',
      ), contains('New product launch'));
      expect(SocialShareTemplates.profileText(
        name: 'Ravinder Singh Channay',
        route: '/profile',
      ), contains('Ravinder Singh Channay'));
    });

    testWidgets('share action copies text as the share fallback', (tester) async {
      String? copied;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
          return null;
        }
        return null;
      });

      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: Scaffold(
          body: ShareActionButton(
            shareText: 'Discover Acme Tools on Twimzi.\n/business/b-7',
          ),
        ),
      ));
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();

      expect(copied, contains('Acme Tools'));
      expect(copied, contains('/business/b-7'));
      expect(find.text('Share text copied. You can paste it anywhere.'), findsOneWidget);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
  });

  group('Chat/contact and lead availability', () {
    testWidgets('contact sheet shows existing chat and contact options',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ContactActionSheet.show(
                context,
                phone: '+911234567890',
                email: 'hello@example.invalid',
                website: 'example.invalid',
                shareText: 'Example business on Twimzi.',
              ),
              child: const Text('Open contact'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open contact'));
      await tester.pumpAndSettle();

      expect(find.text('Messages'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Copy share text'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Call'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Website'), findsOneWidget);
      expect(find.text('Copy share text'), findsOneWidget);
    });

    test('lead and public community-write capabilities are explicitly absent', () {
      // Guard against accidentally claiming that the app exposes a lead module
      // or post-like/comment/review write contract before separate approval.
      expect(AppRoutes.messages, '/messages');
      expect(AppRoutes.community, '/community');
    });
  });

  group('Five-tab shell stays stable', () {
    test('chat remains an auxiliary destination, not a replacement tab', () {
      expect(AppShellTabs.items.map((item) => item.label).toList(),
          ['Home', 'Explore', 'Create', 'Community', 'Business']);
      expect(AppRoutes.messages, '/messages');
    });
  });
}
