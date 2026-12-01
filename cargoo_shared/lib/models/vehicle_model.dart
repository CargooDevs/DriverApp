// ---------------------------------------------------------------------------
/// A vehicle owned by a driver and/or a fleet. Maps to `vehicles`.
///
/// The database requires at least one of `fleet_id` / `driver_id` to be set.
class VehicleModel {
  final String vehicleId;
  final String? fleetId;

  /// Empty string when the vehicle belongs only to a fleet (`driver_id` is null).
  final String driverId;
  final String vehicleTypeId;
  final String plateNumber;
  final int? year;
  final String brand;
  final String model;
  final String? image;
  final bool isPremium;

  const VehicleModel({
    required this.vehicleId,
    this.fleetId,
    required this.driverId,
    required this.vehicleTypeId,
    this.plateNumber = '',
    this.year,
    this.brand = '',
    this.model = '',
    this.image,
    this.isPremium = false,
  });

  /// Builds a [VehicleModel] from a row of the `vehicles` table.
  factory VehicleModel.fromMap(Map<String, dynamic> map) => VehicleModel(
        vehicleId: map['vehicle_id'] as String,
        fleetId: map['fleet_id'] as String?,
        driverId: map['driver_id'] as String? ?? '',
        vehicleTypeId: map['vehicle_type_id'] as String? ?? '',
        plateNumber: map['plate_number'] as String? ?? '',
        year: (map['year'] as num?)?.toInt(),
        brand: map['brand'] as String? ?? '',
        model: map['model'] as String? ?? '',
        image: map['image'] as String?,
        isPremium: map['is_premium'] as bool? ?? false,
      );
}