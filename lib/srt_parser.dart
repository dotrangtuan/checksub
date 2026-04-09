class SubtitleItem {
  int id;
  Duration start;
  Duration end;
  String text;

  SubtitleItem({
    required this.id,
    required this.start,
    required this.end,
    required this.text,
  });
}

class SrtParser {
  // Hàm chuyển đổi String SRT sang List<SubtitleItem>
  static List<SubtitleItem> parse(String rawSrt) {
    List<SubtitleItem> items = [];
    // Chia các khối sub bằng dòng trống
    final blocks = rawSrt.trim().split(RegExp(r'\n\s*\n'));

    for (var block in blocks) {
      final lines = block.split('\n');
      if (lines.length >= 3) {
        final id = int.parse(lines[0].trim());
        final times = lines[1].split(' --> ');

        items.add(
          SubtitleItem(
            id: id,
            start: _parseDuration(times[0].trim()),
            end: _parseDuration(times[1].trim()),
            text: lines.sublist(2).join('\n'),
          ),
        );
      }
    }
    return items;
  }

  static Duration _parseDuration(String time) {
    // Định dạng: 00:00:20,000
    final parts = time.replaceAll(',', '.').split(':');
    final seconds = double.parse(parts[2]);
    return Duration(
      hours: int.parse(parts[0]),
      minutes: int.parse(parts[1]),
      milliseconds: (seconds * 1000).toInt(),
    );
  }
}
