import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/auth_service.dart';

/// Shared navigation drawer for moving between Home, Favourites, and Logout.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  Future<void> _handleLogout(BuildContext context) async {
    await AuthService.logout();
    if (!context.mounted) return;
    context.go("/login");
  }

  @override
  Widget build(BuildContext context) {
    final username = AuthService.currentUser ?? "Guest";

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const CircleAvatar(
                  radius: 26,
                  child: Icon(Icons.person, size: 28),
                ),
                const SizedBox(height: 10),
                Text(
                  username,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "MyAnime",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text("Home"),
            onTap: () {
              Navigator.pop(context);
              context.go("/home");
            },
          ),
          ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Text("Favourites"),
            onTap: () {
              Navigator.pop(context);
              context.go("/fav");
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text("Log out"),
            onTap: () => _handleLogout(context),
          ),
        ],
      ),
    );
  }
}
