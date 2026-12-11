/// Pure workflow helpers shared by business registration and opening-hours UI.
String normalizeBusinessHandle(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
    .replaceAll(RegExp(r'_+'), '_')
    .replaceAll(RegExp(r'^_|_$'), '');

/// The UI displays Sunday first (0), while Supabase stores ISO weekdays (1-7).
int uiWeekdayToDatabase(int uiWeekday) {
  if (uiWeekday < 0 || uiWeekday > 6) {
    throw RangeError.range(uiWeekday, 0, 6, 'uiWeekday');
  }
  return uiWeekday == 0 ? 7 : uiWeekday;
}

/// Converts ISO weekday (Monday=1 ... Sunday=7) to Sunday-first UI index.
int databaseWeekdayToUi(int databaseWeekday) {
  if (databaseWeekday < 1 || databaseWeekday > 7) {
    throw RangeError.range(databaseWeekday, 1, 7, 'databaseWeekday');
  }
  return databaseWeekday % 7;
}
