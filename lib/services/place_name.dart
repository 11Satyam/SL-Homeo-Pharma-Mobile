import 'package:geocoding/geocoding.dart';

final Map<String, String> _placeCache = {};

/// Turns a punch coordinate into a readable place name.
/// Returns null when the device cannot resolve an address.
Future<String?> lookupPlaceName(double? latitude, double? longitude) async {
  if (latitude == null || longitude == null) return null;
  if (!latitude.isFinite || !longitude.isFinite) return null;

  final key =
      '${latitude.toStringAsFixed(4)},${longitude.toStringAsFixed(4)}';
  final cached = _placeCache[key];
  if (cached != null) return cached;

  try {
    final marks = await placemarkFromCoordinates(latitude, longitude);
    if (marks.isEmpty) return null;
    final label = _formatPlacemark(marks.first);
    if (label.isEmpty) return null;
    _placeCache[key] = label;
    return label;
  } catch (_) {
    return null;
  }
}

String _formatPlacemark(Placemark place) {
  final parts = <String>[];

  void add(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return;
    final lower = text.toLowerCase();
    if (parts.any((part) => part.toLowerCase() == lower)) return;
    parts.add(text);
  }

  add(place.subLocality);
  add(place.locality);
  add(place.subAdministrativeArea);
  add(place.administrativeArea);
  add(place.postalCode);

  if (parts.isEmpty) {
    add(place.thoroughfare);
    add(place.street);
    add(place.name);
    add(place.country);
  }

  return parts.join(', ');
}
