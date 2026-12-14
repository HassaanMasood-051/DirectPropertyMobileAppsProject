import 'package:supabase_flutter/supabase_flutter.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

/// -> "Tue, 16 Dec • 4:00 PM"
String visitTime(DateTime t) {
  final l = t.toLocal();
  final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
  final m = l.minute.toString().padLeft(2, '0');
  final ap = l.hour >= 12 ? 'PM' : 'AM';
  return '${_days[l.weekday - 1]}, ${l.day} ${_months[l.month - 1]} • $h:$m $ap';
}

class VisitService {
  final _c = Supabase.instance.client;

  String get myId => _c.auth.currentUser!.id;

  Future<List<Map<String, dynamic>>> mine() async {
    final rows = await _c.rpc('my_visits');
    return List<Map<String, dynamic>>.from(rows as List);
  }

  Future<void> request(String propertyId, DateTime when, String? note) async {
    await _c.rpc('request_visit', params: {
      'prop': propertyId,
      'when_at': when.toUtc().toIso8601String(),
      'note': note,
    });
  }

  /// act: 'accept', 'decline', 'reschedule' or 'cancel'
  Future<void> respond(String id, String act, {DateTime? newAt}) async {
    await _c.rpc('respond_visit', params: {
      'vid': id,
      'act': act,
      'new_at': newAt?.toUtc().toIso8601String(),
    });
  }
}