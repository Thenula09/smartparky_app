import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../providers/voice_announcement_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer3<ThemeProvider, LanguageProvider,
        VoiceAnnouncementProvider>(
      builder:
          (context, themeProvider, languageProvider, voiceProvider, child) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(languageProvider.translate('settings')),
            backgroundColor: const Color(0xFF11998E),
            foregroundColor: Colors.white,
          ),
          body: Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Theme Settings
                Text(
                  languageProvider.translate('theme'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  child: Column(
                    children: [
                      RadioListTile<ThemeMode>(
                        title: Row(
                          children: [
                            Icon(Icons.light_mode,
                                color: Colors.orange.shade700, size: 20),
                            const SizedBox(width: 12),
                            Text(languageProvider.translate('light_mode')),
                          ],
                        ),
                        value: ThemeMode.light,
                        groupValue: themeProvider.themeMode,
                        activeColor: const Color(0xFF11998E),
                        onChanged: (value) {
                          themeProvider.setThemeMode(value!);
                        },
                      ),
                      Divider(
                        height: 1,
                        color: Theme.of(context).dividerColor,
                      ),
                      RadioListTile<ThemeMode>(
                        title: Row(
                          children: [
                            Icon(Icons.dark_mode,
                                color: Colors.grey.shade700, size: 20),
                            const SizedBox(width: 12),
                            Text(languageProvider.translate('dark_mode')),
                          ],
                        ),
                        value: ThemeMode.dark,
                        groupValue: themeProvider.themeMode,
                        activeColor: const Color(0xFF11998E),
                        onChanged: (value) {
                          themeProvider.setThemeMode(value!);
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Language Settings
                Text(
                  languageProvider.translate('language'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        title: const Row(
                          children: [
                            Text('🇬🇧', style: TextStyle(fontSize: 20)),
                            SizedBox(width: 12),
                            Text('English'),
                          ],
                        ),
                        value: 'en',
                        groupValue: languageProvider.locale.languageCode,
                        activeColor: const Color(0xFF11998E),
                        onChanged: (value) {
                          languageProvider.setLanguage(value!);
                        },
                      ),
                      Divider(
                        height: 1,
                        color: Theme.of(context).dividerColor,
                      ),
                      RadioListTile<String>(
                        title: const Row(
                          children: [
                            Text('🇱🇰', style: TextStyle(fontSize: 20)),
                            SizedBox(width: 12),
                            Text('සිංහල (Sinhala)'),
                          ],
                        ),
                        value: 'si',
                        groupValue: languageProvider.locale.languageCode,
                        activeColor: const Color(0xFF11998E),
                        onChanged: (value) {
                          languageProvider.setLanguage(value!);
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Voice Announcement Settings
                Text(
                  'Voice Announcements',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  child: SwitchListTile(
                    title: Row(
                      children: [
                        Icon(
                          voiceProvider.isEnabled
                              ? Icons.volume_up
                              : Icons.volume_off,
                          color: voiceProvider.isEnabled
                              ? const Color(0xFF11998E)
                              : Colors.grey,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        const Text('New Booking Voice Alert'),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(left: 32, top: 4),
                      child: Text(
                        voiceProvider.isEnabled
                            ? 'Speak when new bookings arrive'
                            : 'Voice announcements disabled',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                    value: voiceProvider.isEnabled,
                    activeColor: const Color(0xFF11998E),
                    onChanged: (value) async {
                      await voiceProvider.setEnabled(value);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              value
                                  ? '🔊 Voice announcements enabled'
                                  : '🔇 Voice announcements disabled',
                            ),
                            backgroundColor: const Color(0xFF11998E),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  ),
                ),

                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      final theme = themeProvider.isDarkMode
                          ? languageProvider.translate('dark_mode')
                          : languageProvider.translate('light_mode');
                      final lang = languageProvider.isSinhala
                          ? languageProvider.translate('sinhala')
                          : languageProvider.translate('english');

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              'Settings saved! Theme: $theme, Language: $lang'),
                          backgroundColor: const Color(0xFF11998E),
                        ),
                      );
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF11998E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      languageProvider.translate('save_changes'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
