// lib/services/translation_service.dart

import 'package:translator/translator.dart';

class TranslationService {
  static final TranslationService _instance = TranslationService._internal();
  final GoogleTranslator _translator = GoogleTranslator();

  factory TranslationService() {
    return _instance;
  }

  TranslationService._internal();

  Future<String> translateToEnglish(String text, {String from = 'auto'}) async {
    if (text.trim().isEmpty) return text;

    try {
      final translation = await _translator.translate(text, from: from, to: 'en');
      return translation.text;
    } catch (e) {
      // If translation fails, return original text
      return text;
    }
  }

  Future<List<String>> translateListToEnglish(List<String> texts, {String from = 'auto'}) async {
    final results = <String>[];
    for (final text in texts) {
      results.add(await translateToEnglish(text, from: from));
    }
    return results;
  }
}