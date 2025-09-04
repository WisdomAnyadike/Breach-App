import 'package:flutter/material.dart';
import 'package:my_breach_app/core/widgets/core_bottom_nav.dart';

class PublicationsPage extends StatelessWidget {
  const PublicationsPage({Key? key}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Publications (placeholder)')),
           bottomNavigationBar: const CoreBottomNav(),
    );
  }
}
