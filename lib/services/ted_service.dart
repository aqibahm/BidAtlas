// lib/services/ted_service.dart

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import '../models/notice.dart';
import 'translation_service.dart';

class TEDService {
  static const _apiUrl = 'https://api.ted.europa.eu/v3/notices/search';
  static const _rssUrl =
      'https://ted.europa.eu/en/simap/rss-feed/-/rss/search/comp';

  Future<List<Notice>> search({
    required String keyword,
    int rows = 20,
  }) async {
    try {
      final results = await _searchApi(keyword: keyword, rows: rows);
      if (results.isNotEmpty) return results;
      return _searchRss(keyword: keyword, rows: rows);
    } catch (_) {
      return _searchRss(keyword: keyword, rows: rows);
    }
  }

  // ── REST API ──────────────────────────────────────────────

  Future<List<Notice>> _searchApi({
    required String keyword,
    required int rows,
  }) async {
    final String query;
    if (keyword.trim().isEmpty) {
      query = 'notice-type IN (cn-standard, cn-social)';
    } else if (keyword.contains(' ')) {
      query = 'FT~"$keyword"';
    } else {
      query = 'FT~$keyword';
    }

    // These field names confirmed from TED API supported values list
    final payload = {
      'query':            query,
      'fields':           [
        'publication-number',
        'notice-title',
        'buyer-name',
        'notice-type',
        'buyer-country',
        'publication-date',
      ],
      'page':             1,
      'limit':            rows,
      'scope':            'ACTIVE',
      'checkQuerySyntax': false,
      'paginationMode':   'PAGE_NUMBER',
    };

    debugPrint('TED query: $query');
    final response = await http
        .post(
          Uri.parse(_apiUrl),
          headers: {
            'Content-Type': 'application/json',
            'Accept':       'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));

    debugPrint('TED status: ${response.statusCode}');
    if (response.statusCode != 200) {
      debugPrint('TED error: ${response.body.substring(0, response.body.length.clamp(0, 300))}');
      throw Exception('TED API ${response.statusCode}');
    }

    final data    = jsonDecode(response.body) as Map<String, dynamic>;
    debugPrint('TED response keys: ${data.keys.toList()}');
    final notices = data['notices'];
    if (notices == null || notices is! List) {
      debugPrint('TED notices field null or not a list: ${data.keys}');
      return [];
    }
    debugPrint('TED parsed ${(notices as List).length} notices');
    final parsedNotices = notices
        .whereType<Map<String, dynamic>>()
        .map((n) => Notice.fromTED(n, keyword))
        .toList();

    // Translate notices to English
    return await _translateNotices(parsedNotices);
  }

  // ── RSS Fallback ──────────────────────────────────────────

  Future<List<Notice>> _searchRss({
    required String keyword,
    required int rows,
  }) async {
    final response = await http
        .get(
          Uri.parse(_rssUrl),
          headers: {
            'User-Agent': 'Mozilla/5.0',
            'Accept':     'application/rss+xml, text/xml',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('TED RSS ${response.statusCode}');
    }

    final doc     = XmlDocument.parse(response.body);
    final items   = doc.findAllElements('item');
    final kw      = keyword.trim().toLowerCase();
    final results = <Notice>[];

    for (final item in items) {
      if (results.length >= rows) break;

      final title   = item.findElements('title').firstOrNull?.innerText ?? '';
      final link    = item.findElements('link').firstOrNull?.innerText ?? '';
      final pubDate = item.findElements('pubDate').firstOrNull?.innerText ?? '';

      if (kw.isNotEmpty && !title.toLowerCase().contains(kw)) continue;

      // "12345-2026: Romania – Construction – Project name"
      final parts   = title.split('–');
      final country = parts.length >= 2
          ? (parts[0].contains(':')
              ? parts[0].split(':').last.trim()
              : parts[0].trim())
          : '';
      final type    = parts.length >= 2 ? parts[1].trim() : 'Contract Notice';
      final clean   = parts.length >= 3 ? parts.last.trim() : title;

      results.add(Notice.fromTEDRss(
        title:   clean,
        link:    link,
        country: country,
        type:    type,
        pubDate: pubDate.length > 10 ? pubDate.substring(0, 10) : pubDate,
        keyword: keyword,
      ));
    }

    return _translateNotices(results);
  }

  // ── Translation ───────────────────────────────────────────

  Future<List<Notice>> _translateNotices(List<Notice> notices) async {
    final translationService = TranslationService();

    final translatedNotices = <Notice>[];
    for (final notice in notices) {
      try {
        final translatedTitle = await translationService.translateToEnglish(notice.title);
        final translatedType = await translationService.translateToEnglish(notice.type);

        translatedNotices.add(Notice(
          id: notice.id,
          title: translatedTitle,
          source: notice.source,
          type: translatedType,
          country: notice.country,
          agency: notice.agency,
          deadline: notice.deadline,
          amount: notice.amount,
          link: notice.link,
          keyword: notice.keyword,
        ));
      } catch (e) {
        // If translation fails, keep original notice
        translatedNotices.add(notice);
      }
    }

    return translatedNotices;
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}