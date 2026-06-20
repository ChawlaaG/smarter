class EnvConfig {
  // Read Gemini API Key at compile time:
  // Command: flutter run --dart-define=GEMINI_API_KEY=your_key_here
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  // Read Supabase Credentials at compile time:
  // Command: flutter run --dart-define=SUPABASE_URL=url --dart-define=SUPABASE_ANON_KEY=key
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Check if Gemini configuration is provided and valid.
  static bool get isGeminiConfigured => geminiApiKey.isNotEmpty;

  /// Check if Supabase configuration is provided and valid.
  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Human-readable config status logs for developer inspection.
  static void printConfigStatus() {
    print('-----------------------------------------');
    print('Avidya App Compile-Time Environment Setup:');
    print('Gemini API Integration: ${isGeminiConfigured ? "LIVE (Active)" : "MOCK (Offline Mode)"}');
    print('Supabase Backend Integration: ${isSupabaseConfigured ? "LIVE (Active)" : "LOCAL ONLY (Guest-Only Mode)"}');
    if (!isGeminiConfigured) {
      print('Note: To activate AI, pass: --dart-define=GEMINI_API_KEY=YOUR_KEY');
    }
    if (!isSupabaseConfigured) {
      print('Note: To activate DB, pass: --dart-define=SUPABASE_URL=URL --dart-define=SUPABASE_ANON_KEY=KEY');
    }
    print('-----------------------------------------');
  }
}
