// ---------------------------------------------------------------------------
// Money-related models.
//
// NOTE: `payments`, `driver_cash_ledger`, `cash_ledger_pay` and `payouts` have
// row-level security enabled but NO policies, so the apps cannot read or write
// them. Payments are created by server-side code (service role / database
// functions). These models are ready for when you expose that data.
// ---------------------------------------------------------------------------

/// A payment record. Maps to the `payments` table.
class Payment {
  final String paymentId;
  final double amount;

  /// One of: `cash`, `multicaixa_express`, `paypay`, `transfer`.
  /// Any other value is rejected by the database.
  final String method;

  /// True when the platform (not the driver) collected the money.
  final bool receivedByPlatform;

  /// What the payment is for: `ride`, `hire` or `cash_ledger`.
  final String type;
  final DateTime? date;

  const Payment({
    required this.paymentId,
    required this.amount,
    this.method = 'cash',
    this.receivedByPlatform = false,
    this.type = 'ride',
    this.date,
  });

  /// Builds a [Payment] from a row of the `payments` table.
  factory Payment.fromMap(Map<String, dynamic> map) => Payment(
        paymentId: map['payment_id'] as String,
        amount: (map['amount'] as num?)?.toDouble() ?? 0,
        method: map['method'] as String? ?? 'cash',
        receivedByPlatform: map['received_by_platform'] as bool? ?? false,
        type: map['type'] as String? ?? 'ride',
        date: map['date'] != null ? DateTime.tryParse(map['date'] as String) : null,
      );
}

/// One line of a driver's cash account. Maps to `driver_cash_ledger`.
class DriverCashLedgerEntry {
  final String ledgerId;
  final String driverId;

  /// Positive or negative change applied to the driver's cash balance.
  final double amount;

  /// The driver's balance right after this entry.
  final double balanceAfter;
  final DateTime? date;

  const DriverCashLedgerEntry({
    required this.ledgerId,
    required this.driverId,
    required this.amount,
    required this.balanceAfter,
    this.date,
  });

  /// Builds an entry from a row of the `driver_cash_ledger` table.
  factory DriverCashLedgerEntry.fromMap(Map<String, dynamic> map) => DriverCashLedgerEntry(
        ledgerId: map['ledger_id'] as String,
        driverId: map['driver_id'] as String,
        amount: (map['amount'] as num?)?.toDouble() ?? 0,
        balanceAfter: (map['balance_after'] as num?)?.toDouble() ?? 0,
        date: map['date'] != null ? DateTime.tryParse(map['date'] as String) : null,
      );
}

/// A rating given after a ride. Maps to the `ratings` table.
///
/// One row per (ride, user, driver). It can carry the user's rating of the
/// driver, the driver's rating of the user, or both. Values are 1 to 5.
/// (Like the payment tables, `ratings` has no client policies yet.)
class Rating {
  final String ratingId;
  final String userId;
  final String driverId;
  final String rideId;
  final int? ratingToUser;
  final int? ratingToDriver;
  final DateTime? createdAt;

  const Rating({
    required this.ratingId,
    required this.userId,
    required this.driverId,
    required this.rideId,
    this.ratingToUser,
    this.ratingToDriver,
    this.createdAt,
  });

  /// Builds a [Rating] from a row of the `ratings` table.
  factory Rating.fromMap(Map<String, dynamic> map) => Rating(
        ratingId: map['rating_id'] as String,
        userId: map['user_id'] as String,
        driverId: map['driver_id'] as String,
        rideId: map['ride_id'] as String,
        ratingToUser: (map['rating_to_user'] as num?)?.toInt(),
        ratingToDriver: (map['rating_to_driver'] as num?)?.toInt(),
        createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'] as String) : null,
      );
}