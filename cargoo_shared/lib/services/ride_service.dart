import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ride_model.dart';
import 'supabase_service.dart';

/// Supabase calls for passenger rides.
///
/// Customer side: [requestPassengerRide], [cancelUnassignedRide], [watchRide].
/// Driver side: [fetchSearchingRides], [acceptPassengerRide].
///
/// Who may see or change which ride is decided by the database policies.
class RideApi {
  final SupabaseClient _client;

  RideApi({SupabaseClient? client}) : _client = client ?? SupabaseService.client;

  /// Customer asks for a ride. The ride is created as `searching` with no
  /// driver; the database rejects any other starting state.
  Future<RideModel> requestPassengerRide({
    required String pickUp,
    required String dropOff,
    required double totalFare,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('É necessário iniciar sessão para pedir uma corrida.');
    }
    if (pickUp.trim().isEmpty || dropOff.trim().isEmpty) {
      throw ArgumentError('Informe os locais de partida e destino.');
    }
    if (!totalFare.isFinite || totalFare < 0) {
      throw ArgumentError.value(totalFare, 'totalFare', 'Preço inválido.');
    }

    final row = await _client
        .from('rides')
        .insert({
          'user_id': userId,
          'pick_up': pickUp.trim(),
          'drop_off': dropOff.trim(),
          'total_fare': totalFare,
          'status': RideStatus.searching.toDb(),
          'ride_type': RideType.passenger.toDb(),
        })
        .select()
        .single();
    return RideModel.fromMap(row);
  }

  /// Customer cancels a ride that no driver has accepted yet. Throws if a
  /// driver got there first (the database only allows cancelling while the
  /// ride is still `searching` with no driver).
  Future<RideModel> cancelUnassignedRide(String rideId) async {
    final row = await _client
        .from('rides')
        .update({'status': RideStatus.cancelled.toDb()})
        .eq('ride_id', rideId)
        .select()
        .maybeSingle();
    if (row == null) {
      throw StateError('Esta corrida já foi aceite por um motorista.');
    }
    return RideModel.fromMap(row);
  }

  /// Live updates for one ride (status, driver...). Emits null if the ride
  /// cannot be found or is not visible to the signed-in user.
  Stream<RideModel?> watchRide(String rideId) {
    return _client
        .from('rides')
        .stream(primaryKey: ['ride_id'])
        .eq('ride_id', rideId)
        .map((rows) => rows.isEmpty ? null : RideModel.fromMap(rows.first));
  }

  /// Passenger rides still waiting for a driver, newest first. Only active
  /// drivers get rows back. Call it again to refresh the list.
  Future<List<RideModel>> fetchSearchingRides() async {
    final rows = await _client
        .from('rides')
        .select()
        .eq('status', RideStatus.searching.toDb())
        .eq('ride_type', RideType.passenger.toDb())
        .order('created_at', ascending: false);
    return rows.map(RideModel.fromMap).toList();
  }

  /// Driver takes a waiting ride. The database function locks the ride, so if
  /// two drivers tap at once only one succeeds; the other gets an error.
  /// Returns the updated ride (status `driver_assigned`).
  Future<RideModel> acceptPassengerRide(String rideId) async {
    final result = await _client.rpc(
      'accept_passenger_ride',
      params: {'p_ride_id': rideId},
    );
    if (result is! Map) {
      throw const FormatException(
        'A API de aceitação devolveu uma resposta inválida.',
      );
    }

    return RideModel.fromMap(Map<String, dynamic>.from(result));
  }
}