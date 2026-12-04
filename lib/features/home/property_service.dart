import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'property.dart';

class PropertyService {
  final _c = Supabase.instance.client;
  static const _select = '*, property_images(url, position)';

  /// Bumps whenever favorites change, so other screens can refresh.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  String get _uid => _c.auth.currentUser!.id;

  Future<List<Property>> approved() async {
    final rows = await _c
        .from('properties')
        .select(_select)
        .eq('status', 'approved')
        .order('created_at', ascending: false);
    return rows.map((r) => Property.fromMap(r)).toList();
  }

  Future<Property> byId(String id) async {
    final row = await _c.from('properties').select(_select).eq('id', id).single();
    return Property.fromMap(row);
  }

  Future<String> ownerName(String ownerId) async {
    final row = await _c
        .from('profiles')
        .select('full_name')
        .eq('id', ownerId)
        .maybeSingle();
    return (row?['full_name'] as String?) ?? 'Owner';
  }

  Future<Set<String>> favoriteIds() async {
    final rows =
        await _c.from('favorites').select('property_id').eq('user_id', _uid);
    return rows.map((r) => r['property_id'] as String).toSet();
  }

  Future<List<Property>> favorites() async {
    final rows = await _c
        .from('favorites')
        .select('properties($_select)')
        .eq('user_id', _uid)
        .order('created_at', ascending: false);
    return rows
        .where((r) => r['properties'] != null)
        .map((r) => Property.fromMap(r['properties'] as Map<String, dynamic>))
        .toList();
  }

  Future<void> setFavorite(String propertyId, bool on) async {
    if (on) {
      await _c
          .from('favorites')
          .upsert({'user_id': _uid, 'property_id': propertyId});
    } else {
      await _c
          .from('favorites')
          .delete()
          .eq('user_id', _uid)
          .eq('property_id', propertyId);
    }
    changes.value++;
  }
}