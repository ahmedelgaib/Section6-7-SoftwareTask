import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Result returned by [AuthService] login and sign-up operations.
class AuthResult {
  final bool success;
  final String message;

  const AuthResult({required this.success, required this.message});
}

/// Manages local user accounts and the active session in [SharedPreferences].
class AuthService {
  AuthService._();

  static const String _usersKey = "users_map";
  static const String _currentUserKey = "current_user";

  static late SharedPreferences _prefs;
  static String? _currentUser;

  /// Must be called once in `main()` before `runApp()`.
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs.getString(_currentUserKey);
    _currentUser = (saved != null && saved.isNotEmpty) ? saved : null;
  }

  static String? get currentUser => _currentUser;
  static bool get isLoggedIn => _currentUser != null;

  static Map<String, String> _readUsers() {
    final raw = _prefs.getString(_usersKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
      }
    } catch (_) {
      // Corrupted stored map falls back to empty.
    }
    return {};
  }

  /// Creates a new local account and signs the user in.
  static Future<AuthResult> signUp(String username, String password) async {
    final normalized = username.trim();
    final users = _readUsers();

    if (users.containsKey(normalized)) {
      return const AuthResult(
        success: false,
        message: "Username already exists",
      );
    }

    users[normalized] = password;
    await _prefs.setString(_usersKey, jsonEncode(users));
    await _prefs.setString(_currentUserKey, normalized);
    _currentUser = normalized;

    return const AuthResult(success: true, message: "Account created");
  }

  /// Validates credentials against stored accounts and signs the user in.
  static Future<AuthResult> login(String username, String password) async {
    final normalized = username.trim();
    final users = _readUsers();

    if (users[normalized] != password) {
      return const AuthResult(
        success: false,
        message: "Wrong username or password",
      );
    }

    await _prefs.setString(_currentUserKey, normalized);
    _currentUser = normalized;

    return AuthResult(success: true, message: "Welcome back, $normalized");
  }

  /// Signs out the current user.
  static Future<void> logout() async {
    await _prefs.remove(_currentUserKey);
    _currentUser = null;
  }
}
