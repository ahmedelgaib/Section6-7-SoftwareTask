import 'package:go_router/go_router.dart';

import '../pages/fav_page.dart';
import '../pages/home_page.dart';
import '../pages/login_page.dart';
import '../services/auth_service.dart';

final router = GoRouter(
  initialLocation: "/home",
  redirect: (context, state) {
    final loggedIn = AuthService.isLoggedIn;
    final isLoginRoute = state.matchedLocation == "/login";

    if (!loggedIn && !isLoginRoute) {
      return "/login";
    }
    if (loggedIn && isLoginRoute) {
      return "/home";
    }
    return null;
  },
  routes: [
    GoRoute(
      path: "/login",
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: "/home",
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: "/fav",
      builder: (context, state) => const FavPage(),
    ),
  ],
);
