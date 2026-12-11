import 'dart:async';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PushNotificationService {
  PushNotificationService._();

  static final _client = Supabase.instance.client;
  static final _localNotifications = FlutterLocalNotificationsPlugin();
  static const _channel = AndroidNotificationChannel(
    'twimzi_updates',
    'Twimzi updates',
    description: 'Messages, booking updates and business activity.',
    importance: Importance.high,
  );

  static bool _initialized = false;
  static RemoteMessage? _initialMessage;
  static void Function(RemoteMessage message)? _notificationOpenHandler;
  static String? _lastToken;
  static String? _registeredProfileId;
  static StreamSubscription<String>? _tokenSubscription;
  static StreamSubscription<AuthState>? _authSubscription;

  static Future<void> initialize() async {
    if (_initialized || defaultTargetPlatform != TargetPlatform.android) return;

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _localNotifications.initialize(initializationSettings);
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _notificationOpenHandler?.call(message);
    });
    _initialMessage = await FirebaseMessaging.instance.getInitialMessage();

    _tokenSubscription = FirebaseMessaging.instance.onTokenRefresh.listen(
      (token) => _registerToken(token),
      onError: (Object error) => debugPrint('FCM token refresh failed: $error'),
    );

    _authSubscription = _client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedIn) {
        unawaited(refreshRegistration());
      } else if (state.event == AuthChangeEvent.signedOut) {
        unawaited(_deactivateLastToken());
      }
    });

    _initialized = true;
    unawaited(refreshRegistration());
  }

  static void setNotificationOpenHandler(void Function(RemoteMessage message) handler) {
    _notificationOpenHandler = handler;
    final pending = _initialMessage;
    if (pending != null) {
      _initialMessage = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => handler(pending));
    }
  }

  static Future<void> refreshRegistration({bool requestPermission = false}) async {
    if (!_initialized || defaultTargetPlatform != TargetPlatform.android) return;
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final preferences = await _client
          .from('user_preferences')
          .select('receive_push_notifications')
          .eq('profile_id', userId)
          .isFilter('deleted_at', null)
          .maybeSingle();
      if (preferences?['receive_push_notifications'] == false) {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) {
          await _client.from('device_tokens').update({
            'is_active': false,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }).eq('profile_id', userId).eq('token', token);
        }
        _lastToken = null;
        _registeredProfileId = null;
        return;
      }

      var authorization = (await FirebaseMessaging.instance.getNotificationSettings()).authorizationStatus;
      if (authorization == AuthorizationStatus.notDetermined && requestPermission) {
        final permission = await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        authorization = permission.authorizationStatus;
      }
      if (authorization != AuthorizationStatus.authorized &&
          authorization != AuthorizationStatus.provisional) {
        return;
      }

      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerToken(token);
      }
    } catch (error) {
      debugPrint('Twimzi push registration failed: $error');
    }
  }

  static Future<void> _registerToken(String token) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || token.isEmpty) return;
    try {
      final device = await DeviceInfoPlugin().androidInfo;
      final app = await PackageInfo.fromPlatform();
      final now = DateTime.now().toUtc().toIso8601String();

      await _client.from('device_tokens').upsert({
        'profile_id': userId,
        'token': token,
        'platform': 'android',
        'device_name': device.device,
        'device_model': device.model,
        'platform_version': device.version.release,
        'app_version': app.version,
        'is_active': true,
        'last_seen_at': now,
        'updated_at': now,
      }, onConflict: 'profile_id,token');

      _lastToken = token;
      _registeredProfileId = userId;
    } catch (error) {
      debugPrint('Twimzi device token could not be saved: $error');
    }
  }

  static Future<void> deactivateCurrentToken() => _deactivateLastToken();

  static Future<void> _deactivateLastToken() async {
    final token = _lastToken;
    final profileId = _registeredProfileId;
    if (token == null || profileId == null) return;
    try {
      await _client.from('device_tokens').update({
        'is_active': false,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('profile_id', profileId).eq('token', token);
    } catch (error) {
      debugPrint('Twimzi device token could not be deactivated: $error');
    }
    _lastToken = null;
    _registeredProfileId = null;
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    final title = message.notification?.title ?? message.data['title']?.toString() ?? 'Twimzi';
    final body = message.notification?.body ?? message.data['body']?.toString() ?? '';
    await _localNotifications.show(
      message.messageId.hashCode,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'twimzi_updates',
          'Twimzi updates',
          channelDescription: 'Messages, booking updates and business activity.',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  static Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _authSubscription?.cancel();
    _initialized = false;
  }
}
