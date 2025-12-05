import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');
  static const String _languagePrefKey = 'language_code';

  Locale get locale => _locale;
  bool get isSinhala => _locale.languageCode == 'si';

  LanguageProvider() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString(_languagePrefKey) ?? 'en';
    _locale = Locale(languageCode);
    notifyListeners();
  }

  Future<void> setLanguage(String languageCode) async {
    if (_locale.languageCode == languageCode) return;

    _locale = Locale(languageCode);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languagePrefKey, languageCode);

    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    final newLanguage = _locale.languageCode == 'en' ? 'si' : 'en';
    await setLanguage(newLanguage);
  }

  // Get translation
  String translate(String key) {
    return _translations[_locale.languageCode]?[key] ?? key;
  }

  // Translation map
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      // Auth
      'login': 'Login',
      'register': 'Register',
      'email': 'Email',
      'password': 'Password',
      'confirm_password': 'Confirm Password',
      'full_name': 'Full Name',
      'phone_number': 'Phone Number',
      'address': 'Address',
      'forgot_password': 'Forgot Password?',
      'dont_have_account': "Don't have an account?",
      'already_have_account': 'Already have an account?',
      'sign_up': 'Sign up',
      'logout': 'Logout',

      // Home
      'home': 'Home',
      'revenue': 'Revenue',
      'my_space': 'My Space',
      'profile': 'Profile',
      'welcome': 'Welcome',
      'hi': 'Hi',

      // Profile
      'edit_profile': 'Edit Profile',
      'owner_information': 'Owner Information',
      'space_details': 'Space Details',
      'name': 'Name',
      'location': 'Location',
      'total_spaces': 'Total Spaces',
      'operating_hours': 'Operating Hours',
      'payment_methods': 'Payment Methods',
      'notification_settings': 'Notification Settings',
      'settings': 'Settings',
      'save_changes': 'Save Changes',

      // KYC
      'kyc_verification': 'KYC Verification',
      'nic_number': 'NIC Number',
      'bank_name': 'Bank Name',
      'account_number': 'Account Number',
      'account_holder_name': 'Account Holder Name',
      'branch_code': 'Branch Code',
      'submit': 'Submit',

      // Common
      'cancel': 'Cancel',
      'ok': 'OK',
      'yes': 'Yes',
      'no': 'No',
      'error': 'Error',
      'success': 'Success',
      'loading': 'Loading...',
      'search': 'Search',
      'filter': 'Filter',
      'sort': 'Sort',

      // Settings
      'language': 'Language',
      'theme': 'Theme',
      'dark_mode': 'Dark Mode',
      'light_mode': 'Light Mode',
      'english': 'English',
      'sinhala': 'සිංහල',
    },
    'si': {
      // Auth
      'login': 'පිවිසෙන්න',
      'register': 'ලියාපදිංචි වන්න',
      'email': 'විද්‍යුත් ලිපිනය',
      'password': 'මුරපදය',
      'confirm_password': 'මුරපදය තහවුරු කරන්න',
      'full_name': 'සම්පූර්ණ නම',
      'phone_number': 'දුරකථන අංකය',
      'address': 'ලිපිනය',
      'forgot_password': 'මුරපදය අමතකද?',
      'dont_have_account': 'ගිණුමක් නැද්ද?',
      'already_have_account': 'දැනටමත් ගිණුමක් තිබේද?',
      'sign_up': 'ලියාපදිංචි වන්න',
      'logout': 'ඉවත් වන්න',

      // Home
      'home': 'මුල් පිටුව',
      'revenue': 'ආදායම',
      'my_space': 'මගේ ස්ථානය',
      'profile': 'පැතිකඩ',
      'welcome': 'ආයුබෝවන්',
      'hi': 'හායි',

      // Profile
      'edit_profile': 'පැතිකඩ සංස්කරණය',
      'owner_information': 'හිමිකරුගේ තොරතුරු',
      'space_details': 'ස්ථාන විස්තර',
      'name': 'නම',
      'location': 'ස්ථානය',
      'total_spaces': 'මුළු ස්ථාන',
      'operating_hours': 'ක්‍රියාත්මක වේලාවන්',
      'payment_methods': 'ගෙවීම් ක්‍රම',
      'notification_settings': 'දැනුම්දීම් සැකසුම්',
      'settings': 'සැකසුම්',
      'save_changes': 'වෙනස්කම් සුරකින්න',

      // KYC
      'kyc_verification': 'KYC සත්‍යාපනය',
      'nic_number': 'ජාතික හැඳුනුම්පත් අංකය',
      'bank_name': 'බැංකුවේ නම',
      'account_number': 'ගිණුම් අංකය',
      'account_holder_name': 'ගිණුම් හිමියාගේ නම',
      'branch_code': 'ශාඛා කේතය',
      'submit': 'ඉදිරිපත් කරන්න',

      // Common
      'cancel': 'අවලංගු කරන්න',
      'ok': 'හරි',
      'yes': 'ඔව්',
      'no': 'නැත',
      'error': 'දෝෂයකි',
      'success': 'සාර්ථකයි',
      'loading': 'පූර්ණ වෙමින්...',
      'search': 'සොයන්න',
      'filter': 'පෙරීම',
      'sort': 'වර්ග කරන්න',

      // Settings
      'language': 'භාෂාව',
      'theme': 'තේමාව',
      'dark_mode': 'අඳුරු මාදිලිය',
      'light_mode': 'ආලෝක මාදිලිය',
      'english': 'English',
      'sinhala': 'සිංහල',
    },
  };
}
