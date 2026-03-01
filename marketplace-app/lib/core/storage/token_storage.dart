import 'package:shared_preferences/shared_preferences.dart';
import '../constants.dart';

/// Wraps SharedPreferences for token and session storage.
/// This prevents Web Crypto API "OperationError" crashes on Chrome debug.
class TokenStorage {
  // ── Write ──────────────────────────────────────────────────────────────

  Future<void> saveSession({
    required String token,
    required String userId,
    required String role,
    required String name,
    required String email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setString(AppConstants.tokenKey, token),
      prefs.setString(AppConstants.userIdKey, userId),
      prefs.setString(AppConstants.roleKey, role),
      prefs.setString(AppConstants.nameKey, name),
      prefs.setString(AppConstants.emailKey, email),
    ]);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // ── Read ───────────────────────────────────────────────────────────────

  Future<String?> get token async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.tokenKey);
  }

  Future<String?> get userId async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.userIdKey);
  }

  Future<String?> get role async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.roleKey);
  }

  Future<String?> get name async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.nameKey);
  }

  Future<String?> get email async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.emailKey);
  }

  Future<bool> get hasToken async {
    final t = await token;
    return t != null && t.isNotEmpty;
  }
}
