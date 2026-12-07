/// Keep API keys here, in one place, separate from the logic that uses them.
///
/// The key is read from a --dart-define at build/run time — DO NOT put the
/// actual key value inside this file, and DO NOT change the string
/// 'GEMINI_API_KEY' below — it must stay exactly as-is, because
/// String.fromEnvironment('GEMINI_API_KEY') looks up a variable by that
/// exact name, supplied externally via the command below. Run the app like
/// this, replacing only the part after the second "=" with your real key:
///   flutter run --dart-define=GEMINI_API_KEY=your_real_key_here
///   flutter build apk --dart-define=GEMINI_API_KEY=your_real_key_here
///
/// Get a key at https://aistudio.google.com/apikey — as of mid-2026, Google
/// issues "Auth keys" prefixed "AQ." (older "Standard keys" started with
/// "AIzaSy" and are being phased out). Either format works with this app,
/// since gemini_service.dart and diet_planner_screen.dart already send the
/// key via the x-goog-api-key header, which both formats accept.
///
/// ⚠️ SECURITY NOTE: Even with --dart-define, hardcoding API keys in a
/// client app is NOT safe for a real production app — anyone who
/// decompiles the app can extract the key from the compiled binary. In a
/// real deployment, this key would live on a backend server, and the app
/// would call your server instead of calling Gemini directly. This
/// approach is fine for a college/demo project only.
class ApiKeys {
  static const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
}