// lib/core/splash/splash_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';

/// Splash page: always shown at app start. Loads stored token then navigates to /welcome.
/// GoRouter's redirect will forward logged-in users from /welcome -> /home automatically.
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({Key? key}) : super(key: key);

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();

    // Defer async work until after initState
    Future.microtask(() async {
      // Load token from storage into authProvider state
      try {
        await ref.read(authProvider.notifier).loadFromStorage();
      } catch (_) {
        // ignore errors in loadFromStorage - provider handles them
      }

      // After checking stored token, go to the welcome screen.
      if (!mounted) return;
      // Use GoRouter so navigation cooperates with MaterialApp.router
      context.go('/welcome');
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
