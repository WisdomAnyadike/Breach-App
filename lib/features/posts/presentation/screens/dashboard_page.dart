import 'package:flutter/material.dart';
import 'package:my_breach_app/core/widgets/core_bottom_nav.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Dashboard (placeholder)')),
           bottomNavigationBar: const CoreBottomNav(),
    );
  }
}
