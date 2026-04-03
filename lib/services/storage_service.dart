// lib/services/storage_service.dart
// All local persistence via SharedPreferences — no Hive, no code generation

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/saved_keyword.dart';
import '../models/notice.dart';

const _kSavedKeywords = 'saved_keywords';
const _kNoticeCache   = 'notice_cache_';
const _kFavorites     = 'favorite_notices';

class StorageService {
  static StorageService? _instance;
  late SharedPreferences _prefs;

  StorageService._();

  static Future<StorageService> getInstance() async {
    if (_instance == null) {
      _instance = StorageService._();
      _instance!._prefs = await SharedPreferences.getInstance();
    }
    return _instance!;
  }

  // ── Saved Keywords ────────────────────────────────────────

  List<SavedKeyword> getSavedKeywords() {
    final raw = _prefs.getStringList(_kSavedKeywords) ?? [];
    return raw
        .map((s) {
          try {
            return SavedKeyword.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<SavedKeyword>()
        .toList();
  }

  Future<void> saveKeyword(SavedKeyword kw) async {
    final keywords = getSavedKeywords();
    // Avoid duplicates
    if (keywords.any((k) => k.keyword == kw.keyword)) return;
    keywords.add(kw);
    await _writeKeywords(keywords);
  }

  Future<void> updateKeyword(SavedKeyword updated) async {
    final keywords = getSavedKeywords()
        .map((k) => k.keyword == updated.keyword ? updated : k)
        .toList();
    await _writeKeywords(keywords);
  }

  Future<void> deleteKeyword(String keyword) async {
    final keywords = getSavedKeywords()
        .where((k) => k.keyword != keyword)
        .toList();
    await _writeKeywords(keywords);
  }

  bool isKeywordSaved(String keyword) =>
      getSavedKeywords().any((k) => k.keyword == keyword);

  Future<void> _writeKeywords(List<SavedKeyword> keywords) async {
    await _prefs.setStringList(
      _kSavedKeywords,
      keywords.map((k) => jsonEncode(k.toJson())).toList(),
    );
  }

  // ── Notice ID cache (for new-notice alerts) ───────────────

  Set<String> getCachedIds(String keyword) {
    final raw = _prefs.getString('$_kNoticeCache$keyword') ?? '';
    return raw.isEmpty ? {} : raw.split(',').toSet();
  }

  Future<void> setCachedIds(String keyword, Set<String> ids) async {
    await _prefs.setString('$_kNoticeCache$keyword', ids.join(','));
  }

  // ── Favorites ─────────────────────────────────────────────

  List<Notice> getFavorites() {
    final raw = _prefs.getStringList(_kFavorites) ?? [];
    return raw
        .map((s) {
          try {
            return Notice.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<Notice>()
        .toList();
  }

  Future<void> addToFavorites(Notice notice) async {
    final favorites = getFavorites();
    // Avoid duplicates
    if (favorites.any((n) => n.id == notice.id)) return;
    favorites.add(notice);
    await _writeFavorites(favorites);
  }

  Future<void> removeFromFavorites(String noticeId) async {
    final favorites = getFavorites()
        .where((n) => n.id != noticeId)
        .toList();
    await _writeFavorites(favorites);
  }

  bool isFavorite(String noticeId) {
    return getFavorites().any((n) => n.id == noticeId);
  }

  Future<void> _writeFavorites(List<Notice> favorites) async {
    await _prefs.setStringList(
      _kFavorites,
      favorites.map((n) => jsonEncode(n.toJson())).toList(),
    );
  }
}
