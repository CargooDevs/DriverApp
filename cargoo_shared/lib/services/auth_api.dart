import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/core_models.dart';
import '../models/driver.dart';
import 'supabase_service.dart';

/// Sign-up, sign-in and profile lookup for both apps.
///
/// Supabase Auth keeps the email and password. The app also needs a profile
/// row (`users` for customers, `drivers` for drivers) whose id equals the Auth
/// user's id, because the row-level-security policies compare that id with
/// `auth.uid()`.
///
/// Important: in the Supabase dashboard, "Confirm email" (Authentication ->
/// Providers -> Email) must be OFF while developing. When it is on, sign-up
/// returns no session, so the profile insert would be rejected.
class AuthApi {
  final SupabaseClient _client;

  AuthApi({SupabaseClient? client}) : _client = client ?? SupabaseService.client;

  /// Creates a customer account: an Auth user plus a `users` profile row.
  ///
  /// If the Auth account is created but the profile insert fails (for example
  /// the phone number is already used), the Auth account still exists. Fix the
  /// data and call [createPassengerProfile] again instead of signing up again.
  Future<AppUser> signUpPassenger({
    required String name,
    required String surname,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await _client.auth.signUp(email: email.trim(), password: password);
    if (response.session == null) {
      throw StateError(
        'Conta criada, mas a sessão não foi iniciada. Confirme o email ou '
        'desative "Confirm email" no Supabase durante o desenvolvimento.',
      );
    }
    return createPassengerProfile(name: name, surname: surname, phone: phone);
  }

  /// Creates the `users` row for the currently signed-in Auth user.
  /// The row's id and email come from the Auth session, so they always match.
  Future<AppUser> createPassengerProfile({
    required String name,
    required String surname,
    required String phone,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('É necessário iniciar sessão para criar o perfil.');
    }
    try {
      final row = await _client
          .from('users')
          .insert(AppUser(
            userId: user.id,
            name: name.trim(),
            surname: surname.trim(),
            email: user.email ?? '',
            phone: phone.trim(),
          ).toInsertMap())
          .select()
          .single();
      return AppUser.fromMap(row);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw StateError('Este email ou telefone já está registado.');
      }
      rethrow;
    }
  }

  /// Creates a driver account: an Auth user plus a `drivers` profile row.
  ///
  /// The new driver starts as `pending` and cannot see jobs or send offers
  /// until an admin sets the status to `active`. Same retry advice as
  /// [signUpPassenger]: if only the profile insert fails, call
  /// [createDriverProfile] again.
  Future<Driver> signUpDriver({
    required String fullName,
    required String email,
    required String phone,
    required String licenseNumber,
    required String password,
  }) async {
    final response = await _client.auth.signUp(email: email.trim(), password: password);
    if (response.session == null) {
      throw StateError(
        'Conta criada, mas a sessão não foi iniciada. Confirme o email ou '
        'desative "Confirm email" no Supabase durante o desenvolvimento.',
      );
    }
    return createDriverProfile(
      fullName: fullName,
      phone: phone,
      licenseNumber: licenseNumber,
    );
  }

  /// Creates the `drivers` row for the currently signed-in Auth user.
  /// Status, rating and cash balance are fixed by the database rules
  /// (`pending`, 5.0, 0): the app cannot choose them.
  Future<Driver> createDriverProfile({
    required String fullName,
    required String phone,
    required String licenseNumber,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('É necessário iniciar sessão para criar o perfil.');
    }
    try {
      final row = await _client
          .from('drivers')
          .insert({
            'driver_id': user.id,
            'full_name': fullName.trim(),
            'email': user.email ?? '',
            'phone': phone.trim(),
            'license_number': licenseNumber.trim(),
          })
          .select()
          .single();
      return Driver.fromMap(row);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw StateError('Este email, telefone ou carta de condução já está registado.');
      }
      rethrow;
    }
  }

  /// Signs in with email and password.
  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email.trim(), password: password);
  }

  /// Signs the current user out.
  Future<void> signOut() => _client.auth.signOut();

  /// The signed-in customer's profile, or null when they have no `users` row
  /// (for example when they are a driver, or sign-up did not finish).
  Future<AppUser?> fetchPassengerProfile() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _client.from('users').select().eq('user_id', uid).maybeSingle();
    return row == null ? null : AppUser.fromMap(row);
  }

  /// The signed-in driver's profile, or null when they have no `drivers` row.
  Future<Driver?> fetchDriverProfile() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _client.from('drivers').select().eq('driver_id', uid).maybeSingle();
    return row == null ? null : Driver.fromMap(row);
  }
}