import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/env.dart';
import 'dart:async';

class StaffService {
  final _c = Supabase.instance.client;
    static const _select =
      '*, property_images(url, position), profiles!properties_owner_id_fkey(full_name)';

  Future<String?> myRole() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return null;
    final row =
        await _c.from('profiles').select('role').eq('id', uid).maybeSingle();
    return row?['role'] as String?;
  }

  Future<Map<String, dynamic>> stats() async {
    final r = await _c.rpc('admin_stats');
    return Map<String, dynamic>.from(r as Map);
  }

  Future<List<Map<String, dynamic>>> listings(String status) async {
    final rows = await _c
        .from('properties')
        .select(_select)
        .eq('status', status)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> setStatus(String id, String status, {String? reason}) async {
    final rows = await _c
        .from('properties')
        .update({
          'status': status,
          'rejection_reason': status == 'rejected' ? reason : null,
        })
        .eq('id', id)
        .select();
    if (rows.isEmpty) throw Exception('Not allowed');
  }

  Future<List<Map<String, dynamic>>> users(List<String> roles) async {
    final rows = await _c.rpc('staff_list_users', params: {'roles': roles});
    return List<Map<String, dynamic>>.from(rows as List);
  }

  Future<void> setBlocked(String userId, bool blocked) =>
      _c.rpc('set_user_blocked', params: {'target': userId, 'blocked': blocked});

  Future<void> removeManager(String userId) =>
      _c.rpc('remove_manager', params: {'target': userId});

/// Returns null on success, or an error message.
/// Uses a temporary second connection so the admin stays logged in.
Future<String?> createManager({
  required String name,
  required String email,
  required String password,
}) async {
  SupabaseClient? temp;
  try {
    temp = SupabaseClient(
      Env.supabaseUrl,
      Env.supabaseKey,
      authOptions:
          const AuthClientOptions(authFlowType: AuthFlowType.implicit),
    );
    final res = await temp.auth
        .signUp(
          email: email,
          password: password,
          data: {'full_name': name, 'role': 'customer'},
        )
        .timeout(const Duration(seconds: 20));
    final user = res.user;
    if (user == null || (user.identities?.isEmpty ?? false)) {
      return 'This email is already registered.';
    }
    await _c.rpc('make_manager', params: {'target': user.id});
    return null;
  } on TimeoutException {
    return 'Timed out. Check Supabase > Authentication > Users. The account may already exist.';
  } on AuthException catch (e) {
    return e.message;
  } on PostgrestException catch (e) {
    return e.message;
  } catch (e) {
    return 'Error: $e';
  } finally {
    try {
      await temp?.dispose();
    } catch (_) {}
  }
}}