import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';

class GateScreen extends StatefulWidget {
  const GateScreen({super.key});

  @override
  State<GateScreen> createState() => _GateScreenState();
}

class _GateScreenState extends State<GateScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // Wait until the first frame is drawn before using the context.
    WidgetsBinding.instance.addPostFrameCallback((_) => _route());
  }

  Future<void> _route() async {
    if (!mounted) return;
    setState(() => _failed = false);

    final client = Supabase.instance.client;
    final messenger = ScaffoldMessenger.of(context);
    final uid = client.auth.currentUser?.id;
    if (uid == null) {
      context.go('/welcome');
      return;
    }
    try {
      final row = await client
          .from('profiles')
          .select('role, is_blocked')
          .eq('id', uid)
          .maybeSingle();
      if (!mounted) return;

      if (row == null || row['is_blocked'] == true) {
        await client.auth.signOut();
        if (!mounted) return;
        context.go('/welcome');
        messenger.showSnackBar(const SnackBar(
            content: Text('This account is blocked. Contact support.')));
        return;
      }
      final role = row['role'] as String;
      context.go(role == 'admin' || role == 'manager' ? '/staff' : '/home');
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _failed
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not connect.',
                      style: TextStyle(color: AppColors.textMuted)),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(140, 44)),
                    onPressed: _route,
                    child: const Text('Retry'),
                  ),
                ],
              )
            : const CircularProgressIndicator(color: AppColors.red),
      ),
    );
  }
}