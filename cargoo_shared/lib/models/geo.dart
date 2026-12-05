import 'dart:math' as math;

/// A position on Earth: latitude (north/south) and longitude (east/west) in
/// degrees. Used everywhere the app deals with places, instead of passing two
/// loose numbers around.
///
/// The database stores positions as separate `*_lat` / `*_lng` columns;
/// [GeoPoint.fromColumns] reads such a pair.
class GeoPoint {
  /// Degrees north (+) or south (-) of the equator, from -90 to 90.
  final double lat;

  /// Degrees east (+) or west (-) of Greenwich, from -180 to 180.
  final double lng;

  const GeoPoint(this.lat, this.lng);

  /// True when both numbers are real, in-range coordinates.
  bool get isValid =>
      lat.isFinite &&
      lng.isFinite &&
      lat >= -90 &&
      lat <= 90 &&
      lng >= -180 &&
      lng <= 180;

  /// Reads a point from a database row using the given column names
  /// (for example `'pickup_lat'` and `'pickup_lng'`).
  /// Returns null when either value is missing.
  static GeoPoint? fromColumns(
    Map<String, dynamic> map,
    String latKey,
    String lngKey,
  ) {
    final lat = (map[latKey] as num?)?.toDouble();
    final lng = (map[lngKey] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    return GeoPoint(lat, lng);
  }

  /// Straight-line distance to [other] in metres (haversine formula).
  /// Good for "how far is it roughly"; real road distance comes from the
  /// routing API.
  double distanceTo(GeoPoint other) {
    const earthRadiusM = 6371000.0;
    final dLat = _rad(other.lat - lat);
    final dLng = _rad(other.lng - lng);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat)) *
            math.cos(_rad(other.lat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return earthRadiusM * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _rad(double degrees) => degrees * math.pi / 180;

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}