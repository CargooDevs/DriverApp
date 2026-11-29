import 'package:material_ui/material_ui.dart';

// ---------------------------------------------------------------------------
// Core models shared by the Cargoo client app and the Cargoo driver app.
//
// Every class here maps to one Supabase table. `fromMap` turns a row returned
// by supabase_flutter (a Map<String, dynamic> keyed by the snake_case column
// names) into a Dart object.
//
// Models never talk to the network. All queries live in `lib/services/`.
// ---------------------------------------------------------------------------

/// A passenger / cargo customer. Maps to the `users` table.
///
/// `userId` is the same uuid as the Supabase Auth user (`auth.uid()`). The
/// row-level-security policies compare `auth.uid()` with `user_id`, so the
/// profile row must be created with the Auth user's id (see `AuthApi`).
class AppUser {
  final String userId;
  final String name;
  final String surname;
  final String email;
  final String phone;

  const AppUser({
    required this.userId,
    required this.name,
    this.surname = '',
    required this.email,
    this.phone = '',
  });

  /// "Name Surname", or just the name when there is no surname.
  String get fullName => surname.isEmpty ? name : '$name $surname';

  /// Builds an [AppUser] from a row of the `users` table.
  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        userId: map['user_id'] as String,
        name: map['name'] as String? ?? '',
        surname: map['surname'] as String? ?? '',
        email: map['email'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
      );

  /// The columns to send when inserting this user into `users`.
  /// `created_at` is filled by the database.
  Map<String, dynamic> toInsertMap() => {
        'user_id': userId,
        'name': name,
        'surname': surname,
        'email': email,
        'phone': phone,
      };
}

/// A company that owns vehicles and employs drivers. Maps to `fleets`.
class Fleet {
  final String fleetId;
  final String name;
  final String email;
  final String phone;

  const Fleet({
    required this.fleetId,
    required this.name,
    this.email = '',
    this.phone = '',
  });

  /// Builds a [Fleet] from a row of the `fleets` table.
  factory Fleet.fromMap(Map<String, dynamic> map) => Fleet(
        fleetId: map['fleet_id'] as String,
        name: map['name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
      );
}

/// A category of vehicle (Economy, Moto, XL, XXL...). Maps to `vehicle_types`.
///
/// `base_price` and `price_per_km` are columns added by a migration. They
/// default to 0 in the database, so fill them in per vehicle type or every
/// estimate will be 0.
class VehicleType {
  /// The `vehicle_type_id` uuid. Posts and vehicles reference this value.
  final String id;
  final String name;
  final String description;
  final double basePrice;
  final double pricePerKm;

  const VehicleType({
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

  /// Builds a [VehicleType] from a row of the `vehicle_types` table.
  factory VehicleType.fromMap(Map<String, dynamic> map) => VehicleType(
        id: map['vehicle_type_id'] as String,
        name: map['name'] as String? ?? '',
        description: map['description'] as String? ?? '',
        basePrice: (map['base_price'] as num?)?.toDouble() ?? 0,
        pricePerKm: (map['price_per_km'] as num?)?.toDouble() ?? 0,
      );

  /// Display-only list for when the database cannot be reached.
  /// The ids are NOT real uuids (see [isFromDatabase]).
  static const List<VehicleType> fallback = [
    VehicleType(id: 'fallback-moto', name: 'Moto', basePrice: 6.0, pricePerKm: 1.2),
    VehicleType(id: 'fallback-hatch', name: 'Carro Utilitário', basePrice: 12.0, pricePerKm: 1.8),
    VehicleType(id: 'fallback-van', name: 'Van', basePrice: 25.0, pricePerKm: 2.6),
    VehicleType(id: 'fallback-truck', name: 'Caminhão 3/4', basePrice: 60.0, pricePerKm: 4.2),
  ];
}

/// A vehicle owned by a driver and/or a fleet. Maps to `vehicles`.
///
/// The database requires at least one of `fleet_id` / `driver_id` to be set.
class Vehicle {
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

  const Vehicle({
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

  /// Builds a [Vehicle] from a row of the `vehicles` table.
  factory Vehicle.fromMap(Map<String, dynamic> map) => Vehicle(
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