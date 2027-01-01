import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/chapter.dart';
import '../services/api.dart';
import '../services/settings.dart';
import '../services/epub_io.dart';
import '../services/zip_io.dart';
import '../services/scraper.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AppSettings settings = AppSettings();
  final TranslatorService translator = TranslatorService();

  List<Chapter> chapters = [];
  bool loading = false;
  String? fileName;
  bool running = false;
  bool paused = false;
  bool stopped = false;
  double progress = 0;
  int doneCount = 0;
  int targetCount = 0;
  final TextEditingController _firstCtrl = TextEditingController(text: '5');
  final TextEditingController _urlCtrl = TextEditingController();
  bool scraping = false;
  double scrapeProgress = 0;

  @override
  void initState() {
    super.initState();
    settings.load().then((_) { if (mounted) setState(() {}); });
  }

  Future<void> _openZip() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
      withData: true,
    );
    if (res == null || res.files.isEmpty) return;
    final f = res.files.first;
    if (f.bytes == null) return;
    setState(() => loading = true);
    try {
      final chs = ZipService.extract(f.bytes!);
      if (!mounted) return;
      setState(() {
        chapters = chs;
        fileName = f.name;
        loading = false;
      });
      if (chs.isEmpty) _snack('لم يُعثر على فصول نصية في الملف');
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _snack('فشل قراءة ZIP: $e');
    }
  }

  Future<void> _scrape() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      _snack('أدخل رابط الرواية');
      return;
    }
    setState(() {
      scraping = true;
      scrapeProgress = 0;
      chapters = [];
    });
    try {
      final list = await ScraperService.fetchChapterList(url);
      if (list.isEmpty) {
        _snack('لم يُعثر على فصول');
        setState(() => scraping = false);
        return;
      }
      final chs = <Chapter>[];
      for (var i = 0; i < list.length; i++) {
        if (!mounted) return;
        final item = list[i];
        try {
          final text = await ScraperService.fetchChapterText(item['url']!);
          if (text.trim().isNotEmpty) {
            chs.add(Chapter(path: item['url']!, title: item['title']!, original: text));
          }
        } catch (e) {
          chs.add(Chapter(path: item['url']!, title: item['title']!, original: ''));
        }
        await Future.delayed(const Duration(milliseconds: 400));
        setState(() {
          chapters = List.of(chs);
          fileName = url;
          scrapeProgress = (i + 1) / list.length;
        });
      }
      setState(() => scraping = false);
      _snack('تم جلب ${chs.length} فصل');
    } catch (e) {
      if (!mounted) return;
      setState(() => scraping = false);
      _snack('فشل الجلب: $e');
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _translateChapter(Chapter ch) async {
    if (ch.original.trim().isEmpty) throw Exception('لا يوجد نص للترجمة');
    final chunks = translator.chunk(ch.original, settings.chunkSize);
    final out = StringBuffer();
    for (final c in chunks) {
      if (stopped) return;
      while (paused && !stopped) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
      if (stopped) return;
      final t = await translator.translateChunk(
        c,
        target: settings.targetLang,
        source: settings.sourceLang,
        apiKey: settings.apiKey,
      );
      if (out.isNotEmpty) out.write('\n\n');
      out.write(t);
    }
    ch.translated = out.toString();
  }

  Future<void> _run(List<Chapter> targets) async {
    if (targets.isEmpty) {
      _snack('لم يتم تحديد فصول');
      return;
    }
    setState(() {
      running = true;
      paused = false;
      stopped = false;
      progress = 0;
      doneCount = 0;
      targetCount = targets.length;
      for (final c in targets) {
        c.status = ChapterStatus.pending;
        c.translated = '';
      }
    });
    for (final ch in targets) {
      if (stopped) break;
      while (paused && !stopped) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
      if (stopped) break;
      if (!mounted) return;
      setState(() => ch.status = ChapterStatus.translating);
      try {
        await _translateChapter(ch);
        if (stopped) break;
        if (!mounted) return;
        setState(() {
          ch.status = ChapterStatus.done;
          doneCount++;
          progress = targetCount == 0 ? 0 : doneCount / targetCount;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          ch.status = ChapterStatus.error;
          ch.translated = 'خطأ: $e';
          doneCount++;
          progress = targetCount == 0 ? 0 : doneCount / targetCount;
        });
      }
    }
    if (mounted) {
      setState(() {
        running = false;
        progress = targetCount == 0 ? 0 : doneCount / targetCount;
      });
    }
    if (stopped) _snack('تم الإيقاف');
  }

  Future<void> _exportEpub() async {
    final done = chapters.where((c) => c.translated.isNotEmpty).toList();
    if (done.isEmpty) {
      _snack('لا توجد ترجمات للتصدير');
      return;
    }
    try {
      final bytes = EpubService.build(done, title: fileName ?? 'Translated Novel');
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'حفظ EPUB',
        fileName: 'translated.epub',
        bytes: bytes,
      );
      if (path != null) _snack('تم الحفظ');
    } catch (e) {
      _snack('فشل التصدير: $e');
    }
  }
  Future<void> _export() async {
    final done = chapters.where((c) => c.translated.isNotEmpty).toList();
    if (done.isEmpty) {
      _snack('لا توجد ترجمات للتصدير');
      return;
    }
    try {
      final bytes = ZipService.build(done);
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'حفظ ZIP',
        fileName: 'translated.zip',
        bytes: bytes,
      );
      if (path != null) _snack('تم الحفظ');
    } catch (e) {
      _snack('فشل التصدير: $e');
    }
  }

  void _translateFirst(int n) {
    for (final c in chapters) c.selected = false;
    final sel = chapters.take(n).toList();
    for (final c in sel) c.selected = true;
    _run(sel);
  }

  @override
  void dispose() {
    _firstCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = chapters.where((c) => c.selected).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(fileName ?? 'مترجم الروايات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(settings: settings),
                ),
              );
              setState(() {});
            },
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : chapters.isEmpty
              ? _emptyView()
              : _listView(selected),
      bottomNavigationBar: chapters.isEmpty ? null : _bottomBar(selected),
    );
  }

  Widget _emptyView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book, size: 72, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('افتح ملف ZIP أو أدخل رابط رواية'),
            const SizedBox(height: 16),
            TextField(
              controller: _urlCtrl,
              decoration: const InputDecoration(
                labelText: 'رابط الرواية',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: scraping ? null : _scrape,
              icon: const Icon(Icons.download),
              label: Text(scraping ? 'جارٍ الجلب...' : 'جلب الفصول'),
            ),
            if (scraping) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(value: scrapeProgress),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _openZip,
              icon: const Icon(Icons.folder_open),
              label: const Text('فتح ZIP'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listView(List<Chapter> selected) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'رابط رواية (جلب)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: scraping ? null : _scrape,
                child: Text(scraping ? '...' : 'جلب'),
              ),
            ],
          ),
        ),
        if (scraping)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: LinearProgressIndicator(value: scrapeProgress),
          ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: running ? null : _openZip,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('فتح ZIP'),
                ),
              ),
              const SizedBox(width: 8),
              Text('${chapters.length} فصل'),
            ],
          ),
        ),
        if (running)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: [
                LinearProgressIndicator(value: progress),
                const SizedBox(height: 4),
                Text('$doneCount / $targetCount'),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            itemCount: chapters.length,
            itemBuilder: (_, i) {
              final c = chapters[i];
              return CheckboxListTile(
                value: c.selected,
                onChanged: running
                    ? null
                    : (v) => setState(() => c.selected = v ?? false),
                title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  c.status == ChapterStatus.done
                      ? 'تمت الترجمة'
                      : c.status == ChapterStatus.translating
                          ? 'جارٍ الترجمة...'
                          : c.status == ChapterStatus.error
                              ? 'خطأ'
                              : 'في الانتظار',
                  style: TextStyle(
                    color: c.status == ChapterStatus.error ? Colors.red : null,
                  ),
                ),
                secondary: _statusIcon(c.status),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _statusIcon(ChapterStatus s) {
    switch (s) {
      case ChapterStatus.done:
        return const Icon(Icons.check_circle, color: Colors.green);
      case ChapterStatus.translating:
        return const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case ChapterStatus.error:
        return const Icon(Icons.error, color: Colors.red);
      default:
        return const Icon(Icons.circle_outlined, color: Colors.grey);
    }
  }

  Widget _bottomBar(List<Chapter> selected) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!running) ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _firstCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'ترجم أول N فصل',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final n = int.tryParse(_firstCtrl.text) ?? 0;
                      if (n <= 0) return;
                      _translateFirst(n.clamp(1, chapters.length));
                    },
                    child: const Text('ترجم'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: selected.isEmpty ? null : () => _run(selected),
                      child: Text('ترجم المحدد (${selected.length})'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _run(List.of(chapters)),
                      child: const Text('ترجم الكل'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _export,
                  icon: const Icon(Icons.save_alt),
                  label: const Text('تصدير ZIP'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _exportEpub,
                  icon: const Icon(Icons.menu_book),
                  label: const Text('تصدير EPUB'),
                ),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => setState(() => paused = !paused),
                      child: Text(paused ? 'استئناف' : 'إيقاف مؤقت'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => stopped = true),
                      child: const Text('إيقاف'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
