import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme.dart';
import 'features/auth/gate_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/signup_screen.dart';
import 'features/auth/welcome_screen.dart';
import 'features/favorites/favorites_screen.dart';
import 'features/home/home_screen.dart';
import 'features/home/property_details_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/properties/add_property_screen.dart';
import 'features/shell/main_shell.dart';
import 'features/splash/splash_screen.dart';
import 'features/staff/staff_home_screen.dart';

class _ComingSoon extends StatelessWidget {
  final String title;
  const _ComingSoon(this.title);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text('$title coming soon',
            style: const TextStyle(color: AppColors.textMuted)),
      ),
    );
  }
}

final appRouter = GoRouter(
  initialLocation: '/splash',
  redirect: (context, state) {
    final loggedIn = Supabase.instance.client.auth.currentSession != null;
    final loc = state.matchedLocation;
    final isAuthPage =
        loc == '/welcome' || loc == '/login' || loc == '/signup';

    if (loc == '/splash') return null;
    if (loggedIn && isAuthPage) return '/gate';
    if (!loggedIn && !isAuthPage) return '/welcome';
    return null;
  },
  routes: [
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    GoRoute(
        path: '/welcome', builder: (context, state) => const WelcomeScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/signup', builder: (context, state) => const SignUpScreen()),
    GoRoute(path: '/gate', builder: (context, state) => const GateScreen()),
    GoRoute(
        path: '/staff', builder: (context, state) => const StaffHomeScreen()),
    GoRoute(
        path: '/add-property',
        builder: (context, state) => const AddPropertyScreen()),
    GoRoute(
      path: '/property/:id',
      builder: (context, state) =>
          PropertyDetailsScreen(propertyId: state.pathParameters['id']!),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => MainShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/home', builder: (context, state) => const HomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/favorites',
              builder: (context, state) => const FavoritesScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/messages',
              builder: (context, state) => const _ComingSoon('Messages')),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen()),
        ]),
      ],
    ),
  ],
);