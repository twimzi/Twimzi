import 'package:flutter_test/flutter_test.dart';
import 'package:twimzi/config/routes/app_router.dart';
import 'package:twimzi/features/auth/domain/auth_state.dart';
import 'package:twimzi/core/constants/app_strings.dart';
import 'package:twimzi/core/constants/legal_documents.dart';
import 'package:twimzi/core/constants/notification_plan.dart';

void main() {
  group('Batch 6 legal readiness', () {
    test('legal route is registered as a protected app destination', () {
      expect(AppRoutes.legal, '/legal');
      expect(
        AuthRoutePolicy.redirect(
          status: AuthStatus.unauthenticated,
          location: AppRoutes.legal,
          uri: Uri.parse(AppRoutes.legal),
        ),
        '/login?from=%2Flegal',
      );
    });

    test('missing legal documents stay marked for owner and counsel review', () {
      expect(LegalDocuments.documents.map((item) => item.id),
          ['privacy', 'terms', 'refund', 'community', 'grievance']);
      expect(LegalDocuments.allRequiredDocumentsAvailable, isFalse);
      expect(
        LegalDocuments.documents.every(
          (item) => item.status == LegalDocumentStatus.requiresOwnerAndCounselReview &&
              item.url == null,
        ),
        isTrue,
      );
    });
  });

  group('Batch 6 localization catalog', () {
    test('English catalog contains unique non-empty keys and values', () {
      final english = AppStrings.values['en']!;
      expect(english.keys.toSet().length, english.length);
      expect(english.values.every((value) => value.trim().isNotEmpty), isTrue);
      expect(AppStrings.missingKeysFor('en'), isEmpty);
    });

    test('unknown locale and key fall back deterministically', () {
      expect(
        AppStrings.text('legal_title', localeCode: 'pa'),
        AppStrings.text('legal_title'),
      );
      expect(AppStrings.text('untranslated_key'), 'untranslated_key');
      expect(AppStrings.missingKeysFor('hi'), isNotEmpty);
      expect(AppStrings.supportedLocaleCodes, ['en']);
    });
  });

  group('Batch 6 notification plan', () {
    test('existing in-app feed remains the only verified capability', () {
      expect(NotificationPlan.inAppFeedAvailable, isTrue);
      expect(NotificationPlan.markSingleReadAvailable, isTrue);
      expect(NotificationPlan.markAllReadAvailable, isTrue);
      expect(NotificationPlan.pullToRefreshAvailable, isTrue);
    });

    test('local alerts, preference storage and FCM are not claimed as active', () {
      expect(NotificationPlan.localNotificationsPackageInstalled, isFalse);
      expect(NotificationPlan.notificationPreferencesStorageAvailable, isFalse);
      expect(NotificationPlan.fcmAppConfigurationVerified, isFalse);
      expect(NotificationPlan.serverPushTriggerContractApproved, isFalse);
      expect(NotificationPlan.backendApprovalsRequired, isNotEmpty);
    });
  });
}
