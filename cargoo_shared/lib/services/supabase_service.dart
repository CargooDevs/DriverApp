import 'package:supabase_flutter/supabase_flutter.dart';

/// One place to start Supabase and reach the client.
///
/// Call [init] once in `main()` before `runApp`. Everything else in the shared
/// package (CargoApi, RideApi, AuthApi...) uses [client].
class SupabaseService {
  /// Connects the app to your Supabase project. Call it once at startup.
  static Future<void> init({required String url, required String publishableKey}) async {
    await Supabase.initialize(url: url, publishableKey: publishableKey);
  }

  /// The shared Supabase client. Only valid after [init] has completed.
  static SupabaseClient get client => Supabase.instance.client;

  /// The signed-in Auth user, or null when nobody is signed in.
  static User? get currentUser => client.auth.currentUser;

  /// The signed-in user's id (same value as `auth.uid()` in the database),
  /// or null when nobody is signed in.
  static String? get uid => client.auth.currentUser?.id;

  /// Emits whenever the user signs in, signs out or the session refreshes.
  /// Use it to switch between the login and home screens.
  static Stream<AuthState> get authChanges => client.auth.onAuthStateChange;
}