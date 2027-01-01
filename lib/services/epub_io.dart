import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import '../models/chapter.dart';

class EpubService {
  static Uint8List build(List<Chapter> chapters, {String title = 'Translated Novel'}) {
    final archive = Archive();

    // mimetype (must be first, stored)
    final mimetypeBytes = utf8.encode('application/epub+zip');
    archive.addFile(ArchiveFile('mimetype', mimetypeBytes.length, mimetypeBytes));

    // META-INF/container.xml
    const containerXml = '''<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles>
    <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
  </rootfiles>
</container>''';
    final containerBytes = utf8.encode(containerXml);
    archive.addFile(ArchiveFile('META-INF/container.xml', containerBytes.length, containerBytes));

    // Build chapter files
    final chapterFiles = <String>[];
    for (var i = 0; i < chapters.length; i++) {
      final ch = chapters[i];
      final text = ch.translated.isNotEmpty ? ch.translated : ch.original;
      final fileName = 'chapter_${i + 1}.xhtml';
      chapterFiles.add(fileName);
      final xhtml = _chapterXhtml(ch.title, text);
      final xhtmlBytes = utf8.encode(xhtml);
      archive.addFile(ArchiveFile('OEBPS/$fileName', xhtmlBytes.length, xhtmlBytes));
    }

    // nav.xhtml (EPUB3)
    final nav = _navXhtml(title, chapters);
    final navBytes = utf8.encode(nav);
    archive.addFile(ArchiveFile('OEBPS/nav.xhtml', navBytes.length, navBytes));

    // content.opf
    final opf = _opf(title, chapterFiles);
    final opfBytes = utf8.encode(opf);
    archive.addFile(ArchiveFile('OEBPS/content.opf', opfBytes.length, opfBytes));

    // ncx (EPUB2 compat)
    final ncx = _ncx(title, chapters);
    final ncxBytes = utf8.encode(ncx);
    archive.addFile(ArchiveFile('OEBPS/toc.ncx', ncxBytes.length, ncxBytes));

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded ?? <int>[]);
  }

  static String _escape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String _chapterXhtml(String title, String text) {
    final paragraphs = text.split(RegExp(r'\n\s*\n'));
    final body = paragraphs
        .map((p) => '<p>${_escape(p.trim()).replaceAll('\n', '<br/>')}</p>')
        .join('\n');
    return '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml">
<head><title>${_escape(title)}</title></head>
<body>
<h1>${_escape(title)}</h1>
$body
</body>
</html>''';
  }

  static String _navXhtml(String title, List<Chapter> chapters) {
    final items = chapters
        .asMap()
        .entries
        .map((e) => '<li><a href="chapter_${e.key + 1}.xhtml">${_escape(e.value.title)}</a></li>')
        .join('\n');
    return '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops">
<head><title>$title</title></head>
<body>
<nav epub:type="toc">
  <h1>Table of Contents</h1>
  <ol>
$items
  </ol>
</nav>
</body>
</html>''';
  }

  static String _opf(String title, List<String> chapterFiles) {
    final manifestItems = chapterFiles
        .map((f) => '    <item id="${f.replaceAll('.xhtml', '')}" href="$f" media-type="application/xhtml+xml"/>')
        .join('\n');
    final spineItems = chapterFiles
        .map((f) => '    <itemref idref="${f.replaceAll('.xhtml', '')}"/>')
        .join('\n');
    return '''<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="bookid">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:identifier id="bookid">novel-translator-epub</dc:identifier>
    <dc:title>${_escape(title)}</dc:title>
    <dc:language>ar</dc:language>
  </metadata>
  <manifest>
    <item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
$manifestItems
  </manifest>
  <spine>
$spineItems
  </spine>
</package>''';
  }

  static String _ncx(String title, List<Chapter> chapters) {
    final navPoints = chapters
        .asMap()
        .entries
        .map((e) =>
            '    <navPoint id="np${e.key + 1}" playOrder="${e.key + 1}">\n      <navLabel><text>${_escape(e.value.title)}</text></navLabel>\n      <content src="chapter_${e.key + 1}.xhtml"/>\n    </navPoint>')
        .join('\n');
    return '''<?xml version="1.0" encoding="UTF-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
  <head><meta name="dtb:uid" content="novel-translator-epub"/></head>
  <docTitle><text>${_escape(title)}</text></docTitle>
  <navMap>
$navPoints
  </navMap>
</ncx>''';
  }
}
