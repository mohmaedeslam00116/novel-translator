import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  String apiKey = '';
  String sourceLang = 'auto';
  String targetLang = 'ar';
  int chunkSize = 2000;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    apiKey = p.getString('apiKey') ?? '';
    sourceLang = p.getString('sourceLang') ?? 'auto';
    targetLang = p.getString('targetLang') ?? 'ar';
    chunkSize = p.getInt('chunkSize') ?? 2000;
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('apiKey', apiKey);
    await p.setString('sourceLang', sourceLang);
    await p.setString('targetLang', targetLang);
    await p.setInt('chunkSize', chunkSize);
  }
}
