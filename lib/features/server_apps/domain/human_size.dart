/// Parses the human sizes Docker prints (`1.2GB`, `512MB`, `0B`).
///
/// Docker uses decimal units, so `1kB` is 1000 bytes. Binary suffixes (`KiB`)
/// are accepted too, in case the server formats differently.
int? parseHumanSize(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  final match = RegExp(r'^([0-9]+(?:[.,][0-9]+)?)\s*([kKmMgGtTpP]?i?[bB])?$')
      .firstMatch(trimmed);
  if (match == null) return null;
  final amount = double.tryParse(match.group(1)!.replaceAll(',', '.'));
  if (amount == null) return null;
  final suffix = (match.group(2) ?? 'B').toLowerCase();
  final binary = suffix.contains('i');
  final base = binary ? 1024 : 1000;
  final exponent = switch (suffix[0]) {
    'k' => 1,
    'm' => 2,
    'g' => 3,
    't' => 4,
    'p' => 5,
    _ => 0,
  };
  var bytes = amount;
  for (var i = 0; i < exponent; i++) {
    bytes *= base;
  }
  return bytes.round();
}
