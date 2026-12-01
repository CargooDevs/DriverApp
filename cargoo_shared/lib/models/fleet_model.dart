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