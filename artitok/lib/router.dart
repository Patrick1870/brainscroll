import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'features/auth/sign_in_page.dart';
import 'features/feed/feed_page.dart';
import 'features/profile/profile_page.dart';

GoRouter createRouter() {
  final supabase = Supabase.instance.client;

  return GoRouter(
    initialLocation: '/feed',
    refreshListenable: GoRouterAuthRefreshStream(supabase.auth.onAuthStateChange),
    redirect: (context, state) {
      final isLoggedIn = supabase.auth.currentSession != null;
      final loggingIn = state.matchedLocation == '/sign-in';
      if (!isLoggedIn) {
        return loggingIn ? null : '/sign-in';
      }
      if (loggingIn) return '/feed';
      return null;
    },
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInPage(),
      ),
      GoRoute(
        path: '/feed',
        builder: (context, state) => const FeedPage(),
      ),
      GoRoute(
        path: '/profile/:id',
        builder: (context, state) => ProfilePage(userId: state.pathParameters['id']!),
      ),
    ],
  );
}

class GoRouterAuthRefreshStream extends ChangeNotifier {
  GoRouterAuthRefreshStream(Stream<AuthState> stream) {
    notifyListeners();
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<AuthState> _sub;
  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}