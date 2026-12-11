import 'package:flutter_test/flutter_test.dart';
import 'package:twimzi/features/business/domain/utils/business_workflow_utils.dart';

void main() {
  group('normalizeBusinessHandle', () {
    test('normalizes spaces and punctuation to underscores', () {
      expect(normalizeBusinessHandle('Fateh Globalink!'), 'fateh_globalink');
    });

    test('removes leading and trailing separators', () {
      expect(normalizeBusinessHandle('  _Twimzi__  '), 'twimzi');
    });

    test('returns empty for names without supported characters', () {
      expect(normalizeBusinessHandle('ਪੰਜਾਬ'), isEmpty);
    });
  });

  group('business weekday mapping', () {
    test('maps Sunday-first UI days to ISO database weekdays', () {
      expect(List.generate(7, uiWeekdayToDatabase), [7, 1, 2, 3, 4, 5, 6]);
    });

    test('maps ISO database weekdays to Sunday-first UI days', () {
      expect(List.generate(7, (index) => databaseWeekdayToUi(index + 1)),
          [1, 2, 3, 4, 5, 6, 0]);
    });

    test('rejects invalid weekday values', () {
      expect(() => uiWeekdayToDatabase(7), throwsRangeError);
      expect(() => databaseWeekdayToUi(0), throwsRangeError);
    });
  });
}
