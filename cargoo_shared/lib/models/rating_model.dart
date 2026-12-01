/// A rating given after a ride. Maps to the `ratings` table.
///
/// One row per (ride, user, driver). It can carry the user's rating of the
/// driver, the driver's rating of the user, or both. Values are 1 to 5.
/// (Like the payment tables, `ratings` has no client policies yet.)
class RatingModel {
  final String ratingId;
  final String userId;
  final String driverId;
  final String rideId;
  final int? ratingToUser;
  final int? ratingToDriver;
  final DateTime? createdAt;

  const RatingModel({
    required this.ratingId,
    required this.userId,
    required this.driverId,
    required this.rideId,
    this.ratingToUser,
    this.ratingToDriver,
    this.createdAt,
  });

  /// Builds a [RatingModel] from a row of the `ratings` table.
  factory RatingModel.fromMap(Map<String, dynamic> map) => RatingModel(
        ratingId: map['rating_id'] as String,
        userId: map['user_id'] as String,
        driverId: map['driver_id'] as String,
        rideId: map['ride_id'] as String,
        ratingToUser: (map['rating_to_user'] as num?)?.toInt(),
        ratingToDriver: (map['rating_to_driver'] as num?)?.toInt(),
        createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'] as String) : null,
      );
}