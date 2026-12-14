import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../home/property.dart';
import 'staff_service.dart';
import 'staff_ui.dart';

class ListingsTab extends StatefulWidget {
  const ListingsTab({super.key});

  @override
  State<ListingsTab> createState() => _ListingsTabState();
}

class _ListingsTabState extends State<ListingsTab> {
  static const _statuses = ['pending', 'approved', 'rejected'];
  final _svc = StaffService();
  String _status = 'pending';
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    final requested = _status;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final rows = await _svc.listings(requested);
      if (!mounted || requested != _status) return;
      setState(() {
        _rows = rows;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted || requested != _status) return;
      setState(() {
        _loading = false;
        if (!silent) _error = 'Could not load listings.';
      });
    }
  }

  void _pick(String s) {
    if (s == _status) return;
    setState(() {
      _status = s;
      _rows = [];
    });
    _load();
  }

  Future<void> _change(String id, String status, {String? reason}) async {
    // Update the screen right away, then confirm with the server.
    setState(() => _rows.removeWhere((r) => r['id'] == id));
    try {
      await _svc.setStatus(id, status, reason: reason);
      if (mounted) {
        toast(context,
            status == 'approved' ? 'Listing approved' : 'Listing rejected');
      }
    } catch (_) {
      if (mounted) toast(context, 'Action failed. Please try again.');
    } finally {
      if (mounted) _load(silent: true);
    }
  }

  Future<void> _reject(String id) async {
    final reason = await showDialog<String>(
        context: context, builder: (_) => const _ReasonDialog());
    if (reason == null) return;
    await _change(id, 'rejected', reason: reason);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Text('Review Listings',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _statuses.length,
            separatorBuilder: (context, i) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final s = _statuses[i];
              final selected = s == _status;
              return GestureDetector(
                onTap: () => _pick(s),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.red : AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(s[0].toUpperCase() + s.substring(1),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Expanded(child: _body()),
      ],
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
      return Center(
          child: Text('No $_status listings',
              style: const TextStyle(color: AppColors.textMuted)));
    }
    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () => _load(silent: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: _rows.length,
        separatorBuilder: (context, i) => const SizedBox(height: 14),
        itemBuilder: (context, i) => _card(_rows[i]),
      ),
    );
  }

  Widget _card(Map<String, dynamic> row) {
    final p = Property.fromMap(row);
    final owner = (row['profiles'] as Map?)?['full_name'] ?? 'Unknown';
    final reason = row['rejection_reason'] as String?;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => context.push('/property/${p.id}'),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 92,
                    height: 92,
                    child: p.images.isEmpty
                        ? Image.asset('assets/images/house.png',
                            fit: BoxFit.cover)
                        : Image.network(p.images.first,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) =>
                                const ColoredBox(color: AppColors.background)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(p.location,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(height: 2),
                      Text('${p.typeLabel} • ${p.listingLabel}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(height: 4),
                      Text(p.priceLabel,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.red)),
                      Text('By $owner',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Reason: $reason',
                style: const TextStyle(fontSize: 12, color: Colors.orange)),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (p.status != 'approved')
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(42),
                        backgroundColor: AppColors.green),
                    onPressed: () => _change(p.id, 'approved'),
                    child: const Text('Approve'),
                  ),
                ),
              if (p.status == 'pending') const SizedBox(width: 10),
              if (p.status != 'rejected')
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(42)),
                    onPressed: () => _reject(p.id),
                    child: Text(p.status == 'approved' ? 'Take down' : 'Reject'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Reject listing'),
      content: TextField(
        controller: _c,
        maxLines: 3,
        decoration: staffField('Reason (owner will see it)', Icons.notes),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            _c.text.trim().isEmpty
                ? 'Does not meet our listing guidelines.'
                : _c.text.trim(),
          ),
          child: const Text('Reject'),
        ),
      ],
    );
  }
}