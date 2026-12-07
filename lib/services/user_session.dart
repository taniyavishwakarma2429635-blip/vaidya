import 'package:shared_preferences/shared_preferences.dart';

/// "Session" that remembers who is currently logged in. Persisted locally
/// via SharedPreferences, so a user stays logged in across app restarts
/// until they explicitly log out (see [logout]).
///
/// This is NOT secure — it exists only so screens like Home/Profile can
/// show the real user's name during development, before a real backend
/// (e.g. Firebase Auth) fully drives this. Once real authentication is
/// wired up everywhere, replace the reads/writes here with calls to your
/// auth provider (e.g. FirebaseAuth.instance.currentUser /
/// FirebaseAuth.instance.authStateChanges()).
class UserSession {
  static String userName = 'Guest';
  static String email = '';
  static bool isLoggedIn = false;

  static const String _keyName = 'session_user_name';
  static const String _keyEmail = 'session_email';
  static const String _keyLoggedIn = 'session_logged_in';

  // TODO: in a real backend, "admin" should be a role stored in your user
  // database (e.g. a Firestore field `isAdmin: true`), not an email string
  // check — this is a simple stand-in for demo/testing purposes.
  static const String _adminEmail = 'admin@vaidya.com';

  static bool get isAdmin => email.trim().toLowerCase() == _adminEmail;

  /// Call once at app startup (e.g. from the splash screen) to restore a
  /// previously saved session from local storage, so the user doesn't have
  /// to log in again every time they open the app.
  static Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    userName = prefs.getString(_keyName) ?? 'Guest';
    email = prefs.getString(_keyEmail) ?? '';
    isLoggedIn = prefs.getBool(_keyLoggedIn) ?? false;
  }

  /// Persists the current session (name, email, logged-in flag) to local
  /// storage so it survives an app restart. Called automatically by
  /// [setFromSignup] and [setFromLogin]; call it again yourself after
  /// editing userName/email directly (e.g. from the profile screen).
  static Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyName, userName);
    await prefs.setString(_keyEmail, email);
    await prefs.setBool(_keyLoggedIn, isLoggedIn);
  }

  /// Clears the session, both in memory and from local storage, and marks
  /// the user as logged out.
  static Future<void> logout() async {
    userName = 'Guest';
    email = '';
    isLoggedIn = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyName);
    await prefs.remove(_keyEmail);
    await prefs.remove(_keyLoggedIn);
  }

  /// Called after signup, where the user actually types their name.
  static void setFromSignup({required String name, required String email}) {
    userName = name.trim();
    UserSession.email = email.trim();
    isLoggedIn = true;
    save();
  }

  /// Called after login, where we only have an email (no name field).
  /// We derive a friendly display name from the email as a placeholder.
  static void setFromLogin({required String email}) {
    UserSession.email = email.trim();
    final namePart = email.trim().split('@').first;
    userName = _capitalize(namePart);
    isLoggedIn = true;
    save();
  }

  static String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}   