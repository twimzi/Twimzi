/// English-first strings for the Batch 1–6 surfaces.
/// Unsupported locales intentionally fall back to English until reviewed translations exist.
class AppStrings {
  AppStrings._();
  static const supportedLocaleCodes = <String>['en'];
  static const fallbackLocaleCode = 'en';
  static const values = <String, Map<String, String>>{
    'en': {
      'about_title': 'About Twimzi',
      'about_description': 'Twimzi brings business discovery, products, services, offers and community updates together in one place.',
      'b2b_title': 'B2B',
      'b2b_description': 'Explore business-to-business opportunities on Twimzi.',
      'blog_news_title': 'Blog & News',
      'blog_news_empty_title': 'Editorial updates are coming',
      'blog_news_empty_message': 'News articles and blog posts will appear here when the editorial feed is connected. No sample stories are displayed.',
      'explore_title': 'Explore',
      'explore_description': 'Discover businesses, products, services and offers.',
      'legal_title': 'Legal',
      'legal_review_notice': 'Policy documents and legal links must be reviewed and supplied by Ravinder Singh Channay and legal counsel before release.',
      'privacy_policy': 'Privacy Policy',
      'terms_conditions': 'Terms & Conditions',
      'refund_policy': 'Refund Policy',
      'community_guidelines': 'Community Guidelines',
      'grievance_redressal': 'Grievance Redressal',
      'contact_support': 'Contact Support',
      'policy_unavailable': 'An approved document or URL has not yet been supplied.',
      'notifications_title': 'Notifications',
      'notifications_empty_title': 'You’re all caught up',
      'notifications_empty_message': 'New updates from businesses and your account will appear here.',
      'retry': 'Retry',
      'go_home': 'Go to Home',
      'app_version': 'App version',
      'settings_title': 'Settings',
      'messages': 'Messages',
      'saved_items': 'Saved items',
      'help_support': 'Help & Support',
      'legal_review': 'Legal review required',
    },
  };

  static String text(String key, {String localeCode = fallbackLocaleCode}) {
    final language = values[localeCode] ?? values[fallbackLocaleCode]!;
    return language[key] ?? values[fallbackLocaleCode]![key] ?? key;
  }

  static List<String> missingKeysFor(String localeCode) {
    final english = values[fallbackLocaleCode]!;
    final locale = values[localeCode] ?? const <String, String>{};
    return english.keys.where((key) => !locale.containsKey(key)).toList(growable: false);
  }
}
