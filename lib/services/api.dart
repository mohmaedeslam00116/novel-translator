import 'dart:convert';
import 'package:http/http.dart' as http;

class TranslatorService {
  Future<String> translateChunk(
    String text, {
    required String target,
    required String source,
    String apiKey = '',
  }) async {
    final uri = Uri.parse('https://api.free.ai/v1/translate/');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (apiKey.isNotEmpty) headers['Authorization'] = 'Bearer $apiKey';
    final body = <String, dynamic>{'text': text, 'target': target};
    if (source != 'auto' && source.isNotEmpty) body['source'] = source;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final resp = await http
            .post(uri, headers: headers, body: jsonEncode(body))
            .timeout(const Duration(seconds: 120));
        if (resp.statusCode == 200) {
          dynamic j;
          try {
            j = jsonDecode(resp.body);
          } catch (_) {
            throw Exception('استجابة غير صالحة');
          }
          if (j is! Map<String, dynamic>) throw Exception('استجابة غير متوقعة');
          final out = j['translated_text'] ?? j['translation'] ?? j['text'];
          if (out is! String) throw Exception('استجابة غير متوقعة');
          return out;
        }
        if (resp.statusCode == 402) {
          throw Exception('انتهت الرموز (402). يرجى شحن الرصيد أو انتظار إعادة التعيين.');
        }
        if (resp.statusCode == 429 || resp.statusCode >= 500) {
          await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
          continue;
        }
        throw Exception('HTTP ${resp.statusCode}: ${resp.body}');
      } catch (e) {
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
        // hard split on word boundary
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
}
