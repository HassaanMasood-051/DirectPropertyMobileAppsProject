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
  late Future<List<Map<String, dynamic>>> _future;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _future = _svc.users(['customer', 'owner']);
  }

  void _reload() =>
      setState(() => _future = _svc.users(['customer', 'owner']));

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
    if (!ok) return;
    try {
      await _svc.setBlocked(u['id'] as String, !blocked);
      if (!mounted) return;
      toast(context, blocked ? 'User unblocked' : 'User blocked');
      _reload();
    } catch (_) {
      if (mounted) toast(context, 'Action failed. Please try again.');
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
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(
                    child: CircularProgressIndicator(color: AppColors.red));
              }
              if (snap.hasError) {
                return Center(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(140, 44)),
                    onPressed: _reload,
                    child: const Text('Could not load. Retry'),
                  ),
                );
              }
              final users = snap.data!.where((u) {
                final s =
                    '${u['full_name']} ${u['email']}'.toLowerCase();
                return _q.isEmpty || s.contains(_q);
              }).toList();
              if (users.isEmpty) {
                return const Center(
                    child: Text('No users found',
                        style: TextStyle(color: AppColors.textMuted)));
              }
              return ListView.separated(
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
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text('${u['email']}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted)),
                              const SizedBox(height: 4),
                              Text(
                                blocked
                                    ? '${u['role']} • BLOCKED'
                                    : '${u['role']}',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: blocked
                                        ? AppColors.red
                                        : AppColors.textMuted,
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
              );
            },
          ),
        ),
      ],
    );
  }
}