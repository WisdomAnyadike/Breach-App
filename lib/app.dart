import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_breach_app/core/routes/app_router.dart';

class App extends ConsumerWidget {
  const App({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Builder(
      builder: (context) {
        final router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          title: 'Breach',
          routerConfig: router,
          theme: ThemeData.light(),
        );
      },
    );
  }
}
