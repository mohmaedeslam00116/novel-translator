import 'dart:convert';
import 'package:http/http.dart' as http;

class TranslatorService {
  static const String _baseUrl = 'https://www.freeai.com/api/v1';
  static const String _defaultModel = 'auto/coding:free';

  Future<String> translateChunk(
    String text, {
    required String target,
    required String source,
    String apiKey = '',
    String model = _defaultModel,
  }) async {
    if (apiKey.isEmpty) {
      throw Exception('مفتاح API مطلوب. أدخله في الإعدادات.');
    }
    final uri = Uri.parse('$_baseUrl/chat/completions');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ' + apiKey,
    };
    final langName = _langName(target);
    final prompt =
        'Translate the following text to $langName. Output ONLY the translation, no explanations, no quotes.\n\n$text';
    final body = <String, dynamic>{
      'model': model,
      'messages': [
        {'role': 'user', 'content': prompt},
      ],
      'max_tokens': 4096,
      'stream': false,
    };
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final resp = await http
            .post(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 180));
        if (resp.statusCode == 200) {
          final j = jsonDecode(resp.body);
          if (j is! Map<String, dynamic>) throw Exception('استجابة غير متوقعة');
          final choices = j['choices'];
          if (choices is! List || choices.isEmpty) {
            throw Exception('استجابة غير متوقعة');
          }
          final msg = choices[0]['message'];
          final out = (msg is Map) ? msg['content'] : null;
          if (out is! String || out.trim().isEmpty) {
            throw Exception('استجابة غير متوقعة');
          }
          return out.trim();
        }
        if (resp.statusCode == 401) {
          throw Exception('مفتاح API غير صالح (401).');
        }
        if (resp.statusCode == 402) {
          throw Exception('انتهت الرموز (402). يرجى شحن الرصيد.');
        }
        if (resp.statusCode == 400) {
          throw Exception('طلب غير صالح (400): ${resp.body}');
        }
        if (resp.statusCode == 429 || resp.statusCode >= 500) {
          await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
          continue;
        }
        throw Exception('HTTP ${resp.statusCode}: ${resp.body}');
      } catch (e) {
        final msg = e.toString();
        if (msg.contains('401') || msg.contains('402') || msg.contains('400')) rethrow;
        if (attempt == 2) rethrow;
        await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
      }
    }
    throw Exception('فشل الترجمة');
  }

  /// Split text into chunks of at most [maxChars], preferring paragraph boundaries.
  List<String> chunk(String text, int maxChars) {
    final result = <String>[];
    final paragraphs = text.split(RegExp(r'\n\s*\n'));
    final buf = StringBuffer();
    for (final p in paragraphs) {
      if (p.trim().isEmpty) continue;
      if (buf.length + p.length + 2 > maxChars && buf.isNotEmpty) {
        result.add(buf.toString().trim());
        buf.clear();
      }
      if (p.length > maxChars) {
        var remaining = p;
        while (remaining.length > maxChars) {
          var cut = remaining.lastIndexOf(' ', maxChars);
          if (cut < maxChars ~/ 2) cut = maxChars;
          result.add(remaining.substring(0, cut).trim());
          remaining = remaining.substring(cut).trim();
        }
        if (remaining.trim().isNotEmpty) buf.write(remaining);
      } else {
        if (buf.isNotEmpty) buf.write('\n\n');
        buf.write(p);
      }
    }
    if (buf.toString().trim().isNotEmpty) result.add(buf.toString().trim());
    if (result.isEmpty && text.trim().isNotEmpty) result.add(text.trim());
    return result;
  }

  static String _langName(String code) {
    const names = {
      'ar': 'Arabic',
      'en': 'English',
      'zh': 'Chinese',
      'ja': 'Japanese',
      'ko': 'Korean',
      'ru': 'Russian',
      'es': 'Spanish',
      'fr': 'French',
      'de': 'German',
      'tr': 'Turkish',
      'id': 'Indonesian',
      'vi': 'Vietnamese',
      'th': 'Thai',
      'pt': 'Portuguese',
      'it': 'Italian',
    };
    return names[code] ?? code;
  }
}
