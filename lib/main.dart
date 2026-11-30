import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
//Riverpod helps different widgets share data and stay updated when that data changes.
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'core/theme.dart';
import 'router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseKey,
  );

  runApp(const ProviderScope(child: DirectPropertyApp()));
}

class DirectPropertyApp extends StatelessWidget {
  const DirectPropertyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'DirectProperty',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: appRouter,
    );
  }
}