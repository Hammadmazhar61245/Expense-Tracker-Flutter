import 'dart:io';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Result returned when capturing the user's current GPS location.
class CapturedLocation {
  final double latitude;
  final double longitude;
  final String placeName;

  const CapturedLocation({
    required this.latitude,
    required this.longitude,
    required this.placeName,
  });

  String get formattedCoordinates {
    final latDir = latitude >= 0 ? 'N' : 'S';
    final lngDir = longitude >= 0 ? 'E' : 'W';
    return '${latitude.abs().toStringAsFixed(4)}° $latDir, '
        '${longitude.abs().toStringAsFixed(4)}° $lngDir';
  }
}

/// Free GPS + reverse geocoding service (zero API keys required).
class LocationService {
  LocationService._internal();
  static final LocationService instance = LocationService._internal();

  Future<CapturedLocation> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationServiceException(
        'Location services are turned off. Please enable GPS in device settings.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationServiceException(
          'Location permission was denied. Please allow access to tag expenses.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationServiceException(
        'Location permission is permanently denied. Enable it from app settings.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 12),
      ),
    );

    final placeName = await reverseGeocodeCoordinates(
      position.latitude,
      position.longitude,
    );

    return CapturedLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      placeName: placeName,
    );
  }

  /// Convert raw lat/lng to a friendly area name like "Johar Town, Multan".
  /// Falls back cleanly to formatted coordinates if offline or on desktop.
  Future<String> reverseGeocodeCoordinates(double lat, double lng) async {
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        final placemarks = await Geocoding().placemarkFromCoordinates(lat, lng);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final parts = <String>[
            if ((p.subLocality ?? '').trim().isNotEmpty) p.subLocality!.trim(),
            if ((p.locality ?? '').trim().isNotEmpty) p.locality!.trim(),
            if ((p.subLocality ?? '').trim().isEmpty &&
                (p.administrativeArea ?? '').trim().isNotEmpty)
              p.administrativeArea!.trim(),
          ];
          if (parts.isNotEmpty) {
            return parts.toSet().join(', ');
          }
        }
      } catch (_) {
        // Offline or geocoder unavailable — fall back to coordinates below.
      }
    }

    final latDir = lat >= 0 ? 'N' : 'S';
    final lngDir = lng >= 0 ? 'E' : 'W';
    return '${lat.abs().toStringAsFixed(4)}° $latDir, '
        '${lng.abs().toStringAsFixed(4)}° $lngDir';
  }
}

class LocationServiceException implements Exception {
  final String message;
  const LocationServiceException(this.message);

  @override
  String toString() => message;
}
