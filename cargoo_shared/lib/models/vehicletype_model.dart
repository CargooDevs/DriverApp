import 'package:material_ui/material_ui.dart';

/// A category of vehicle (Economy, Moto, XL, XXL...). Maps to `vehicle_types`.
///
/// `base_price` and `price_per_km` are columns added by a migration. They
/// default to 0 in the database, so fill them in per vehicle type or every
/// estimate will be 0.
class VehicleTypeModel {
  /// The `vehicle_type_id` uuid. Posts and vehicles reference this value.
  final String id;
  final String name;
  final String description;
  final double basePrice;
  final double pricePerKm;

  const VehicleTypeModel({
    required this.id,
    required this.name,
    this.description = '',
    this.basePrice = 0,
    this.pricePerKm = 0,
  });

  /// Estimated price for a trip: base price + distance * price per km.
  double estimateFor(double distanceKm) => basePrice + (distanceKm * pricePerKm);

  /// Icon shown in the UI. Chosen from the NAME because the id is a uuid.
  /// Matches the seeded names (Moto, XL, XXL...) and the Portuguese fallback
  /// names; anything unknown gets a generic delivery truck.
  IconData get icon {
    final key = name.toLowerCase();
    if (key.contains('moto')) return Icons.two_wheeler;
    if (key == 'xxl' || key.contains('caminh') || key.contains('truck')) {
      return Icons.fire_truck_outlined;
    }
    if (key == 'xl' || key.contains('van')) {
      return Icons.airport_shuttle_outlined;
    }
    return Icons.local_shipping_outlined;
  }

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// True when [id] is a real database uuid.
  ///
  /// Items from [fallback] have fake ids. They are fine to display offline but
  /// must never be sent to Supabase: `posts.vehicle_type_id` is a foreign key.
  bool get isFromDatabase => _uuidPattern.hasMatch(id);

  /// Builds a [VehicleTypeModel] from a row of the `vehicle_types` table.
  factory VehicleTypeModel.fromMap(Map<String, dynamic> map) => VehicleTypeModel(
        id: map['vehicle_type_id'] as String,
        name: map['name'] as String? ?? '',
        description: map['description'] as String? ?? '',
        basePrice: (map['base_price'] as num?)?.toDouble() ?? 0,
        pricePerKm: (map['price_per_km'] as num?)?.toDouble() ?? 0,
      );

  /// Display-only list for when the database cannot be reached.
  /// The ids are NOT real uuids (see [isFromDatabase]).
  static const List<VehicleTypeModel> fallback = [
    VehicleTypeModel(id: 'fallback-moto', name: 'Moto', basePrice: 6.0, pricePerKm: 1.2),
    VehicleTypeModel(id: 'fallback-hatch', name: 'Carro Utilitário', basePrice: 12.0, pricePerKm: 1.8),
    VehicleTypeModel(id: 'fallback-van', name: 'Van', basePrice: 25.0, pricePerKm: 2.6),
    VehicleTypeModel(id: 'fallback-truck', name: 'Caminhão 3/4', basePrice: 60.0, pricePerKm: 4.2),
  ];
}