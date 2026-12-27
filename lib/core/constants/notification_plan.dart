/// App-side capability map; not a claim that push delivery is configured.
class NotificationPlan {
  NotificationPlan._();
  static const inAppFeedAvailable = true;
  static const markSingleReadAvailable = true;
  static const markAllReadAvailable = true;
  static const pullToRefreshAvailable = true;
  static const localNotificationsPackageInstalled = false;
  static const notificationPreferencesStorageAvailable = false;
  static const fcmAppConfigurationVerified = false;
  static const serverPushTriggerContractApproved = false;

  static const backendApprovalsRequired = <String>[
    'Confirm Firebase project/app registration and FCM/APNs platform configuration.',
    'Approve notification event types, payload schema, token ownership and token lifecycle.',
    'Approve authenticated token registration/removal storage and row-level security.',
    'Approve server-side triggers or Edge Function delivery for existing notification events.',
    'Define permission-request timing and opt-out handling with a privacy review.',
  ];
}
