import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

class CoreBottomNav extends ConsumerWidget {

  final ValueChanged<int>? onTap;

  const CoreBottomNav({Key? key, this.onTap}) : super(key: key);

  static const Color breachPurple = Color(0xFF6B2BFF);

  int _indexForLocation(String loc) {
    if (loc.startsWith('/home')) return 0;
    if (loc.startsWith('/write')) return 1;
    if (loc.startsWith('/streams')) return 2;
    return 0;
  }

  Future<void> _defaultAction(BuildContext context, WidgetRef ref, int idx) async {
    switch (idx) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/write');
        break;
      case 2:
        context.go('/streams');
        break;
      case 3:
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(child: CircularProgressIndicator()),
        );
        try {
          await ref.read(authProvider.notifier).logout();
          if (Navigator.of(context, rootNavigator: true).canPop()) {
            Navigator.of(context, rootNavigator: true).pop();
          }
          context.go('/welcome');
        } catch (err) {
          if (Navigator.of(context, rootNavigator: true).canPop()) {
            Navigator.of(context, rootNavigator: true).pop();
          }
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Logout failed: ${err.toString()}')));
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouter.of(context).location;
    final selectedIndex = _indexForLocation(location);

    return BottomNavigationBar(
      currentIndex: selectedIndex,
      type: BottomNavigationBarType.fixed,
      onTap: (idx) {
        if (onTap != null) {
          onTap!(idx);
        } else {
          _defaultAction(context, ref, idx);
        }
      },
      selectedItemColor: breachPurple,
      unselectedItemColor: Colors.black54,
      showUnselectedLabels: true,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.edit), label: 'Write'),
        BottomNavigationBarItem(icon: Icon(Icons.rss_feed), label: 'Streams'),
        BottomNavigationBarItem(icon: Icon(Icons.logout), label: 'Logout'),
      ],
    );
  }
}
