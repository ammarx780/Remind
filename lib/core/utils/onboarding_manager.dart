import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class OnboardingManager {
  static const String _keyHasSeenOnboarding = 'has_seen_onboarding';
  static const _secureStorage = FlutterSecureStorage();

  static Future<bool> hasSeenOnboarding() async {
    final value = await _secureStorage.read(key: _keyHasSeenOnboarding);
    return value == 'true';
  }

  static Future<void> setHasSeenOnboarding({bool value = true}) async {
    await _secureStorage.write(key: _keyHasSeenOnboarding, value: value.toString());
  }
}