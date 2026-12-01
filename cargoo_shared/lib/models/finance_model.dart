// ---------------------------------------------------------------------------
// Money-related models.
//
// NOTE: `payments`, `driver_cash_ledger`, `cash_ledger_pay` and `payouts` have
// row-level security enabled but NO policies, so the apps cannot read or write
// them. Payments are created by server-side code (service role / database
// functions). These models are ready for when you expose that data.
// ---------------------------------------------------------------------------

/// A payment record. Maps to the `payments` table.
class PaymentModel {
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

  const PaymentModel({
    required this.paymentId,
    required this.amount,
    this.method = 'cash',
    this.receivedByPlatform = false,
    this.type = 'ride',
    this.date,
  });

  /// Builds a [PaymentModel] from a row of the `payments` table.
  factory PaymentModel.fromMap(Map<String, dynamic> map) => PaymentModel(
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
