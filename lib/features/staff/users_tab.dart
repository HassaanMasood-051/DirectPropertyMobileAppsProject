import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'staff_service.dart';
import 'staff_ui.dart';

class UsersTab extends StatefulWidget {
  const UsersTab({super.key});

  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> {
  final _svc = StaffService();
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String? _error;
  String _q = '';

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
      final rows = await _svc.users(['customer', 'owner']);
      if (!mounted) return;
      setState(() {
        _users = rows;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent) _error = 'Could not load users.';
      });
    }
  }

  Future<void> _toggle(Map<String, dynamic> u) async {
    final blocked = u['is_blocked'] == true;
    final name = u['full_name'];
    final ok = await confirmDialog(
      context,
      blocked ? 'Unblock user?' : 'Block user?',
      blocked
          ? '$name will be able to use the app again.'
          : '$name will not be able to sign in or post listings.',
      action: blocked ? 'Unblock' : 'Block',
    );
    if (!ok || !mounted) return;

    // Flip the button right away, then confirm with the server.
    setState(() => u['is_blocked'] = !blocked);
    try {
      await _svc.setBlocked(u['id'] as String, !blocked);
      if (mounted) toast(context, blocked ? 'User unblocked' : 'User blocked');
    } catch (_) {
      if (mounted) toast(context, 'Action failed. Please try again.');
    } finally {
      if (mounted) _load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Text('Users',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            decoration: staffField('Search by name or email', Icons.search)
                .copyWith(fillColor: AppColors.surface),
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
    final users = _users.where((u) {
      final s = '${u['full_name']} ${u['email']}'.toLowerCase();
      return _q.isEmpty || s.contains(_q);
    }).toList();
    if (users.isEmpty) {
      return const Center(
          child: Text('No users found',
              style: TextStyle(color: AppColors.textMuted)));
    }
    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () => _load(silent: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: users.length,
        separatorBuilder: (context, i) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final u = users[i];
          final blocked = u['is_blocked'] == true;
          final name = (u['full_name'] as String?) ?? '?';
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.background,
                  child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                      style: const TextStyle(color: AppColors.red)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${u['email']}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                      const SizedBox(height: 4),
                      Text(
                        blocked ? '${u['role']} • BLOCKED' : '${u['role']}',
                        style: TextStyle(
                            fontSize: 12,
                            color:
                                blocked ? AppColors.red : AppColors.textMuted,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(86, 38)),
                  onPressed: () => _toggle(u),
                  child: Text(blocked ? 'Unblock' : 'Block'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}