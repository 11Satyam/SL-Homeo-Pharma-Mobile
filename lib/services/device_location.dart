import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class DeviceLocation {
  const DeviceLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
  });

  final double latitude;
  final double longitude;
  final double accuracyM;
}

enum LocationPrompt { none, appSettings, locationSettings }

class LocationFailure implements Exception {
  const LocationFailure(this.message, {this.prompt = LocationPrompt.none});

  final String message;
  final LocationPrompt prompt;
}

Future<DeviceLocation>? _inFlight;

/// Starts a GPS read when permission is already granted, so punch-in does not
/// wait for the first satellite fix on a slow village network.
void warmLocation() {
  unawaited(_warm());
}

Future<void> _warm() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return;
    final permission = await Geolocator.checkPermission();
    final granted =
        permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    if (!granted) return;
    await readCurrentLocation();
  } catch (_) {
    // The punch action reports a real failure if GPS is still unavailable.
  }
}

Future<DeviceLocation> readCurrentLocation() {
  final current = _inFlight;
  if (current != null) return current;
  final flight = _readCurrentLocation();
  _inFlight = flight;
  return flight.whenComplete(() {
    if (identical(_inFlight, flight)) _inFlight = null;
  });
}

Future<DeviceLocation> _readCurrentLocation() async {
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    throw const LocationFailure(
      'Turn on location to punch in or out.',
      prompt: LocationPrompt.locationSettings,
    );
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw const LocationFailure(
      'Location permission is needed to punch in or out.',
    );
  }
  if (permission == LocationPermission.deniedForever) {
    throw const LocationFailure(
      'Location permission is blocked. Allow it from app settings.',
      prompt: LocationPrompt.appSettings,
    );
  }

  final cached = await _lastKnown();
  if (cached != null &&
      _usable(cached, maxAge: const Duration(minutes: 3), maxAccuracy: 100)) {
    return _fromPosition(cached);
  }

  try {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: _gpsSettings(const Duration(seconds: 40)),
    );
    return _fromPosition(position);
  } on LocationServiceDisabledException {
    throw const LocationFailure(
      'Turn on location to punch in or out.',
      prompt: LocationPrompt.locationSettings,
    );
  } on PermissionDeniedException {
    throw const LocationFailure(
      'Location permission is needed to punch in or out.',
    );
  } catch (_) {
    final fallback = cached ?? await _lastKnown();
    if (fallback != null &&
        _usable(
          fallback,
          maxAge: const Duration(minutes: 10),
          maxAccuracy: 200,
        )) {
      return _fromPosition(fallback);
    }
    throw const LocationFailure(
      'Could not read GPS. Stand in an open area and try again.',
    );
  }
}

/// GPS satellites do not need mobile data. Android's location manager avoids
/// the network-backed fused provider, which stalls when the signal is weak.
LocationSettings _gpsSettings(Duration timeLimit) {
  if (!kIsWeb && Platform.isAndroid) {
    return AndroidSettings(
      accuracy: LocationAccuracy.high,
      forceLocationManager: true,
      timeLimit: timeLimit,
    );
  }
  return LocationSettings(
    accuracy: LocationAccuracy.high,
    timeLimit: timeLimit,
  );
}

Future<Position?> _lastKnown() async {
  try {
    return await Geolocator.getLastKnownPosition(
      forceAndroidLocationManager: true,
    );
  } catch (_) {
    return null;
  }
}

bool _usable(
  Position position, {
  required Duration maxAge,
  required double maxAccuracy,
}) {
  final age = DateTime.now().difference(position.timestamp);
  if (age.isNegative || age > maxAge) return false;
  final accuracy = position.accuracy;
  if (!accuracy.isFinite || accuracy <= 0) {
    return age <= const Duration(minutes: 2);
  }
  return accuracy <= maxAccuracy;
}

DeviceLocation _fromPosition(Position position) {
  return DeviceLocation(
    latitude: position.latitude,
    longitude: position.longitude,
    accuracyM: position.accuracy,
  );
}
