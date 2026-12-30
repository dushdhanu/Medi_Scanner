import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// Represents the current GPS lookup outcome on the user's device
enum LocationLookupStatus {
  ok,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  unsupported,
  error,
}

class DeviceLocationResult {
  final LocationLookupStatus status;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final String? message;

  const DeviceLocationResult({
    required this.status,
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.message,
  });

  bool get isOk =>
      status == LocationLookupStatus.ok &&
      latitude != null &&
      longitude != null;
}

/// A real pharmacy discovered near the user's live GPS location
class NearbyPharmacy {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double distanceMeters;
  final String? address;
  final String? phone;
  final String? openingHours;
  final bool is24Hours;

  const NearbyPharmacy({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    this.address,
    this.phone,
    this.openingHours,
    this.is24Hours = false,
  });

  String formattedDistance({bool isSinhala = false}) {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m';
    }
    final km = (distanceMeters / 1000).toStringAsFixed(1);
    return '$km km';
  }
}

/// Native Android GPS, Phone Dialer, Google Maps launcher, and live Nearby Pharmacy fetcher
class DeviceLocationService {
  static const MethodChannel _channel = MethodChannel('mediscan/device_utils');

  static bool get _isAndroidNative =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Dial any emergency hotline or pharmacy phone number reliably across Android 7–15 & Web
  static Future<bool> dialNumber(String rawNumber) async {
    final clean = rawNumber.replaceAll(RegExp(r'[^0-9+#*]'), '');
    if (clean.isEmpty) return false;

    // 1. Native Android ACTION_DIAL intent (immune to canLaunchUrl package-visibility issues)
    if (_isAndroidNative) {
      try {
        final ok = await _channel.invokeMethod<bool>(
          'dialNumber',
          {'number': clean},
        );
        if (ok == true) return true;
      } catch (_) {}
    }

    // 2. Cross-platform url_launcher fallback
    try {
      final uri = Uri(scheme: 'tel', path: clean);
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Open Google Maps (or any installed map app / web fallback) for nearby pharmacies or directions
  static Future<bool> openGoogleMaps({
    double? latitude,
    double? longitude,
    String query = 'pharmacy',
    String? label,
    bool navigate = false,
  }) async {
    // 1. Native Android Maps intent (tries Google Maps app -> generic geo: -> browser)
    if (_isAndroidNative) {
      try {
        final ok = await _channel.invokeMethod<bool>('openMaps', {
          'lat': latitude,
          'lng': longitude,
          'query': query,
          'label': label,
          'navigate': navigate,
        });
        if (ok == true) return true;
      } catch (_) {}
    }

    // 2. Cross-platform url_launcher fallback
    final Uri uri;
    if (latitude != null && longitude != null && navigate) {
      uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
      );
    } else if (latitude != null && longitude != null && label != null) {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
      );
    } else if (latitude != null && longitude != null) {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}&center=$latitude,$longitude',
      );
    } else {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('$query near me')}',
      );
    }

    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      try {
        return await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (_) {
        return false;
      }
    }
  }

  /// Check if GPS/Location is currently enabled on Android
  static Future<bool> isLocationServiceEnabled() async {
    if (!_isAndroidNative) return false;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getLocationStatus',
      );
      return res?['serviceEnabled'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Open Android system Location Settings so user can toggle GPS ON in 1 tap
  static Future<bool> openLocationSettings() async {
    if (!_isAndroidNative) return false;
    try {
      return (await _channel.invokeMethod<bool>('openLocationSettings')) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Open Android App Info Settings if location permission was permanently denied
  static Future<bool> openAppSettings() async {
    if (!_isAndroidNative) return false;
    try {
      return (await _channel.invokeMethod<bool>('openAppSettings')) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Request permission (if needed) and fetch current GPS coordinates
  static Future<DeviceLocationResult> getCurrentLocation() async {
    if (!_isAndroidNative) {
      return const DeviceLocationResult(
        status: LocationLookupStatus.unsupported,
        message: 'Live GPS location is supported on Android devices.',
      );
    }

    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getCurrentLocation',
      );
      if (res == null) {
        return const DeviceLocationResult(
          status: LocationLookupStatus.error,
          message: 'No response from location provider.',
        );
      }

      final statusStr = res['status']?.toString() ?? 'error';
      switch (statusStr) {
        case 'ok':
          final lat = (res['lat'] as num?)?.toDouble();
          final lng = (res['lng'] as num?)?.toDouble();
          final acc = (res['accuracy'] as num?)?.toDouble();
          if (lat != null && lng != null) {
            return DeviceLocationResult(
              status: LocationLookupStatus.ok,
              latitude: lat,
              longitude: lng,
              accuracyMeters: acc,
            );
          }
          return const DeviceLocationResult(
            status: LocationLookupStatus.error,
          );
        case 'service_disabled':
          return const DeviceLocationResult(
            status: LocationLookupStatus.serviceDisabled,
          );
        case 'permission_denied':
          return const DeviceLocationResult(
            status: LocationLookupStatus.permissionDenied,
          );
        case 'permission_denied_forever':
          return const DeviceLocationResult(
            status: LocationLookupStatus.permissionDeniedForever,
          );
        case 'timeout':
          return const DeviceLocationResult(
            status: LocationLookupStatus.timeout,
          );
        default:
          return DeviceLocationResult(
            status: LocationLookupStatus.error,
            message: res['message']?.toString(),
          );
      }
    } catch (e) {
      return DeviceLocationResult(
        status: LocationLookupStatus.error,
        message: e.toString(),
      );
    }
  }

  /// Accurate Haversine distance in meters between two GPS coordinates
  static double calculateDistanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusMeters = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Fetch real registered pharmacies around [latitude], [longitude] using OpenStreetMap Overpass API
  static Future<List<NearbyPharmacy>> fetchNearbyPharmacies({
    required double latitude,
    required double longitude,
    int radiusMeters = 5000,
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    final shouldClose = client == null;

    const endpoints = [
      'https://overpass-api.de/api/interpreter',
      'https://overpass.kumi.systems/api/interpreter',
    ];

    final query = '''
[out:json][timeout:12];
(
  node["amenity"="pharmacy"](around:$radiusMeters,$latitude,$longitude);
  way["amenity"="pharmacy"](around:$radiusMeters,$latitude,$longitude);
  node["healthcare"="pharmacy"](around:$radiusMeters,$latitude,$longitude);
  way["healthcare"="pharmacy"](around:$radiusMeters,$latitude,$longitude);
  node["shop"="chemist"](around:$radiusMeters,$latitude,$longitude);
);
out center 40;
''';

    try {
      for (final endpoint in endpoints) {
        try {
          final response = await httpClient
              .post(
                Uri.parse(endpoint),
                headers: const {
                  'Content-Type': 'application/x-www-form-urlencoded',
                  'User-Agent': 'MediScanApp/1.0 (SriLankaHealthAssistant)',
                },
                body: {'data': query},
              )
              .timeout(const Duration(seconds: 12));

          if (response.statusCode == 200) {
            final parsed = parseOverpassResponse(
              response.body,
              userLat: latitude,
              userLng: longitude,
            );
            return parsed;
          }
        } catch (_) {
          // Try next Overpass mirror
        }
      }
      return const [];
    } finally {
      if (shouldClose) {
        httpClient.close();
      }
    }
  }

  /// Parse Overpass JSON into sorted [NearbyPharmacy] items (pure & unit-testable)
  static List<NearbyPharmacy> parseOverpassResponse(
    String rawJson, {
    required double userLat,
    required double userLng,
  }) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) return const [];
    final elements = decoded['elements'];
    if (elements is! List) return const [];

    final pharmacies = <NearbyPharmacy>[];
    final seenKeys = <String>{};

    for (final el in elements) {
      if (el is! Map<String, dynamic>) continue;

      double? lat = (el['lat'] as num?)?.toDouble();
      double? lng = (el['lon'] as num?)?.toDouble();
      if ((lat == null || lng == null) && el['center'] is Map) {
        final center = el['center'] as Map;
        lat = (center['lat'] as num?)?.toDouble();
        lng = (center['lon'] as num?)?.toDouble();
      }
      if (lat == null || lng == null) continue;

      final tags = el['tags'] is Map
          ? Map<String, dynamic>.from(el['tags'] as Map)
          : const <String, dynamic>{};

      final name = (tags['name']?.toString().trim().isNotEmpty == true)
          ? tags['name'].toString().trim()
          : (tags['name:en']?.toString().trim().isNotEmpty == true)
              ? tags['name:en'].toString().trim()
              : (tags['name:si']?.toString().trim().isNotEmpty == true)
                  ? tags['name:si'].toString().trim()
                  : 'Local Pharmacy (ඖෂධසල)';

      final dedupeKey =
          '${name.toLowerCase()}_${lat.toStringAsFixed(4)}_${lng.toStringAsFixed(4)}';
      if (!seenKeys.add(dedupeKey)) continue;

      final addressParts = <String>[];
      for (final k in [
        'addr:housenumber',
        'addr:street',
        'addr:suburb',
        'addr:city',
        'addr:town',
        'addr:village',
      ]) {
        final v = tags[k]?.toString().trim();
        if (v != null && v.isNotEmpty) {
          addressParts.add(v);
        }
      }
      final fullAddr = tags['addr:full']?.toString().trim();
      final address = (fullAddr != null && fullAddr.isNotEmpty)
          ? fullAddr
          : (addressParts.isNotEmpty ? addressParts.join(', ') : null);

      final phone = tags['phone']?.toString().trim() ??
          tags['contact:phone']?.toString().trim() ??
          tags['mobile']?.toString().trim();

      final hours = tags['opening_hours']?.toString().trim();
      final is24 = hours != null && hours.toLowerCase().contains('24/7');

      final dist = calculateDistanceMeters(userLat, userLng, lat, lng);

      pharmacies.add(
        NearbyPharmacy(
          id: '${el['type'] ?? 'node'}_${el['id'] ?? pharmacies.length}',
          name: name,
          latitude: lat,
          longitude: lng,
          distanceMeters: dist,
          address: address,
          phone: (phone != null && phone.isNotEmpty) ? phone : null,
          openingHours: (hours != null && hours.isNotEmpty) ? hours : null,
          is24Hours: is24,
        ),
      );
    }

    pharmacies.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return pharmacies;
  }

  /// Optional lightweight reverse geocode so the user sees their town/suburb name
  static Future<String?> reverseGeocodeArea(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng&zoom=14',
      );
      final resp = await http
          .get(
            uri,
            headers: const {
              'User-Agent': 'MediScanApp/1.0 (SriLankaHealthAssistant)',
            },
          )
          .timeout(const Duration(seconds: 6));

      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body);
        if (json is Map<String, dynamic> && json['address'] is Map) {
          final addr = json['address'] as Map;
          final parts = <String>[];
          for (final key in [
            'suburb',
            'town',
            'village',
            'city',
            'state_district',
          ]) {
            final v = addr[key]?.toString().trim();
            if (v != null && v.isNotEmpty && !parts.contains(v)) {
              parts.add(v);
              if (parts.length == 2) break;
            }
          }
          if (parts.isNotEmpty) return parts.join(', ');
        }
      }
    } catch (_) {}
    return null;
  }
}
