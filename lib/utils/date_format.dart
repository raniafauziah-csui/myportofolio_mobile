/// Formats a date as the `yyyy-MM-dd` string used by the REST API.
String formatDateOnly(DateTime? date) {
  if (date == null) return '-';
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
