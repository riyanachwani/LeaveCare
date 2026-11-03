import 'package:flutter_test/flutter_test.dart';
import 'package:leavecare/utils/dates.dart';

void main() {
  test('formatDate zero-pads the month and day', () {
    expect(formatDate(DateTime(2026, 1, 5)), '2026-01-05');
    expect(formatDate(DateTime(2026, 12, 31)), '2026-12-31');
  });

  test('formatted dates sort in date order as strings', () {
    final dates = [
      DateTime(2026, 10, 1),
      DateTime(2026, 2, 15),
      DateTime(2026, 9, 30),
    ].map(formatDate).toList()
      ..sort();
    expect(dates, ['2026-02-15', '2026-09-30', '2026-10-01']);
  });
}
