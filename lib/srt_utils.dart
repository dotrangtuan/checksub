import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'subtitle_item.dart';

class SrtUtils {
  static String formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String threeDigits(int n) => n.toString().padLeft(3, "0");
    return "${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))},${threeDigits(d.inMilliseconds.remainder(1000))}";
  }

  static String generateSrtContent(List<SubtitleItem> subtitles) {
    StringBuffer sb = StringBuffer();
    for (int i = 0; i < subtitles.length; i++) {
      final item = subtitles[i];
      sb.writeln("${i + 1}");
      sb.writeln(
        "${formatDuration(item.start)} --> ${formatDuration(item.end)}",
      );
      sb.writeln(item.text);
      sb.writeln();
    }
    return sb.toString();
  }

  static Future<String> getExportPath() async {
    Directory? directory = Platform.isAndroid
        ? Directory('/storage/emulated/0/Download')
        : await getApplicationDocumentsDirectory();
    return '${directory.path}/sub_edited_${DateTime.now().millisecondsSinceEpoch}.srt';
  }
}
