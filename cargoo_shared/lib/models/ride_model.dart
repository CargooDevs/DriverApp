import '../models/geo.dart';
/// Where a ride is in its life. The database stores these as text in
/// `rides.status`.
///
/// Normal order:
/// searching -> driverAssigned -> pickingUp -> inTransit -> delivered.
/// A ride can be cancelled before it is assigned.
enum RideStatus {
  searching,
  driverAssigned,
  pickingUp,
  inTransit,
  delivered,
  cancelled,
  unknown;

  /// Converts the database text into a [RideStatus].
  ///
  /// The older names ('requested', 'accepted', 'in_progress', 'completed') are
  /// still understood so old rows display correctly, but new rows use the
  /// names in [toDb].
  static RideStatus fromDb(String value) {
    switch (value) {
      case 'searching':
      case 'requested':
        return RideStatus.searching;
      case 'driver_assigned':
      case 'accepted':
        return RideStatus.driverAssigned;
      case 'picking_up':
        return RideStatus.pickingUp;
      case 'in_transit':
      case 'in_progress':
        return RideStatus.inTransit;
      case 'delivered':
      case 'completed':
        return RideStatus.delivered;
      case 'cancelled':
        return RideStatus.cancelled;
      default:
        return RideStatus.unknown;
    }
  }

  /// The text to store in `rides.status`. Throws for [unknown], which must
  /// never be written to the database.
  String toDb() {
    switch (this) {
      case RideStatus.searching:
        return 'searching';
      case RideStatus.driverAssigned:
        return 'driver_assigned';
      case RideStatus.pickingUp:
        return 'picking_up';
      case RideStatus.inTransit:
        return 'in_transit';
      case RideStatus.delivered:
        return 'delivered';
      case RideStatus.cancelled:
        return 'cancelled';
      case RideStatus.unknown:
        throw StateError('Cannot persist an unknown ride status.');
    }
  }

  /// Text shown to the user for this status.
  String get label {
    switch (this) {
      case RideStatus.searching:
        return 'Procurando motorista...';
      case RideStatus.driverAssigned:
        return 'Motorista a caminho';
      case RideStatus.pickingUp:
        return 'Chegando ao local';
      case RideStatus.inTransit:
        return 'Em trânsito';
      case RideStatus.delivered:
        return 'Concluído';
      case RideStatus.cancelled:
        return 'Cancelado';
      case RideStatus.unknown:
        return 'Estado da corrida indisponível';
    }
  }
}

/// Kind of trip: carrying a passenger, or delivering cargo that was already
/// agreed (created when a customer accepts an offer on a `CargoPost`).
/// Stored in `rides.ride_type` as 'passenger' or 'cargo'.
enum RideType {
  passenger,
  cargo;

  /// Converts the database text into a [RideType]
  /// (old 'standard' rows count as passenger).
  static RideType fromDb(String? value) =>
      value == 'cargo' ? RideType.cargo : RideType.passenger;

  /// The text to store in `rides.ride_type`.
  String toDb() => name;
}

/// A trip between a customer and a driver. Maps to the `rides` table.
class RideModel {
  final String rideId;
  final String userId;

  /// Null while the ride is still [RideStatus.searching].
  final String? driverId;
  final String pickUp;
  final String dropOff;
  final double totalFare;
  final String? paymentId;
  final RideStatus status;
  final String? convId;
  final RideType rideType;
  final DateTime? createdAt;
  /// Where the customer is picked up / dropped off. Null for rides created
  /// before locations were stored.
  final GeoPoint? pickupPoint;
  final GeoPoint? dropoffPoint;

  /// Route length in metres and expected travel time in seconds, as computed
  /// by the routing API when the ride was requested.
  final int? distanceM;
  final int? durationS;

  /// The route line, encoded as a string, so the ride can be redrawn on a map
  /// later without paying for another routing call.
  final String? routePolyline;

  const RideModel({
    required this.rideId,
    required this.userId,
    this.driverId,
    required this.pickUp,
    required this.dropOff,
    required this.totalFare,
    this.paymentId,
    this.status = RideStatus.searching,
    this.convId,
    this.rideType = RideType.passenger,
    this.createdAt,
    this.pickupPoint,
    this.dropoffPoint,
    this.distanceM,
    this.durationS,
    this.routePolyline,
  });

  /// Builds a [RideModel] from a row of the `rides` table. Also used for the JSON
  /// returned by the database functions `accept_cargo_candidate` and
  /// `accept_passenger_ride`.
  factory RideModel.fromMap(Map<String, dynamic> map) => RideModel(
        rideId: map['ride_id'] as String,
        userId: map['user_id'] as String,
        driverId: map['driver_id'] as String?,
        pickUp: map['pick_up'] as String? ?? '',
        dropOff: map['drop_off'] as String? ?? '',
        totalFare: (map['total_fare'] as num?)?.toDouble() ?? 0,
        paymentId: map['payment_id'] as String?,
        status: RideStatus.fromDb(map['status'] as String? ?? 'searching'),
        convId: map['conv_id'] as String?,
        rideType: RideType.fromDb(map['ride_type'] as String?),
        createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'] as String) : null,
        pickupPoint: GeoPoint.fromColumns(map, 'pickup_lat', 'pickup_lng'),
        dropoffPoint: GeoPoint.fromColumns(map, 'dropoff_lat', 'dropoff_lng'),
        distanceM: (map['distance_m'] as num?)?.toInt(),
        durationS: (map['duration_s'] as num?)?.toInt(),
        routePolyline: map['route_polyline'] as String?,
      );
}