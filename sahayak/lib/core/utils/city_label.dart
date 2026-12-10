/// Extracts the city from an address such as
/// "12 MG Road, Indiranagar, Bengaluru, Karnataka, 560038".
/// Falls back to the last meaningful segment when the format is unknown.
String cityFromAddress(String address) {
  final parts = address
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty && !RegExp(r'^[\d\s-]+$').hasMatch(s))
      .toList();
  if (parts.isEmpty) return '';
  if (parts.length == 1) return parts.first;
  return parts[parts.length - 2];
}
