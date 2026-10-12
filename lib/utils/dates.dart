/// Formats [date] as `yyyy-MM-dd`, with zero-padded month and day, so stored
/// leave dates read consistently and sort in date order as plain strings.
String formatDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
