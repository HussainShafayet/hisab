part of 'backup_data.dart';

Never _damaged(String message) => throw ValidationException(
  tr('The backup is damaged: {detail}', {'detail': message}),
);

Map<String, Object?> _object(Object? value, String where) {
  if (value is Map<String, Object?>) return value;
  _damaged('$where is not an object.');
}

List<Object?> _list(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is List<Object?>) return value;
  _damaged('"$key" is missing.');
}

int _int(Map<String, Object?> json, String key, String where) {
  final value = json[key];
  if (value is int) return value;
  _damaged('$where has no whole number "$key".');
}

int? _intOrNull(Map<String, Object?> json, String key, String where) {
  final value = json[key];
  if (value == null) return null;
  if (value is int) return value;
  _damaged('$where has a "$key" that is not a whole number.');
}

String _string(Map<String, Object?> json, String key, String where) {
  final value = json[key];
  if (value is String) return value;
  _damaged('$where has no text "$key".');
}

bool _bool(
  Map<String, Object?> json,
  String key,
  String where, {
  bool? orElse,
}) {
  final value = json[key];
  if (value is bool) return value;
  if (value == null && orElse != null) return orElse;
  _damaged('$where has no true/false "$key".');
}

/// The settings object of a backup: names to text. Missing is empty.
Map<String, String> _settings(Object? value) {
  if (value == null) return const {};
  if (value is! Map<String, Object?>) _damaged('"settings" is not an object.');
  if (value.length > maxBackupSettings) {
    _damaged('there are too many settings.');
  }
  final settings = <String, String>{};
  for (final entry in value.entries) {
    final text = entry.value;
    if (text is! String) _damaged('the setting "${entry.key}" is not text.');
    settings[entry.key] = text;
  }
  return settings;
}

/// A list that may be missing, which is read as empty.
List<Object?> _optionalList(Map<String, Object?> json, String key) =>
    json[key] == null ? const [] : _list(json, key);

DateTime? _dateOrNull(Map<String, Object?> json, String key, String where) =>
    json[key] == null ? null : _date(json, key, where);

DateTime _date(Map<String, Object?> json, String key, String where) {
  final value = json[key];
  final parsed = value is String ? DateTime.tryParse(value) : null;
  if (parsed == null) _damaged('$where has no valid date "$key".');
  return parsed.toUtc();
}

T _enum<T extends Enum>(
  List<T> values,
  Map<String, Object?> json,
  String key,
  String where,
) {
  final name = _string(json, key, where);
  for (final value in values) {
    if (value.name == name) return value;
  }
  _damaged('$where has an unknown "$key": "$name".');
}

String _iso(DateTime date) => date.toUtc().toIso8601String();
