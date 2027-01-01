enum ChapterStatus { pending, translating, done, error }

class Chapter {
  final String path;
  final String title;
  String original;
  String translated;
  bool selected;
  ChapterStatus status;

  Chapter({
    required this.path,
    required this.title,
    required this.original,
  })  : translated = '',
        selected = true,
        status = ChapterStatus.pending;
}
