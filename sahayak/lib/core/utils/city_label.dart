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

String areaCityLabel(String? locationLabel, String? fullAddress) {
  final labelParts = _addressParts(locationLabel);
  if (labelParts.length >= 2 &&
      !(locationLabel ?? '').toLowerCase().startsWith('current location')) {
    return _areaCityFromParts(labelParts);
  }
  final addressParts = _addressParts(fullAddress);
  if (addressParts.isNotEmpty) return _areaCityFromParts(addressParts);
  if (labelParts.isNotEmpty) return _areaCityFromParts(labelParts);
  return 'Set location';
}

List<String> _addressParts(String? address) => (address ?? '')
    .split(',')
    .map((part) => part.trim())
    .where((part) => part.isNotEmpty && !RegExp(r'^[\d\s-]+$').hasMatch(part))
    .toList();

String _areaCityFromParts(List<String> parts) {
  if (parts.length >= 4) {
    return '${parts[parts.length - 3]}, ${parts[parts.length - 2]}';
  }
  if (parts.length >= 2) return '${parts[0]}, ${parts[1]}';
  return parts.single;
}
