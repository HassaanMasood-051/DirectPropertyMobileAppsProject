import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import 'visit_flow.dart';
import 'visit_service.dart';

class VisitsScreen extends StatefulWidget {
  const VisitsScreen({super.key});

  @override
  State<VisitsScreen> createState() => _VisitsScreenState();
}

class _VisitsScreenState extends State<VisitsScreen> {
  final _svc = VisitService();
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _isActive(Map<String, dynamic> v) {
    final at = DateTime.parse('${v['proposed_at']}');
    final s = v['status'];
    return (s == 'pending' || s == 'confirmed') && at.isAfter(DateTime.now());
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final rows = await _svc.mine();
      rows.sort((a, b) {
        final ra = _isActive(a) ? 0 : 1;
        final rb = _isActive(b) ? 0 : 1;
        if (ra != rb) return ra - rb;
        final ta = DateTime.parse('${a['proposed_at']}');
        final tb = DateTime.parse('${b['proposed_at']}');
        return ra == 0 ? ta.compareTo(tb) : tb.compareTo(ta);
      });
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent) _error = 'Could not load visits.';
      });
    }
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _act(String id, String act, {DateTime? newAt}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _svc.respond(id, act, newAt: newAt);
      _toast(const {
            'accept': 'Visit confirmed',
            'decline': 'Visit declined',
            'reschedule': 'New time sent',
            'cancel': 'Visit cancelled',
          }[act] ??
          'Done');
    } on PostgrestException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('Action failed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    await _load(silent: true);
  }

  Future<void> _reschedule(String id) async {
    final pick = await pickVisitTime(context,
        title: 'Propose a new time', askNote: false);
    if (pick == null) return;
    await _act(id, 'reschedule', newAt: pick.when);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Visits')),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.red));
    }
    if (_error != null) {
      return Center(
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(140, 44)),
          onPressed: _load,
          child: Text('$_error Retry'),
        ),
      );
    }
    if (_rows.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'No visits yet.\nOpen a chat with an owner and tap the calendar icon.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, height: 1.5),
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () => _load(silent: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        itemCount: _rows.length,
        separatorBuilder: (context, i) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _card(_rows[i]),
      ),
    );
  }

  Widget _card(Map<String, dynamic> v) {
    final id = v['id'] as String;
    final at = DateTime.parse('${v['proposed_at']}').toLocal();
    final past = at.isBefore(DateTime.now());
    final status = v['status'] as String;
    final mineProposal = v['proposed_by'] == _svc.myId;
    final iAmBuyer = v['i_am_buyer'] == true;
    final note = v['note'] as String?;

    String label;
    Color color = AppColors.textMuted;
    final actions = <Widget>[];

    if (status == 'pending' && past) {
      label = 'Expired';
    } else if (status == 'pending' && !mineProposal) {
      label = 'Needs your response';
      color = AppColors.red;
      actions.addAll([
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(40),
                backgroundColor: AppColors.green),
            onPressed: _busy ? null : () => _act(id, 'accept'),
            child: const Text('Accept'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(40)),
            onPressed: _busy ? null : () => _reschedule(id),
            child: const Text('Reschedule'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(40)),
            onPressed: _busy ? null : () => _act(id, 'decline'),
            child: const Text('Decline'),
          ),
        ),
      ]);
    } else if (status == 'pending') {
      label = 'Waiting for reply';
      color = Colors.orange;
      actions.add(Expanded(
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(40)),
          onPressed: _busy ? null : () => _act(id, 'cancel'),
          child: const Text('Cancel request'),
        ),
      ));
    } else if (status == 'confirmed' && !past) {
      label = 'Confirmed ✓';
      color = AppColors.green;
      actions.add(Expanded(
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(40)),
          onPressed: _busy ? null : () => _act(id, 'cancel'),
          child: const Text('Cancel visit'),
        ),
      ));
    } else if (status == 'confirmed') {
      label = 'Completed';
    } else if (status == 'declined') {
      label = 'Declined';
    } else {
      label = 'Cancelled';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => context.push('/property/${v['property_id']}'),
            child: Text('${v['property_title']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 4),
          Text(iAmBuyer ? 'Owner: ${v['other_name']}' : 'Visitor: ${v['other_name']}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.event, size: 18, color: AppColors.red),
              const SizedBox(width: 6),
              Expanded(
                child: Text(visitTime(at),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              Text(label,
                  style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('"$note"',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textMuted)),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(children: actions),
          ],
        ],
      ),
    );
  }
}