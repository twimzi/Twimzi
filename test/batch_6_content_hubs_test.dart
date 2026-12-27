import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twimzi/core/theme/app_theme.dart';
import 'package:twimzi/features/hubs/presentation/pages/hub_pages.dart';

void main() {
  group('Batch 6 content hub states', () {
    testWidgets('Blog & News uses explicit editorial empty state without samples',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: const BlogNewsHubPage(),
      ));
      expect(find.text('Editorial updates are coming'), findsOneWidget);
      expect(find.textContaining('No sample or fabricated stories'), findsNothing);
      expect(find.textContaining('No sample stories are displayed.'), findsOneWidget);
      expect(find.text('Community updates'), findsOneWidget);
    });

    testWidgets('About hub uses approved product description and support route',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: const AboutHubPage(),
      ));
      expect(find.text('Digital tools for local business'), findsOneWidget);
      expect(find.text('Help & Support'), findsOneWidget);
    });

    testWidgets('B2B hub exposes existing directory/catalog/service/register routes',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: const B2BHubPage(),
      ));
      expect(find.text('Business directory'), findsOneWidget);
      expect(find.text('Products catalogue'), findsOneWidget);
      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Register a business'), findsOneWidget);
    });

    testWidgets('Legal hub clearly shows pending policy approval', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: TwimziTheme.testTheme(),
        home: const LegalHubPage(),
      ));
      expect(find.text('Legal review required'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Terms & Conditions'), findsOneWidget);
      expect(find.text('Refund Policy'), findsOneWidget);
      expect(find.text('Community Guidelines'), findsOneWidget);
      expect(find.text('Grievance Redressal'), findsOneWidget);
    });
  });
}
