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

  test('formatReadableDate uses a short month name', () {
    expect(formatReadableDate(DateTime(2026, 12, 22)), '22 Dec 2026');
  });

  group('formatDateRange', () {
    test('shows a single day once', () {
      expect(formatDateRange('2026-11-18', '2026-11-18'), '18 Nov 2026');
    });

    test('shares the month and year inside one month', () {
      expect(formatDateRange('2026-12-22', '2026-12-26'), '22 – 26 Dec 2026');
    });

    test('names both months across a month boundary', () {
      expect(
          formatDateRange('2026-11-30', '2026-12-02'), '30 Nov – 2 Dec 2026');
    });

    test('names both years across a year boundary', () {
      expect(formatDateRange('2026-12-29', '2027-01-02'),
          '29 Dec 2026 – 2 Jan 2027');
    });

    test('falls back to the stored text when it cannot parse', () {
      expect(formatDateRange('soon', ''), 'soon');
    });
  });

  group('leaveDayCount', () {
    test('counts both the first and last day', () {
      expect(leaveDayCount(DateTime(2026, 12, 22), DateTime(2026, 12, 26)), 5);
      expect(leaveDayCount(DateTime(2026, 12, 22), DateTime(2026, 12, 22)), 1);
    });

    test('is 0 when a date is missing or the range is backwards', () {
      expect(leaveDayCount(null, DateTime(2026, 12, 22)), 0);
      expect(leaveDayCount(DateTime(2026, 12, 26), DateTime(2026, 12, 22)), 0);
    });
  });
}
