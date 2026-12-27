import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final prefsProvider =
    Provider<SharedPreferences>((_) => throw UnimplementedError());

/// Null means "follow the device language".
class LocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() {
    final code = ref.watch(prefsProvider).getString('locale');
    return code == null ? null : Locale(code);
  }

  Future<void> set(String? code) async {
    final prefs = ref.read(prefsProvider);
    code == null
        ? await prefs.remove('locale')
        : await prefs.setString('locale', code);
    state = code == null ? null : Locale(code);
  }
}

final localeProvider =
    NotifierProvider<LocaleNotifier, Locale?>(LocaleNotifier.new);

/// Endonyms: every language is listed in its own script.
const languageNames = {
  'tr': 'Türkçe', 'en': 'English', 'es': 'Español', 'de': 'Deutsch',
  'fr': 'Français', 'it': 'Italiano', 'pt': 'Português', 'ru': 'Русский',
  'uk': 'Українська', 'bg': 'Български', 'el': 'Ελληνικά', 'sv': 'Svenska',
  'ar': 'العربية', 'ka': 'ქართული', 'az': 'Azərbaycanca', 'kk': 'Қазақша',
  'ky': 'Кыргызча', 'uz': 'Oʻzbekcha', 'zh': '中文', 'ja': '日本語',
  'ko': '한국어',
};
