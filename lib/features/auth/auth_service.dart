import 'package:supabase_flutter/supabase_flutter.dart';

// AuthService is a service class that wraps Supabase Authentication.
// It exposes signUp, signIn and signOut. 
// Each returns null on success or an error message on failure, so the UI screens can simply show the error or navigate to Home.
// The screens depend on it, but it doesn't know anything about the UI.

class AuthService {
  final _client = Supabase.instance.client;
  //_client is the phone line to Supabase. 
  // Supabase.instance.client is the connection that main.dart set up at startup with your URL and key.
  // Every action below uses this line.

  /// Returns null on success, or an error message.
  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
    required String role, // 'customer' or 'owner'
  }) async {
    try {
      await _client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName, 'role': role},
      );
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Check your internet and try again.';
    }
  }

  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Check your internet and try again.';
    }
  }

  Future<void> signOut() => _client.auth.signOut();
}