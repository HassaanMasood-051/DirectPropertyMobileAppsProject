import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../auth/auth_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final name = user?.userMetadata?['full_name'] as String? ?? 'User';
    final role = user?.userMetadata?['role'] as String? ?? 'customer';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 24),
              const CircleAvatar(
                radius: 48,
                backgroundColor: AppColors.surface,
                child: Icon(Icons.person, size: 54, color: AppColors.red),
              ),
              const SizedBox(height: 16),
              Text(name,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(user?.email ?? '',
                  style: const TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 10),
              Chip(
                label: Text(role == 'owner' ? 'Property Owner' : 'Buyer / Tenant'),
                backgroundColor: AppColors.surface,
              ),
              const Spacer(),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Log Out'),
                onPressed: () async {
                  await AuthService().signOut();
                  if (context.mounted) context.go('/welcome');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}