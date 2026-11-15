import 'package:shared_preferences/shared_preferences.dart';

class OnboardingStorage {
  OnboardingStorage(this._preferences);

  final SharedPreferencesAsync _preferences;

  /// Explicit local demo builds can reset one account once, without clearing app data.
  Future<bool> resetForDemoIfRequested(String email) async {
    const target = String.fromEnvironment('SURVEY_RESET_EMAIL');
    const revision = String.fromEnvironment('SURVEY_RESET_REVISION');
    if (target.isEmpty ||
        revision.isEmpty ||
        target.trim().toLowerCase() != email.trim().toLowerCase())
      return false;
    final marker = 'survey_reset_${revision}_${email.trim().toLowerCase()}';
    if (await _preferences.getBool(marker) == true) {
      return !await isOnboardingCompleted(email);
    }
    await _preferences.remove(_getKey(email));
    await _preferences.setBool(marker, true);
    return true;
  }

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
