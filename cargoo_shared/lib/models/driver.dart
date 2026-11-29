/// A driver account. Maps to the `drivers` table.
///
/// `driverId` is the Supabase Auth user id (`auth.uid()`).
///
/// The app can only edit `full_name` and `phone`. `status`, `rating` and
/// `driver_cash_bal` are read-only for clients (enforced by column grants in
/// the database) and are changed by an admin / server side.
class Driver {
  final String driverId;
  final String? fleetId;
  final String fullName;
  final String phone;
  final String email;
  final String licenseNumber;

  /// One of: `pending` (new account, awaiting approval), `active` (approved),
  /// `inactive`, `suspended`. These are the values the database allows.
  final String status;

  /// Average rating from 0 to 5.
  final double rating;

  /// Cash the driver currently owes / holds, maintained by the platform.
  final double driverCashBal;

  const Driver({
    required this.driverId,
    this.fleetId,
    this.fullName = '',
    this.phone = '',
    this.email = '',
    this.licenseNumber = '',
    this.status = 'pending',
    this.rating = 5.0,
    this.driverCashBal = 0,
  });

  /// True when the account is approved and may see jobs and send offers.
  bool get isActive => status == 'active';

  /// Old name for [isActive]. The database has no 'verified' status; kept so
  /// existing screens keep compiling.
  bool get isVerified => isActive;

  /// Builds a [Driver] from a row of the `drivers` table.
  factory Driver.fromMap(Map<String, dynamic> map) => Driver(
        driverId: map['driver_id'] as String,
        fleetId: map['fleet_id'] as String?,
        fullName: map['full_name'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        email: map['email'] as String? ?? '',
        licenseNumber: map['license_number'] as String? ?? '',
        status: map['status'] as String? ?? 'pending',
        rating: (map['rating'] as num?)?.toDouble() ?? 5.0,
        driverCashBal: (map['driver_cash_bal'] as num?)?.toDouble() ?? 0,
      );
}