import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html_parser;
import '../models/chapter.dart';

class ScraperService {
  /// Detect site from URL.
  static String detectSite(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('royalroad.com')) return 'royalroad';
    if (lower.contains('archiveofourown.org')) return 'ao3';
    if (lower.contains('scribblehub.com')) return 'scribblehub';
    if (lower.contains('novelfull.com') || lower.contains('novelbin.com')) return 'novelfull';
    if (lower.contains('freewebnovel.com')) return 'freewebnovel';
    return 'generic';
  }

  /// Fetch chapter list for a novel URL. Returns list of {title, url}.
  static Future<List<Map<String, String>>> fetchChapterList(String novelUrl) async {
    final site = detectSite(novelUrl);
    // NovelFull paginates chapter list with ?page=N
    if (site == 'novelfull') {
      final all = <Map<String, String>>[];
      final seen = <String>{};
      var page = 1;
      while (true) {
        final pageUrl = page == 1 ? novelUrl : '$novelUrl?page=$page';
        final res = await _get(pageUrl);
        if (res.statusCode != 200) break;
        final doc = html_parser.parse(res.body);
        final chs = _novelFullChapters(doc, novelUrl);
        var added = 0;
        for (final c in chs) {
          if (seen.contains(c['url'])) continue;
          seen.add(c['url']!);
          all.add(c);
          added++;
        }
        if (added == 0) break;
        // check next page link
        final hasNext = doc.querySelector('a[href*="page=${page + 1}"]') != null;
        if (!hasNext) break;
        page++;
        if (page > 200) break;
        await Future.delayed(const Duration(milliseconds: 300));
      }
      return all;
    }
    final res = await _get(novelUrl);
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    final doc = html_parser.parse(res.body);

    switch (site) {
      case 'royalroad':
        return _royalRoadChapters(doc, novelUrl);
      case 'ao3':
        return _ao3Chapters(doc, novelUrl);
      case 'scribblehub':
        return _scribbleHubChapters(doc, novelUrl);
      case 'freewebnovel':
        return _freeWebNovelChapters(doc, novelUrl);
      default:
        return _genericChapters(doc, novelUrl);
    }
  }

  static Future<String> fetchChapterText(String chapterUrl) async {
    final site = detectSite(chapterUrl);
    final res = await _get(chapterUrl);
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    final doc = html_parser.parse(res.body);

    String text;
    switch (site) {
      case 'royalroad':
        text = _royalRoadText(doc);
        break;
      case 'ao3':
        text = _ao3Text(doc);
        break;
      case 'scribblehub':
        text = _scribbleHubText(doc);
        break;
      case 'novelfull':
        text = _novelFullText(doc);
        break;
      case 'freewebnovel':
        text = _freeWebNovelText(doc);
        break;
      default:
        text = _genericText(doc);
    }
    return text.trim();
  }

  static Future<http.Response> _get(String url) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final res = await http.get(Uri.parse(url), headers: _headers);
      if (res.statusCode == 200) return res;
      if (res.statusCode == 429 || res.statusCode >= 500) {
        await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
        continue;
      }
      return res;
    }
    throw Exception('فشل الجلب: $url');
  }

  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    'Accept': 'text/html,application/xhtml+xml',
  };

  static List<Map<String, String>> _royalRoadChapters(dynamic doc, String base) {
    final links = doc.querySelectorAll('table.chapters tbody tr td a, .chapter-list a');
    final result = <Map<String, String>>[];
    for (final a in links) {
      final href = a.attributes['href'];
      final title = a.text.trim();
      if (href == null || title.isEmpty) continue;
      result.add({'title': title, 'url': _abs(base, href)});
    }
    return result;
  }

  static String _royalRoadText(dynamic doc) {
    final el = doc.querySelector('div.chapter-content');
    if (el == null) return '';
    // remove hidden anti-scrape elements
    for (final style in doc.querySelectorAll('style')) {
      // parse display:none classes - simplified: remove elements with inline style display:none
    }
    for (final e in el.querySelectorAll('[style*="display:none"], [style*="display: none"]')) {
      e.remove();
    }
    return el.text.trim();
  }

  static List<Map<String, String>> _scribbleHubChapters(dynamic doc, String base) {
    final links = doc.querySelectorAll('#chp_raw a, .chp-list a, a.chp');
    final result = <Map<String, String>>[];
    for (final a in links) {
      final href = a.attributes['href'];
      final title = a.text.trim();
      if (href == null || title.isEmpty) continue;
      result.add({'title': title, 'url': _abs(base, href)});
    }
    return result;
  }

  static String _scribbleHubText(dynamic doc) {
    final el = doc.querySelector('#chp_raw');
    return el?.text.trim() ?? '';
  }

  static List<Map<String, String>> _novelFullChapters(dynamic doc, String base) {
    final links = doc.querySelectorAll('ul#idData li a.con, ul.ul-list5 li a.con');
    final result = <Map<String, String>>[];
    final seen = <String>{};
    for (final a in links) {
      final href = a.attributes['href'];
      if (href == null) continue;
      final title = (a.attributes['title'] ?? a.text).trim();
      if (title.isEmpty) continue;
      final url = _abs(base, href);
      if (seen.contains(url)) continue;
      seen.add(url);
      result.add({'title': title, 'url': url});
    }
    return result;
  }

  static List<Map<String, String>> _ao3Chapters(dynamic doc, String base) {
    final links = doc.querySelectorAll('#chapters .chapter .title a, .chapter .title a, a[href*="/chapters/"]');
    final result = <Map<String, String>>[];
    final seen = <String>{};
    for (final a in links) {
      final href = a.attributes['href'];
      final title = a.text.trim();
      if (href == null || title.isEmpty) continue;
      final url = _abs(base, href);
      if (seen.contains(url)) continue;
      seen.add(url);
      result.add({'title': title, 'url': url});
    }
    return result;
  }

  static String _ao3Text(dynamic doc) {
    final els = doc.querySelectorAll('#chapters .userstuff, div.userstuff');
    if (els.isEmpty) return '';
    return els.map((e) => e.text.trim()).join('\n\n');
  }

  static List<Map<String, String>> _freeWebNovelChapters(dynamic doc, String base) {
    final links = doc.querySelectorAll('ul.list-chapter li a, #list-chapter a');
    final result = <Map<String, String>>[];
    for (final a in links) {
      final href = a.attributes['href'];
      final title = a.text.trim();
      if (href == null || title.isEmpty) continue;
      result.add({'title': title, 'url': _abs(base, href)});
    }
    return result;
  }

  static String _freeWebNovelText(dynamic doc) {
    final el = doc.querySelector('#article');
    if (el == null) return '';
    final ps = el.querySelectorAll('p');
    if (ps.isNotEmpty) return ps.map((e) => e.text.trim()).join('\n\n');
    return el.text.trim();
  }

  static String _novelFullText(dynamic doc) {
    final el = doc.querySelector('div#chapter-content, div.chapter-c');
    if (el == null) return '';
    for (final e in el.querySelectorAll('script, style, .adsbygoogle, ins, .ads, .ads-holder, .chapter-report-card')) {
      e.remove();
    }
    return el.text.trim();
  }

  static List<Map<String, String>> _genericChapters(dynamic doc, String base) {
    final links = doc.querySelectorAll('a');
    final result = <Map<String, String>>[];
    final seen = <String>{};
    for (final a in links) {
      final href = a.attributes['href'];
      final title = a.text.trim();
      if (href == null || title.isEmpty) continue;
      if (!RegExp(r'chapter|ch[-_ ]?\d|part \d', caseSensitive: false).hasMatch(title) &&
          !RegExp(r'chapter|/ch/|/chapter/', caseSensitive: false).hasMatch(href)) {
        continue;
      }
      final url = _abs(base, href);
      if (seen.contains(url)) continue;
      seen.add(url);
      result.add({'title': title, 'url': url});
    }
    return result;
  }

  static String _genericText(dynamic doc) {
    // largest text block
    final candidates = doc.querySelectorAll('article, div, main, section');
    String best = '';
    for (final el in candidates) {
      final t = el.text.trim();
      if (t.length > best.length) best = t;
    }
    return best;
  }

  static String _abs(String base, String href) {
    if (href.startsWith('http')) return href;
    final uri = Uri.parse(base);
    if (href.startsWith('/')) {
      return '${uri.scheme}://${uri.host}$href';
    }
    return '${uri.scheme}://${uri.host}/${href.replaceFirst(RegExp(r'^\./'), '')}';
  }
}
