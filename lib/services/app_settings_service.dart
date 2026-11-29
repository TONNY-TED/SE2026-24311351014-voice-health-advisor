// App settings service: app version, developer contact.
// Persisted in SharedPreferences so choices survive restarts.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'book_service.dart';

class AppSettingsService {
  static const String _fontScaleKey = 'app_font_scale'; // double string
  static const String _ttsEnabledKey = 'app_tts_enabled'; // bool
  static const String _introShownKey = 'app_intro_shown'; // bool
  static const String _bookProgressKey = 'app_book_progress'; // JSON string
  static const String _bookBookmarksKey = 'app_book_bookmarks'; // JSON string list
  static const String _version = '1.0.0+1';
  static const String _developerName = 'VoiceHealth Care Team';
  static const String _developerEmail = 'tonnychibambo@gmail.com';
  static const String _developerPhone = '+265888081368';

  double _fontScale = 1.0;
  bool _ttsEnabled = false;
  bool _introShown = false;
  ReadingProgress? _bookProgress;
  List<String> _bookBookmarks = const <String>[];

  double get fontScale => _fontScale;
  bool get ttsEnabled => _ttsEnabled;
  bool get introShown => _introShown;
  String get version => _version;
  String get developerName => _developerName;
  String get developerEmail => _developerEmail;
  String get developerPhone => _developerPhone;

  // Load saved settings once at app start.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _fontScale = prefs.getDouble(_fontScaleKey) ?? 1.0;
    if (_fontScale < 0.8) _fontScale = 0.8;
    if (_fontScale > 2.0) _fontScale = 2.0;
    _ttsEnabled = prefs.getBool(_ttsEnabledKey) ?? false;
    _introShown = prefs.getBool(_introShownKey) ?? false;
    final storedProgress = prefs.getString(_bookProgressKey);
    if (storedProgress != null) {
      try {
        _bookProgress = ReadingProgress.fromJson(jsonDecode(storedProgress) as Map<String, dynamic>);
      } catch (_) {}
    }
    final storedBookmarks = prefs.getString(_bookBookmarksKey);
    if (storedBookmarks != null) {
      try {
        final decoded = jsonDecode(storedBookmarks);
        if (decoded is List) {
          _bookBookmarks = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }
  }

  // Save font scale choice.
  Future<void> setFontScale(double scale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_fontScaleKey, scale);
    _fontScale = scale;
  }

  // Save TTS enabled choice.
  Future<void> setTtsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_ttsEnabledKey, enabled);
    _ttsEnabled = enabled;
  }

  // Mark the intro slider as shown (so it doesn't repeat).
  Future<void> setIntroShown(bool shown) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_introShownKey, shown);
    _introShown = shown;
  }

  // ---- Guidelines Book: reading progress + bookmarks ---------------------

  ReadingProgress? get bookProgress => _bookProgress;

  List<String> get bookBookmarks => _bookBookmarks;

  // Save the last reading position of the Guidelines Book.
  Future<void> setBookProgress(ReadingProgress progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_bookProgressKey, jsonEncode(progress.toJson()));
    _bookProgress = progress;
  }

  // Save the user's bookmarks in the Guidelines Book.
  Future<void> setBookBookmarks(List<String> bookmarks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_bookBookmarksKey, jsonEncode(bookmarks));
    _bookBookmarks = bookmarks;
  }

  // Read the last reading position of the Guidelines Book.
  Future<ReadingProgress?> getBookProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_bookProgressKey);
    if (stored == null) return null;
    try {
      return ReadingProgress.fromJson(jsonDecode(stored) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
