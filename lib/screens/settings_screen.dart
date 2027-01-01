import 'package:flutter/material.dart';
import '../services/settings.dart';

class SettingsScreen extends StatefulWidget {
  final AppSettings settings;
  const SettingsScreen({super.key, required this.settings});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _keyCtrl;
  late String _source;
  late String _target;
  late double _chunk;

  final langs = const {
    'auto': 'تلقائي',
    'ar': 'العربية',
    'en': 'الإنجليزية',
    'zh': 'الصينية',
    'ja': 'اليابانية',
    'ko': 'الكورية',
    'ru': 'الروسية',
    'es': 'الإسبانية',
    'fr': 'الفرنسية',
    'de': 'الألمانية',
    'tr': 'التركية',
    'id': 'الإندونيسية',
    'vi': 'الفيتنامية',
    'th': 'التايلاندية',
    'pt': 'البرتغالية',
    'it': 'الإيطالية',
  };

  @override
  void initState() {
    super.initState();
    _keyCtrl = TextEditingController(text: widget.settings.apiKey);
    _source = widget.settings.sourceLang;
    _target = widget.settings.targetLang;
    _chunk = widget.settings.chunkSize.toDouble();
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    widget.settings.apiKey = _keyCtrl.text.trim();
    widget.settings.sourceLang = _source;
    widget.settings.targetLang = _target;
    widget.settings.chunkSize = _chunk.round();
    await widget.settings.save();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ الإعدادات')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _keyCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'مفتاح API (اختياري)',
              hintText: 'sk-free-...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _source,
            decoration: const InputDecoration(
              labelText: 'لغة المصدر',
              border: OutlineInputBorder(),
            ),
            items: langs.entries
                .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                .toList(),
            onChanged: (v) => setState(() => _source = v ?? _source),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _target,
            decoration: const InputDecoration(
              labelText: 'لغة الهدف',
              border: OutlineInputBorder(),
            ),
            items: langs.entries
                .where((e) => e.key != 'auto')
                .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                .toList(),
            onChanged: (v) => setState(() => _target = v ?? _target),
          ),
          const SizedBox(height: 16),
          Text('حجم الجزء: ${_chunk.round()} حرف'),
          Slider(
            value: _chunk,
            min: 500,
            max: 4000,
            divisions: 7,
            onChanged: (v) => setState(() => _chunk = v),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('حفظ')),
        ],
      ),
    );
  }
}
