import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// Konum izni durumu (O5 ve konumsuz mod).
enum LocationAccess { granted, denied, deniedForever, serviceDisabled }

/// geolocator üstünde ince katman; ekranlar doğrudan Geolocator çağırmasın.
class LocationService {
  Future<LocationAccess> status() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocationAccess.serviceDisabled;
    return _map(await Geolocator.checkPermission());
  }

  /// Sistem izin penceresini açar (gerekiyorsa).
  Future<LocationAccess> request() async {
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    final access = _map(p);
    if (access == LocationAccess.granted && !await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceDisabled;
    }
    return access;
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  /// İzin yoksa `null`.
  Future<Position?> current() async {
    if (await status() != LocationAccess.granted) return null;
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 12)),
      );
    } catch (_) {
      return Geolocator.getLastKnownPosition();
    }
  }

  static LocationAccess _map(LocationPermission p) => switch (p) {
    LocationPermission.always || LocationPermission.whileInUse => LocationAccess.granted,
    LocationPermission.deniedForever => LocationAccess.deniedForever,
    _ => LocationAccess.denied,
  };
}

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

/// Anlık konum (izin yoksa null). Yenilemek için `ref.invalidate(currentPositionProvider)`.
final currentPositionProvider = FutureProvider<Position?>((ref) => ref.read(locationServiceProvider).current());
