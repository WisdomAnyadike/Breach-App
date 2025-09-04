import 'package:flutter/material.dart';

typedef NavCallback = void Function(String path);
typedef LogoutCallback = Future<void> Function();

class LeftNav extends StatelessWidget {
  final NavCallback onNavigate;
  final LogoutCallback onLogout;

  const LeftNav({Key? key, required this.onNavigate, required this.onLogout})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 25),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Image.asset('assets/images/logo_small.png',
                  height: 24, fit: BoxFit.contain),
            ),
            const SizedBox(height: 35),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: ElevatedButton.icon(
                onPressed: () => onNavigate('/write'),
                icon: const Icon(
                  Icons.edit,
                  color: Colors.white,
                ),
                label: const Text(
                  'Start writing',
                  style: TextStyle(color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B2BFF),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12)),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: _navItem(context,
                    icon: Icons.home, label: 'Home', path: '/home')),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: TextButton.icon(
                onPressed: () async {
                  await onLogout();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItem(BuildContext context,
      {required IconData icon, required String label, required String path}) {
    return ListTile(
      leading: Icon(icon, color: Colors.black54),
      title: Text(label),
      onTap: () => onNavigate(path),
    );
  }
}
