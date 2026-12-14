import 'package:supabase_flutter/supabase_flutter.dart';

class MyListingsService {
  final _c = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> mine() async {
    final rows = await _c
        .from('properties')
        .select('*, property_images(url, position)')
        .eq('owner_id', _c.auth.currentUser!.id)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> archive(String id) => _set(id, 'archived');

  /// Archived -> pending (staff must approve it again)
  Future<void> resubmit(String id) => _set(id, 'pending');

  Future<void> _set(String id, String status) async {
    await _c.rpc('set_my_listing_status',
        params: {'pid': id, 'new_status': status});
  }
}