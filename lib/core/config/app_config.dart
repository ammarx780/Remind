class AppConfig {
  static const String openRouterApiKey = String.fromEnvironment(
    'OPENROUTER_API_KEY',
    defaultValue: '',
  );

  static const String openRouterApiKey2 = String.fromEnvironment(
    'OPENROUTER_API_KEY_2',
    defaultValue: '',
  );

  static const String googleAiStudioKey = String.fromEnvironment(
    'GOOGLE_AI_STUDIO_KEY',
    defaultValue: '',
  );

  static const String googleAiStudioKey2 = String.fromEnvironment(
    'GOOGLE_AI_STUDIO_KEY_2',
    defaultValue: '',
  );

  static const String cerebrasKey1 = String.fromEnvironment(
    'CEREBRAS_KEY_1',
    defaultValue: '',
  );

  static const String cerebrasKey2 = String.fromEnvironment(
    'CEREBRAS_KEY_2',
    defaultValue: '',
  );

  static const String grokKey1 = String.fromEnvironment(
    'GROK_KEY_1',
    defaultValue: '',
  );

  static const String grokKey2 = String.fromEnvironment(
    'GROK_KEY_2',
    defaultValue: '',
  );

  static const String hfKey = String.fromEnvironment(
    'HF_KEY',
    defaultValue: '', // User didn't provide token for HF, just the code
  );

  static const String moonshotApiKey = String.fromEnvironment(
    'MOONSHOT_API_KEY',
    defaultValue: '',
  );
}
