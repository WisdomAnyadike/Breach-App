import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_breach_app/core/network/websocket_service.dart';
import 'package:my_breach_app/features/auth/presentation/screens/welcome_page.dart';
import 'package:my_breach_app/features/onboarding/presentation/screens/onboarding_page.dart';
import 'package:my_breach_app/features/posts/presentation/screens/_streams_panel.dart';
import 'package:my_breach_app/features/posts/presentation/screens/dashboard_page.dart';
import 'package:my_breach_app/features/posts/presentation/screens/home_page.dart';
import 'package:my_breach_app/features/posts/presentation/screens/post_detail_page.dart';
import 'package:my_breach_app/features/posts/presentation/screens/publications_page.dart';
import 'package:my_breach_app/features/posts/presentation/screens/write_page.dart';
import 'package:my_breach_app/features/splash/splash_page.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_page.dart';
import '../../features/auth/presentation/screens/register_page.dart';


final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',

    routes: <GoRoute>[
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: '/welcome',
        name: 'welcome',
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      // inside routes list
      GoRoute(
          path: '/home',
          name: 'home',
          builder: (_, __) => const HomePage(),
          routes: [
            GoRoute(
                path: 'post/:id',
                name: 'postDetail',
                builder: (ctx, state) =>
                    PostDetailPage(postId: state.params['id']!)),
          ]),
      GoRoute(
          path: '/dashboard',
          name: 'dashboard',
          builder: (_, __) => const DashboardPage()),
      GoRoute(
          path: '/publications',
          name: 'publications',
          builder: (_, __) => const PublicationsPage()),
      GoRoute(
          path: '/write', name: 'write', builder: (_, __) => const WritePage()),
      GoRoute(
        path: '/streams',
        name: 'streams',
        builder: (context, state) {
          return Consumer(
            builder: (context, ref, _) {
              final ws = ref.read(websocketServiceProvider);
              return StreamsPanel(ws: ws);
            },
          );
        },
      ),
    ],


    redirect: (BuildContext context, GoRouterState state) {
      final auth = ref.read(authProvider);
      final loggedIn = auth.isAuthenticated;

      final goingTo = state.subloc;

    
      const publicPages = {
        '/splash',
        '/welcome',
        '/login',
        '/register',
      };

      final isProtected = goingTo == '/onboarding' ||
          goingTo == '/home' ||
          goingTo.startsWith('/home/post');

   
      if (!loggedIn && isProtected) {
        return '/login';
      }

   
      if (loggedIn && publicPages.contains(goingTo)) {
        return '/home';
      }

   
      return null;
    },


    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text(state.error.toString())),
    ),
  );
});
