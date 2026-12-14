import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _c = Supabase.instance.client;
  String _name = '';
  String _role = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final row = await _c
          .from('profiles')
          .select('full_name, role')
          .eq('id', _c.auth.currentUser!.id)
          .single();
      if (!mounted) return;
      setState(() {
        _name = (row['full_name'] as String?) ?? '';
        _role = (row['role'] as String?) ?? '';
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    await _c.auth.signOut();
    if (!mounted) return;
    context.go('/welcome');
  }

  Widget _tile(IconData icon, String text, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Icon(icon, color: AppColors.red),
              const SizedBox(width: 14),
              Expanded(
                  child: Text(text,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600))),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = _c.auth.currentUser?.email ?? '';
    final roleLabel =
        _role.isEmpty ? '' : _role[0].toUpperCase() + _role.substring(1);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.red))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.surface,
                    child: Text(
                      _name.isEmpty ? '?' : _name[0].toUpperCase(),
                      style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: AppColors.red),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(_name,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(email,
                      style: const TextStyle(color: AppColors.textMuted)),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.red)),
                    child: Text(roleLabel,
                        style: const TextStyle(
                            color: AppColors.red,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 28),
                if (_role == 'owner')
                  _tile(Icons.home_work_outlined, 'My Listings',
                      () => context.push('/my-listings')),
                _tile(Icons.event_outlined, 'My Visits',
                    () => context.push('/visits')),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50)),
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Log Out'),
                ),
              ],
            ),
    );
  }
}