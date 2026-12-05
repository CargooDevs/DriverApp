import 'package:geolocator/geolocator.dart';

import '../models/geo.dart';

/// Why the device position could not be obtained.
enum LocationProblem {
  /// The phone's location switch (GPS) is off.
  serviceDisabled,

  /// The user refused the permission this time; we may ask again.
  permissionDenied,

  /// The user chose "never ask again"; only the phone settings can fix it.
  permissionDeniedForever,
}

/// Thrown by [LocationService] when the position is not available.
/// [message] is ready to show to the user.
class LocationException implements Exception {
  final LocationProblem problem;

  const LocationException(this.problem);

  String get message {
    switch (problem) {
      case LocationProblem.serviceDisabled:
        return 'Ative a localização (GPS) do telemóvel para continuar.';
      case LocationProblem.permissionDenied:
        return 'Precisamos da sua localização para mostrar o mapa e os motoristas próximos.';
      case LocationProblem.permissionDeniedForever:
        return 'A permissão de localização está bloqueada. Ative-a nas definições da aplicação.';
    }
  }

  @override
  String toString() => message;
}

/// The device's position, for both apps (wraps the `geolocator` package).
///
/// Android needs ACCESS_FINE_LOCATION and ACCESS_COARSE_LOCATION in
/// AndroidManifest.xml (geolocator normally adds them already).
class LocationService {
  LocationService._();

  /// Makes sure the app may read the position, asking the user if needed.
  /// Throws a [LocationException] when it cannot.
  static Future<void> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationProblem.serviceDisabled);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(LocationProblem.permissionDenied);
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationProblem.permissionDeniedForever);
    }
  }

  /// True when permission is already granted. Never shows a dialog.
  static Future<bool> hasPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  /// The user's position right now (asks for permission first). Takes a
  /// second or two; throws a [LocationException], or a TimeoutException if no
  /// fix arrives within [timeout].
  static Future<GeoPoint> currentPoint({
    Duration timeout = const Duration(seconds: 15),
  }) async {
    await ensurePermission();
    final position = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: timeout,
      ),
    );
    return GeoPoint(position.latitude, position.longitude);
  }

  /// The last position the phone remembers. Instant but possibly old, and null
  /// when there is none or permission is missing. Good for opening a map
  /// quickly before [currentPoint] answers.
  static Future<GeoPoint?> lastKnownPoint() async {
    if (!await hasPermission()) return null;
    final position = await Geolocator.getLastKnownPosition();
    return position == null
        ? null
        : GeoPoint(position.latitude, position.longitude);
  }

  /// A live stream of positions, emitting only after the device has moved at
  /// least [distanceFilterMeters]. Used later by the driver app to share its
  /// location. Throws a [LocationException] through the stream if permission
  /// is missing.
  static Stream<GeoPoint> watch({int distanceFilterMeters = 50}) async* {
    await ensurePermission();
    yield* Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilterMeters,
      ),
    ).map((position) => GeoPoint(position.latitude, position.longitude));
  }

  /// Opens the phone's location (GPS) settings screen.
  static Future<bool> openLocationSettings() =>
      Geolocator.openLocationSettings();

  /// Opens this app's settings page, for when permission is blocked.
  static Future<bool> openAppSettings() => Geolocator.openAppSettings();
}