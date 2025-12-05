import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VoiceAnnouncementProvider extends ChangeNotifier {
  static const String _keyVoiceEnabled = 'voice_announcement_enabled';
  bool _isEnabled = true; // Default: ON

  bool get isEnabled => _isEnabled;

  VoiceAnnouncementProvider() {
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isEnabled =
          prefs.getBool(_keyVoiceEnabled) ?? true; // Default: true (ON)
      print('🔊 [VOICE] Loaded preference: $_isEnabled');
      notifyListeners();
    } catch (e) {
      print('❌ Error loading voice preference: $e');
    }
  }

  Future<void> setEnabled(bool enabled) async {
    try {
      _isEnabled = enabled;
      notifyListeners();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyVoiceEnabled, enabled);
      print('🔊 [VOICE] Saved preference: $enabled');
    } catch (e) {
      print('❌ Error saving voice preference: $e');
    }
  }

  Future<void> toggle() async {
    await setEnabled(!_isEnabled);
  }
}
