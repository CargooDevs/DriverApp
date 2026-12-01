import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';
import '../models/vehicle_model.dart';

/// Supabase calls for the signed-in driver's own vehicles (`vehicles` table).
///
/// The database only lets a driver add vehicles for themselves, never as
/// premium and never owned by a fleet (see the vehicles policies).
class VehicleApi {
  final SupabaseClient _client;

  VehicleApi({SupabaseClient? client}) : _client = client ?? SupabaseService.client;

  /// Registers a vehicle for the signed-in driver. Every field is required by
  /// the database. [vehicleTypeId] must be a real `vehicle_types` uuid (see
  /// `VehicleType.isFromDatabase`). The plate is stored in upper case so
  /// "ld-00-00-xx" and "LD-00-00-XX" count as the same plate.
  Future<VehicleModel> addMyVehicle({
    required String vehicleTypeId,
    required String plateNumber,
    required String brand,
    required String model,
    required int year,
  }) async {
    final driverId = _client.auth.currentUser?.id;
    if (driverId == null) {
      throw StateError('É necessário iniciar sessão para registar um veículo.');
    }
    try {
      final row = await _client
          .from('vehicles')
          .insert({
            'driver_id': driverId,
            'vehicle_type_id': vehicleTypeId,
            'plate_number': plateNumber.trim().toUpperCase(),
            'year': year,
            'brand': brand.trim(),
            'model': model.trim(),
          })
          .select()
          .single();
      return VehicleModel.fromMap(row);
    } on PostgrestException catch (e) {
      // 23505 = unique violation: the plate already exists.
      if (e.code == '23505') {
        throw StateError('Esta matrícula já está registada.');
      }
      rethrow;
    }
  }

  /// The signed-in driver's vehicles, oldest first.
  Future<List<VehicleModel>> fetchMyVehicles() async {
    final driverId = _client.auth.currentUser?.id;
    if (driverId == null) return [];
    final rows = await _client
        .from('vehicles')
        .select()
        .eq('driver_id', driverId)
        .order('created_at', ascending: true);
    return rows.map(VehicleModel.fromMap).toList();
  }
}