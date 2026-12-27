import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/routes/app_router.dart';

/// Share payloads use known app routes only; no public host is assumed.
class SocialShareTemplates {
  SocialShareTemplates._();
  static String businessPath(String id) => AppRoutes.businessDetailFor(id);
  static String productPath(String id) => '/product/$id';
  static String servicePath(String id) => AppRoutes.services;
  static String postPath(String id) => AppRoutes.community;
  static String businessText({required String name, required String route}) => 'Discover $name on Twimzi.\n$route';
  static String productText({required String name, required String route}) => 'Check out $name on Twimzi.\n$route';
  static String serviceText({required String name, required String route}) => 'Explore $name on Twimzi.\n$route';
  static String postText({required String title, required String route}) => 'See this update on Twimzi: $title\n$route';
  static String profileText({required String name, required String route}) => 'Connect with $name on Twimzi.\n$route';
}

Future<void> copyShareText(BuildContext context, {required String text}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Share text copied. You can paste it anywhere.')));
}