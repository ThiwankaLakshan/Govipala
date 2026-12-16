/// Helpers for safely parsing JSON values returned by PostgreSQL (where NUMERIC/DECIMAL
/// and BIGINT fields may arrive as strings like "3500.00" and DATE as ISO timestamps).
double? parseNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

double parseDouble(dynamic value, {double fallback = 0.0}) {
  return parseNullableDouble(value) ?? fallback;
}

int parseInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString()) ?? fallback;
}

String parseDateOnly(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  final raw = value.toString();
  return raw.contains('T') ? raw.split('T')[0] : raw;
}

String? parseNullableDateOnly(dynamic value) {
  if (value == null) return null;
  return parseDateOnly(value);
}
