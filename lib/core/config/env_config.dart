/// API keys injected at build time via `--dart-define-from-file`.
///
/// Build command:
/// ```
/// flutter run --release --dart-define-from-file=dart_defines.json
/// ```
///
/// Keys are compiled into the binary and are NOT present in source code.
/// See `dart_defines.example.json` for the expected key names.
class EnvConfig {
  const EnvConfig._();

  // ── Resilience AI Keys ──
  static const String rOpenaiKey1 = String.fromEnvironment('R_OPENAI_KEY1');
  static const String rOpenaiKey2 = String.fromEnvironment('R_OPENAI_KEY2');
  static const String rGroqKey1 = String.fromEnvironment('R_GROQ_KEY1');
  static const String rGroqKey2 = String.fromEnvironment('R_GROQ_KEY2');
  static const String rCerebrasKey = String.fromEnvironment('R_CEREBRAS_KEY');
  static const String rOpenrouterKey1 = String.fromEnvironment('R_OPENROUTER_KEY1');
  static const String rOpenrouterKey2 = String.fromEnvironment('R_OPENROUTER_KEY2');
  static const String rGeminiKey1 = String.fromEnvironment('R_GEMINI_KEY1');
  static const String rGeminiKey2 = String.fromEnvironment('R_GEMINI_KEY2');

  // ── Chatbot AI Keys ──
  static const String cOpenaiKey1 = String.fromEnvironment('C_OPENAI_KEY1');
  static const String cOpenaiKey2 = String.fromEnvironment('C_OPENAI_KEY2');
  static const String cOpenaiKey3 = String.fromEnvironment('C_OPENAI_KEY3');
  static const String cGroqKey1 = String.fromEnvironment('C_GROQ_KEY1');
  static const String cCerebrasKey = String.fromEnvironment('C_CEREBRAS_KEY');
  static const String cOpenrouterKey1 = String.fromEnvironment('C_OPENROUTER_KEY1');
  static const String cOpenrouterKey2 = String.fromEnvironment('C_OPENROUTER_KEY2');
  static const String cGeminiKey1 = String.fromEnvironment('C_GEMINI_KEY1');
}
