import 'package:flutter/material.dart' show DateUtils;

/// Formats [date] as `yyyy-MM-dd`, with zero-padded month and day, so stored
/// leave dates read consistently and sort in date order as plain strings.
String formatDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats [date] for people to read, like `22 Dec 2026`.
String formatReadableDate(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

/// Turns two stored `yyyy-MM-dd` dates into a short readable range:
/// `18 Nov 2026`, `22 – 26 Dec 2026`, `30 Nov – 2 Dec 2026` or
/// `29 Dec 2026 – 2 Jan 2027`. Falls back to the raw text if a date
/// cannot be parsed.
String formatDateRange(String start, String end) {
  final s = DateTime.tryParse(start);
  final e = DateTime.tryParse(end);
  if (s == null && e == null) {
    return [start, end].where((d) => d.isNotEmpty).join(' – ');
  }
  if (s == null || e == null) return formatReadableDate((s ?? e)!);
  if (DateUtils.isSameDay(s, e)) return formatReadableDate(s);
  if (s.year != e.year) {
    return '${formatReadableDate(s)} – ${formatReadableDate(e)}';
  }
  if (s.month != e.month) {
    return '${s.day} ${_monthNames[s.month - 1]} – ${formatReadableDate(e)}';
  }
  return '${s.day} – ${formatReadableDate(e)}';
}

/// Number of calendar days a leave covers, counting both ends.
/// Returns 0 when either date is missing or the range is backwards.
int leaveDayCount(DateTime? start, DateTime? end) {
  if (start == null || end == null) return 0;
  final days =
      DateUtils.dateOnly(end).difference(DateUtils.dateOnly(start)).inDays;
  return days < 0 ? 0 : days + 1;
}
