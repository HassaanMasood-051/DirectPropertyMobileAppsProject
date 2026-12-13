import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'staff_service.dart';

class OverviewTab extends StatefulWidget {
  const OverviewTab({super.key});

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  final _svc = StaffService();
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _svc.stats();
  }

  Future<void> _reload() async {
    setState(() => _future = _svc.stats());
    try {
      await _future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(
              child: CircularProgressIndicator(color: AppColors.red));
        }
        if (snap.hasError || snap.data == null) {
          return Center(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(140, 44)),
              onPressed: _reload,
              child: const Text('Could not load. Retry'),
            ),
          );
        }
        final m = snap.data!;
        int n(String k) => (m[k] as num?)?.toInt() ?? 0;

        return RefreshIndicator(
          color: AppColors.red,
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Listings',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _grid([
                _Stat('Pending review', n('pending'), Colors.orange),
                _Stat('Approved', n('approved'), AppColors.green),
                _Stat('Rejected', n('rejected'), AppColors.red),
                _Stat('Total', n('total'), Colors.blueGrey),
              ]),
              const SizedBox(height: 24),
              const Text('People',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _grid([
                _Stat('Customers', n('customers'), Colors.blue),
                _Stat('Owners', n('owners'), Colors.purple),
                _Stat('Managers', n('managers'), Colors.teal),
                _Stat('Blocked', n('blocked'), AppColors.red),
              ]),
            ],
          ),
        );
      },
    );
  }

  Widget _grid(List<_Stat> stats) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.6,
        children: stats.map(_card).toList(),
      );

  Widget _card(_Stat s) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border(left: BorderSide(color: s.color, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${s.value}',
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            Text(s.label, style: const TextStyle(color: AppColors.textMuted)),
          ],
        ),
      );
}

class _Stat {
  final String label;
  final int value;
  final Color color;
  const _Stat(this.label, this.value, this.color);
}