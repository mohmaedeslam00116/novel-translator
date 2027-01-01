import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import '../models/chapter.dart';

class ZipService {
  static final _textExts = {'.txt', '.md', '.markdown', '.html', '.htm'};

  static List<Chapter> extract(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final files = <ArchiveFile>[];
    for (final f in archive) {
      if (f.isFile) {
        final lower = f.name.toLowerCase();
        if (_textExts.any((e) => lower.endsWith(e))) files.add(f);
      }
    }
    files.sort((a, b) => _naturalCompare(a.name, b.name));
    final chapters = <Chapter>[];
    for (final f in files) {
      String content;
      try {
        content = utf8.decode(f.content, allowMalformed: true);
      } catch (_) {
        content = latin1.decode(f.content);
      }
      // strip html tags lightly
      if (f.name.toLowerCase().endsWith('.html') ||
          f.name.toLowerCase().endsWith('.htm')) {
        content = _stripHtml(content);
      }
      final title = f.name.split('/').last;
      chapters.add(Chapter(path: f.name, title: title, original: content));
    }
    return chapters;
  }

  static String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<script[^>]*>[\s\S]*?</script>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll(RegExp(r'&nbsp;'), ' ')
        .replaceAll(RegExp(r'&amp;'), '&')
        .replaceAll(RegExp(r'&lt;'), '<')
        .replaceAll(RegExp(r'&gt;'), '>')
        .trim();
  }

  static Uint8List build(List<Chapter> chapters) {
    final archive = Archive();
    for (final c in chapters) {
      final text = c.translated.isNotEmpty ? c.translated : c.original;
      final name = c.path;
      final bytes = utf8.encode(text);
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }
    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded ?? <int>[]);
  }

  static int _naturalCompare(String a, String b) {
    final ra = RegExp(r'(\d+)|(\D+)');
    final ma = ra.allMatches(a).toList();
    final mb = ra.allMatches(b).toList();
    final n = ma.length < mb.length ? ma.length : mb.length;
    for (var i = 0; i < n; i++) {
      final xa = ma[i].group(0)!;
      final xb = mb[i].group(0)!;
      final aNum = int.tryParse(xa);
      final bNum = int.tryParse(xb);
      if (aNum != null && bNum != null) {
        final cmp = aNum.compareTo(bNum);
        if (cmp != 0) return cmp;
      } else {
        final cmp = xa.compareTo(xb);
        if (cmp != 0) return cmp;
      }
    }
    return a.compareTo(b);
  }
}
