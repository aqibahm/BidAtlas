// lib/services/world_bank_service.dart

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/notice.dart';

class WorldBankService {
  static const _baseUrl = 'https://search.worldbank.org/api/v2/procnotices';

  Future<List<Notice>> search({
    required String keyword,
    int rows = 20,
  }) async {
    final params = {
      'format':  'json',
      'apilang': 'en',
      'srce':    'both',
      'rows':    rows.toString(),
      'os':      '0',
      'srt':     'submission_deadline_date',
      'order':   'desc',
    };

    if (keyword.trim().isNotEmpty) {
      params['qterm'] = keyword.trim();
    }

    final uri = Uri.parse(_baseUrl).replace(queryParameters: params);
    debugPrint('WB URL: $uri');
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    debugPrint('WB status: ${response.statusCode}');

    if (response.statusCode != 200) {
      debugPrint('WB error body: ${response.body.substring(0, response.body.length.clamp(0, 300))}');
      throw Exception('World Bank API ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    debugPrint('WB keys: ${data.keys.toList()}');

    List<dynamic> raw = [];

    // Key confirmed from debug output: 'procnotices'
    final noticesRaw = data['procnotices'] ?? data['notices'];

    if (noticesRaw is Map) {
      raw = noticesRaw.values.toList();
    } else if (noticesRaw is List) {
      raw = noticesRaw;
    }

    // Fallback scan if still empty
    if (raw.isEmpty) {
      for (final v in data.values) {
        if (v is List && v.isNotEmpty && v.first is Map) {
          raw = v;
          break;
        }
        if (v is Map) {
          final inner = v.values.toList();
          if (inner.isNotEmpty && inner.first is Map) {
            raw = inner;
            break;
          }
        }
      }
    }

     final notices = raw
        .whereType<Map<String, dynamic>>()
        .map((n) => Notice.fromWorldBank(n, keyword))
        .toList();
    debugPrint('WB parsed ${notices.length} notices');
    return notices;
  }
}