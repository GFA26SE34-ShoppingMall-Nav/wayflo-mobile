import 'package:shared_preferences/shared_preferences.dart';

class OnboardingStorage {
  OnboardingStorage(this._preferences);

  final SharedPreferencesAsync _preferences;

  String _getKey(String email) {
    final cleanEmail = email.trim().toLowerCase();
    return cleanEmail.isEmpty
        ? 'onboarding_completed_default'
        : 'onboarding_completed_$cleanEmail';
  }

  Future<bool> isOnboardingCompleted(String email) async {
    final key = _getKey(email);
    final completed = await _preferences.getBool(key);
    return completed ?? false;
  }

  Future<void> setOnboardingCompleted(String email) async {
    final key = _getKey(email);
    await _preferences.setBool(key, true);
  }
}
