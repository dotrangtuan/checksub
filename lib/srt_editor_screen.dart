import 'dart:io';

import 'package:checksub/srt_parser.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:file_picker/file_picker.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'dart:convert';

class SrtEditorScreen extends StatefulWidget {
  @override
  _SrtEditorScreenState createState() => _SrtEditorScreenState();
}

class _SrtEditorScreenState extends State<SrtEditorScreen> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  List<SubtitleItem> _subtitles = [];

  final ItemScrollController _itemScrollController = ItemScrollController();
  int _currentActiveIndex = -1;

  // 1. CHỌN FILE VIDEO VÀ SRT
  Future<void> _pickFiles() async {
    FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp4', 'mkv', 'srt', 'mov'],
      allowMultiple: true,
    );

    if (result != null) {
      for (var file in result.files) {
        if (file.extension == 'srt') {
          final content = utf8.decode(await File(file.path!).readAsBytes());
          setState(() => _subtitles = SrtParser.parse(content));
        } else {
          _initializeVideo(File(file.path!));
        }
      }
    }
  }

  void _initializeVideo(File file) {
    _videoController = VideoPlayerController.file(file);
    _videoController!.addListener(_videoListener);
    _videoController!.initialize().then((_) {
      setState(() {
        _chewieController = ChewieController(
          videoPlayerController: _videoController!,
          autoPlay: false,
          looping: false,
        );
      });
    });
  }

  // ---
  String _generateSrtContent(List<SubtitleItem> items) {
    StringBuffer sb = StringBuffer();
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      sb.writeln("${i + 1}"); // Số thứ tự
      sb.writeln(
        "${_formatDuration(item.start)} --> ${_formatDuration(item.end)}",
      ); // Thời gian
      sb.writeln(item.text); // Nội dung
      sb.writeln(); // Dòng trống ngăn cách
    }
    return sb.toString();
  }

  // 2. Hàm xử lý: Thực hiện việc lưu file xuống thiết bị
  Future<void> _exportSrt() async {
    // Nếu danh sách rỗng thì không làm gì cả
    if (_subtitles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Chưa có dữ liệu phụ đề để xuất!")),
      );
      return;
    }

    try {
      // Hiển thị loading (Optional)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(" đang xuất file...")));

      // A. Tạo nội dung file
      String content = _generateSrtContent(_subtitles);

      // B. Lấy đường dẫn lưu file (Ví dụ lưu vào thư mục Documents)
      // Lưu ý quan trọng: Trên Android/iOS bạn có thể cần xin quyền ghi file trong AndroidManifest.xml và Info.plist
      Directory? directory;

      if (Platform.isAndroid) {
        // Thường dùng cho Android để dễ tìm file
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists())
          directory = await getExternalStorageDirectory();
      } else {
        // Cho iOS, macOS, Windows...
        directory = await getApplicationDocumentsDirectory();
      }

      final fileName =
          "sub_edited_${DateTime.now().millisecondsSinceEpoch}.srt";
      final file = File('${directory!.path}/$fileName');

      // C. Ghi file với encoding UTF-8
      await file.writeAsString(content, encoding: utf8);

      // D. Thông báo cho người dùng
      ScaffoldMessenger.of(context).hideCurrentSnackBar(); // Ẩn loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Đã lưu file tại: ${file.path}"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      // Xử lý lỗi
      ScaffoldMessenger.of(context).hideCurrentSnackBar(); // Ẩn loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Lỗi khi xuất file: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // 2. LOGIC ĐỒNG BỘ: VIDEO CHẠY -> LIST CUỘN
  void _videoListener() {
    if (_videoController == null || !_videoController!.value.isPlaying) return;

    final currentPos = _videoController!.value.position;
    int index = _subtitles.indexWhere(
      (s) => currentPos >= s.start && currentPos <= s.end,
    );

    if (index != -1 && index != _currentActiveIndex) {
      _currentActiveIndex = index;
      _itemScrollController.scrollTo(
        index: _currentActiveIndex,
        duration: Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
      setState(() {}); // Highlight dòng đang chạy
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Yêu Review - SRT Editor"),
        actions: [
          IconButton(
            icon: Icon(Icons.file_open),
            onPressed: _pickFiles,
            tooltip: "Mở file Video/SRT",
          ),
          // BỔ SUNG NÚT NÀY
          IconButton(
            icon: Icon(Icons.save_alt), // Icon xuất file
            onPressed: _exportSrt, // Gọi hàm xuất file khi nhấn
            tooltip: "Xuất file SRT đã sửa",
          ),
        ],
      ),
      body: Column(
        children: [
          // 50% TRÊN: VIDEO PREVIEW
          Expanded(
            flex: 3,
            child: Container(
              color: Colors.black,
              child: _chewieController != null
                  ? Chewie(controller: _chewieController!)
                  : Center(
                      child: Text(
                        "Chọn Video để bắt đầu",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
            ),
          ),

          Divider(height: 2, color: Colors.blue),

          // 50% DƯỚI: LIST SUBTITLE
          Expanded(
            flex: 7,
            child: _subtitles.isEmpty
                ? Center(child: Text("Chưa có file phụ đề"))
                : ScrollablePositionedList.builder(
                    itemCount: _subtitles.length,
                    itemScrollController: _itemScrollController,
                    itemBuilder: (context, index) {
                      final item = _subtitles[index];
                      bool isActive = index == _currentActiveIndex;

                      return Container(
                        color: isActive ? Colors.blue.withOpacity(0.1) : null,
                        child: ListTile(
                          leading: Text(
                            "${item.id}",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          title: TextField(
                            controller: TextEditingController(text: item.text),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                            ),
                            style: TextStyle(
                              color: isActive ? Colors.blue : Colors.black,
                            ),
                            onTap: () {
                              // LOGIC: SỬA SUB -> JUMP VIDEO & PAUSE
                              _videoController?.pause();
                              _videoController?.seekTo(item.start);
                              setState(() => _currentActiveIndex = index);
                            },
                            onChanged: (val) => item.text = val,
                          ),
                          subtitle: Text(
                            "${_formatDuration(item.start)} --> ${_formatDuration(item.end)}",
                            style: TextStyle(fontSize: 10),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String threeDigits(int n) => n.toString().padLeft(3, "0");
    return "${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))},${threeDigits(d.inMilliseconds.remainder(1000))}";
  }

  @override
  void dispose() {
    _videoController?.removeListener(_videoListener);
    _videoController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }
}
