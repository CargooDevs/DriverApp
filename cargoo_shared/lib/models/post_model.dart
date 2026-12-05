import 'geo.dart';
// ---------------------------------------------------------------------------
// Models for the cargo marketplace.
//
// Flow: a customer publishes a [CargoPost] -> drivers send a [PostCandidate]
// (an offer with a price) -> the customer accepts one offer -> the database
// creates a ride and marks the post as matched.
//
// These classes only describe data. The Supabase calls live in
// `services/cargo_api.dart`.
// ---------------------------------------------------------------------------

/// A request published by a customer. Maps to the `posts` table.
/// Used for cargo today; `category` leaves room for other post types later.
class PostModel {
  final String postId;
  final String userId;

  /// Set by the database when an offer is accepted; null while the post is open.
  final String? rideId;

  /// One of: `open`, `matched`, `completed`, `cancelled`, `expired`.
  final String status;

  /// Which kind of vehicle the customer needs (`vehicle_types.vehicle_type_id`).
  final String vehicleTypeId;

  /// `cargo` for this flow (reserved: `ride`, `hire`).
  final String category;
  final String title;
  final String? description;
  final double? cargoWeightKg;
  final bool isFragile;
  final bool needsHelper;
  final String pickupAddress;
  final String dropoffAddress;
  final DateTime? createdAt;
  /// Map positions of the pick-up and drop-off. Null for posts created before
  /// locations were stored.
  final GeoPoint? pickupPoint;
  final GeoPoint? dropoffPoint;


  const PostModel({
    required this.postId,
    required this.userId,
    this.rideId,
    this.status = 'open',
    required this.vehicleTypeId,
    this.category = 'cargo',
    required this.title,
    this.description,
    this.cargoWeightKg,
    this.isFragile = false,
    this.needsHelper = false,
    required this.pickupAddress,
    required this.dropoffAddress,
    this.createdAt,
    this.pickupPoint,
    this.dropoffPoint,
  });

  /// True while drivers can still send offers.
  bool get isOpen => status == 'open';

  /// Builds a [PostModel] from a row of the `posts` table.
  factory PostModel.fromMap(Map<String, dynamic> map) => PostModel(
        postId: map['post_id'] as String,
        userId: map['user_id'] as String,
        rideId: map['ride_id'] as String?,
        status: map['status'] as String? ?? 'open',
        vehicleTypeId: map['vehicle_type_id'] as String? ?? '',
        category: map['category'] as String? ?? 'cargo',
        title: map['title'] as String? ?? '',
        description: map['description'] as String?,
        cargoWeightKg: (map['cargo_weight_kg'] as num?)?.toDouble(),
        isFragile: map['is_fragile'] as bool? ?? false,
        needsHelper: map['needs_helper'] as bool? ?? false,
        pickupAddress: map['pickup_address'] as String? ?? '',
        dropoffAddress: map['dropoff_address'] as String? ?? '',
        createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'] as String) : null,
        pickupPoint: GeoPoint.fromColumns(map, 'pickup_lat', 'pickup_lng'),
        dropoffPoint: GeoPoint.fromColumns(map, 'dropoff_lat', 'dropoff_lng'),
      );
}

/// A driver's offer to carry a [CargoPost]. Maps to `post_candidates`.
/// A driver can send only one offer per post (database unique constraint).
class PostCandidate {
  final String candidateId;
  final String postId;
  final String driverId;
  final String? convId;

  /// The price the driver asks. Offers must be greater than 0.
  final double? proposedPrice;

  /// `pending` (waiting), `accepted` or `rejected`.
  final String status;

  const PostCandidate({
    required this.candidateId,
    required this.postId,
    required this.driverId,
    this.convId,
    this.proposedPrice,
    this.status = 'pending',
  });

  /// Builds a [PostCandidate] from a row of the `post_candidates` table.
  factory PostCandidate.fromMap(Map<String, dynamic> map) => PostCandidate(
        candidateId: map['candidate_id'] as String,
        postId: map['post_id'] as String,
        driverId: map['driver_id'] as String,
        convId: map['conv_id'] as String?,
        proposedPrice: (map['proposed_price'] as num?)?.toDouble(),
        status: map['status'] as String? ?? 'pending',
      );
}

/// The little driver info a customer is allowed to see next to an offer:
/// name and rating. Returned by the database function
/// `get_cargo_offer_driver_profiles` (customers cannot read the `drivers`
/// table directly, which protects phone numbers and licenses).
class OfferDriverProfile {
  final String driverId;
  final String fullName;
  final double rating;

  const OfferDriverProfile({
    required this.driverId,
    required this.fullName,
    this.rating = 5,
  });

  /// Builds a profile from one row returned by the RPC. The column is called
  /// `full_name` (it used to be read as `fullName`, which was always empty).
  factory OfferDriverProfile.fromMap(Map<String, dynamic> map) => OfferDriverProfile(
        driverId: map['driver_id'] as String,
        fullName: map['full_name'] as String? ?? '',
        rating: (map['rating'] as num?)?.toDouble() ?? 5,
      );
}