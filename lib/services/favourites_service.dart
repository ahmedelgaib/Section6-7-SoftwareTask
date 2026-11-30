import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

/// Persists each user's favourite anime IDs in [SharedPreferences].
class FavouritesService {
  FavouritesService._();

  static String? get _userKey {
    final user = AuthService.currentUser;
    if (user == null || user.isEmpty) return null;
    return "favourites_$user";
  }

  /// Returns all favourite anime IDs for the currently logged-in user.
  static Future<List<String>> getFavouriteIds() async {
    final key = _userKey;
    if (key == null) return const [];
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? const [];
  }

  /// Toggles [animeId] in the current user's favourites.
  /// Returns `true` if the anime is now in favourites, `false` if removed.
  static Future<bool> toggleFavourite(String animeId) async {
    final key = _userKey;
    if (key == null) return false;
    final prefs = await SharedPreferences.getInstance();
    final ids = List<String>.from(prefs.getStringList(key) ?? const []);

    final bool isNowFav;
    if (ids.contains(animeId)) {
      ids.remove(animeId);
      isNowFav = false;
    } else {
      ids.add(animeId);
      isNowFav = true;
    }

    await prefs.setStringList(key, ids);
    return isNowFav;
  }

  /// Removes [animeId] from the current user's favourites.
  static Future<void> removeFavourite(String animeId) async {
    final key = _userKey;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    final ids = List<String>.from(prefs.getStringList(key) ?? const []);
    ids.remove(animeId);
    await prefs.setStringList(key, ids);
  }
}
