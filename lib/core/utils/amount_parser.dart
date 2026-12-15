/// Parses non-negative major units without floating point rounding.
int? parseMinor(String value) {
  final match = RegExp(r'^(\d{1,12})(?:\.(\d{1,2}))?$').firstMatch(value.trim());
  if (match == null) return null;
  return int.parse(match[1]!) * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
}
