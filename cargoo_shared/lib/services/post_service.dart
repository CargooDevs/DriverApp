import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/post_model.dart';
import '../models/ride_model.dart';
import 'supabase_service.dart';
import '../models/vehicletype_model.dart';

/// Everything the customer fills in when publishing a cargo request.
class CreateCargoPostRequest {
  final String title;
  final String description;
  final double? cargoWeightKg;
  final bool isFragile;
  final bool needsHelper;

  /// Must be a real `vehicle_types.vehicle_type_id` (see
  /// [VehicleType.isFromDatabase]).
  final String vehicleTypeId;
  final String pickupAddress;
  final String dropoffAddress;

  const CreateCargoPostRequest({
    required this.title,
    required this.description,
    required this.cargoWeightKg,
    required this.isFragile,
    required this.needsHelper,
    required this.vehicleTypeId,
    required this.pickupAddress,
    required this.dropoffAddress,
  });
}

/// One offer shown to the customer: the offer itself plus the driver's name
/// and rating (null if the profile could not be matched).
class CargoCandidateOffer {
  final PostCandidate candidate;
  final OfferDriverProfile? driver;

  const CargoCandidateOffer({required this.candidate, this.driver});
}

/// Supabase calls for the cargo marketplace.
///
/// Customer side: [loadVehicleTypes], [createPost], [fetchMyPosts],
/// [watchPendingOffers], [acceptOffer].
/// Driver side: [fetchOpenPosts], [submitOffer], [updateOfferPrice].
///
/// Access rules (who may see or change what) are enforced by the database
/// policies, not by this code.
class CargoApi {
  final SupabaseClient _client;

  CargoApi({SupabaseClient? client})
      : _client = client ?? SupabaseService.client;

  /// Loads all vehicle types (readable by everyone, even signed out).
  Future<List<VehicleTypeModel>> loadVehicleTypes() async {
    final rows = await _client.from('vehicle_types').select();
    return rows.map(VehicleTypeModel.fromMap).toList();
  }

  /// Publishes a new cargo request for the signed-in customer. The post
  /// starts as `open`, so active drivers can immediately see it and send
  /// offers. Throws if nobody is signed in or the addresses/weight are invalid.
  Future<PostModel> createPost(CreateCargoPostRequest request) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('É necessário iniciar sessão para publicar uma carga.');
    }

    final pickupAddress = request.pickupAddress.trim();
    final dropoffAddress = request.dropoffAddress.trim();
    if (pickupAddress.isEmpty || dropoffAddress.isEmpty) {
      throw ArgumentError('Informe os locais de coleta e entrega.');
    }
    if (request.cargoWeightKg != null &&
        (!request.cargoWeightKg!.isFinite || request.cargoWeightKg! < 0)) {
      throw ArgumentError.value(
        request.cargoWeightKg,
        'cargoWeightKg',
        'O peso deve ser um número válido e não negativo.',
      );
    }

    final row = await _client
        .from('posts')
        .insert({
          'user_id': userId,
          'title': request.title.trim().isEmpty
              ? 'Envio de carga'
              : request.title.trim(),
          'status': 'open',
          'vehicle_type_id': request.vehicleTypeId,
          'category': 'cargo',
          'description': request.description.trim(),
          'cargo_weight_kg': request.cargoWeightKg,
          'is_fragile': request.isFragile,
          'needs_helper': request.needsHelper,
          'pickup_address': pickupAddress,
          'dropoff_address': dropoffAddress,
        })
        .select()
        .single();

    return PostModel.fromMap(row);
  }

  /// The signed-in customer's own cargo posts, newest first.
  Future<List<PostModel>> fetchMyPosts() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('É necessário iniciar sessão para ver as suas cargas.');
    }
    final rows = await _client
        .from('posts')
        .select()
        .eq('user_id', userId)
        .eq('category', 'cargo')
        .order('created_at', ascending: false);
    return rows.map(PostModel.fromMap).toList();
  }

  /// Open cargo posts that a driver can bid on, newest first.
  /// The database only returns rows to active drivers, so a customer or a
  /// pending driver gets an empty list.
  Future<List<PostModel>> fetchOpenPosts() async {
    final rows = await _client
        .from('posts')
        .select()
        .eq('status', 'open')
        .eq('category', 'cargo')
        .order('created_at', ascending: false);
    return rows.map(PostModel.fromMap).toList();
  }

  /// Driver sends a price offer for a post. Only one offer per post is
  /// allowed; to change the price afterwards use [updateOfferPrice].
  Future<PostCandidate> submitOffer({
    required String postId,
    required double proposedPrice,
  }) async {
    final driverId = _client.auth.currentUser?.id;
    if (driverId == null) {
      throw StateError('É necessário iniciar sessão para enviar uma proposta.');
    }
    if (!proposedPrice.isFinite || proposedPrice <= 0) {
      throw ArgumentError.value(
        proposedPrice,
        'proposedPrice',
        'O preço deve ser maior que zero.',
      );
    }

    try {
      final row = await _client
          .from('post_candidates')
          .insert({
            'post_id': postId,
            'driver_id': driverId,
            'proposed_price': proposedPrice,
            'status': 'pending',
          })
          .select()
          .single();
      return PostCandidate.fromMap(row);
    } on PostgrestException catch (e) {
      // 23505 = unique violation: this driver already bid on this post.
      if (e.code == '23505') {
        throw StateError('Já enviou uma proposta para esta carga.');
      }
      rethrow;
    }
  }

  /// Driver changes the price of their own offer while it is still pending.
  /// Throws if the offer was already accepted/rejected or is not theirs.
  Future<PostCandidate> updateOfferPrice({
    required String candidateId,
    required double proposedPrice,
  }) async {
    if (!proposedPrice.isFinite || proposedPrice <= 0) {
      throw ArgumentError.value(
        proposedPrice,
        'proposedPrice',
        'O preço deve ser maior que zero.',
      );
    }
    final row = await _client
        .from('post_candidates')
        .update({'proposed_price': proposedPrice})
        .eq('candidate_id', candidateId)
        .select()
        .maybeSingle();
    if (row == null) {
      throw StateError('Não foi possível alterar a proposta (já foi decidida?).');
    }
    return PostCandidate.fromMap(row);
  }

  /// Live list of the PENDING offers on one of the customer's posts, each with
  /// the driver's name and rating. Emits again whenever an offer is added or
  /// changes, so the screen updates by itself.
  Stream<List<CargoCandidateOffer>> watchPendingOffers(String postId) {
    return _client
        .from('post_candidates')
        .stream(primaryKey: ['candidate_id'])
        .eq('post_id', postId)
        .asyncMap((rows) async {
      final candidates = rows
          .map(PostCandidate.fromMap)
          .where((offer) => offer.status == 'pending')
          .toList();
      if (candidates.isEmpty) return <CargoCandidateOffer>[];

      final profiles = await _loadOfferProfiles(postId);
      return candidates
          .map((candidate) => CargoCandidateOffer(
                candidate: candidate,
                driver: profiles[candidate.driverId],
              ))
          .toList();
    });
  }

  /// Calls the database function that returns name + rating for every driver
  /// with a pending offer on [postId] (only the post owner is allowed to).
  /// Result is keyed by driver id.
  Future<Map<String, OfferDriverProfile>> _loadOfferProfiles(String postId) async {
    final result = await _client.rpc(
      'get_cargo_offer_driver_profiles',
      params: {'p_post_id': postId},
    );
    return {
      for (final row in (result as List))
        (row as Map)['driver_id'] as String:
            OfferDriverProfile.fromMap(Map<String, dynamic>.from(row)),
    };
  }

  /// Customer accepts one offer. In a single database transaction this
  /// creates the ride (status `driver_assigned`), marks the post `matched`,
  /// accepts this offer and rejects the others. Returns the new ride.
  Future<RideModel> acceptOffer(String candidateId) async {
    final result = await _client.rpc(
      'accept_cargo_candidate',
      params: {'p_candidate_id': candidateId},
    );
    if (result is! Map) {
      throw const FormatException(
        'A API de aceitação devolveu uma resposta inválida.',
      );
    }

    return RideModel.fromMap(Map<String, dynamic>.from(result));
  }
}