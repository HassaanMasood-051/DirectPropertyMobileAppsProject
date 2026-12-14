import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../home/property.dart';
import 'my_listings_service.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  final _svc = MyListingsService();
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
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
        if (!silent) _error = 'Could not load your listings.';
      });
    }
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      _toast(done);
    } on PostgrestException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('Action failed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    await _load(silent: true);
  }

  Future<void> _archive(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Archive listing?'),
        content: const Text(
            'It will be hidden from customers. You can send it for approval again later.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Archive')),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => _svc.archive(id), 'Listing archived');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Listings')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.red,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/add-property');
          if (mounted) _load(silent: true);
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Property'),
      ),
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
        child: Text('You have not listed anything yet.',
            style: TextStyle(color: AppColors.textMuted)),
      );
    }
    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () => _load(silent: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        itemCount: _rows.length,
        separatorBuilder: (context, i) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _card(_rows[i]),
      ),
    );
  }

  Widget _card(Map<String, dynamic> row) {
    final p = Property.fromMap(row);
    final reason = row['rejection_reason'] as String?;

    Color color;
    String label;
    switch (p.status) {
      case 'approved':
        color = AppColors.green;
        label = 'Live';
        break;
      case 'pending':
        color = Colors.orange;
        label = 'Waiting for approval';
        break;
      case 'rejected':
        color = AppColors.red;
        label = 'Rejected';
        break;
      default:
        color = AppColors.textMuted;
        label = 'Archived';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColors.surface, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 88,
                  height: 88,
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
                    Text('${p.typeLabel} • ${p.listingLabel}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    Text(p.priceLabel,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.red)),
                    const SizedBox(height: 4),
                    Text(label,
                        style: TextStyle(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
          if (p.status == 'rejected' && reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Reason: $reason',
                style: const TextStyle(fontSize: 12, color: Colors.orange)),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(40)),
                  onPressed: () => context.push('/property/${p.id}'),
                  child: const Text('View'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: p.status == 'archived'
                    ? FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(40)),
                        onPressed: _busy
                            ? null
                            : () => _run(() => _svc.resubmit(p.id),
                                'Sent for approval'),
                        child: const Text('Send for approval'),
                      )
                    : OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(40)),
                        onPressed: _busy ? null : () => _archive(p.id),
                        child: const Text('Archive'),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}