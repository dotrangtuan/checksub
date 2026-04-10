import 'dart:io';
import 'dart:convert';
import 'package:checksub/srt_parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:file_picker/file_picker.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

// Import các file vừa tách
import 'subtitle_item.dart';
import 'srt_utils.dart';
import 'subtitle_tile.dart'; // Đảm bảo parser của bạn vẫn ở đây

class SrtEditorScreen extends StatefulWidget {
  @override
  _SrtEditorScreenState createState() => _SrtEditorScreenState();
}

class _SrtEditorScreenState extends State<SrtEditorScreen> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  List<SubtitleItem> _subtitles = [];
  int _currentActiveIndex = -1;
  String _currentSubText = "";
  bool _isClickingSubtitle = false; // Biến để tránh xung đột
  bool _oldIsPlaying = false;

  // Logic chọn file
  Future<void> _pickFiles() async {
    FilePickerResult? result = await FilePicker.pickFiles(
      // Lưu ý: bản mới dùng .platform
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
    _videoController?.dispose();
    _chewieController?.dispose();
    _videoController = VideoPlayerController.file(file)
      ..addListener(_videoListener);
    _videoController!.initialize().then((_) {
      _oldIsPlaying = _videoController!.value.isPlaying;
      setState(() {
        _chewieController = ChewieController(
          videoPlayerController: _videoController!,
          autoPlay: false,
          showSubtitles: false,
        );
      });
    });
  }

  void _videoListener() {
    if (_videoController == null) return;

    final bool currentlyPlaying = _videoController!.value.isPlaying;

    // Nếu trạng thái Play/Pause thay đổi, chứng tỏ người dùng vừa bấm nút
    if (currentlyPlaying != _oldIsPlaying) {
      _oldIsPlaying = currentlyPlaying;
      _isClickingSubtitle =
          false; // Reset lại trạng thái click subtitle khi người dùng bấm play/pause
    }

    if (_isClickingSubtitle) {
      // Nếu đang click vào subtitle, không tự động cập nhật
      return;
    }

    final pos = _videoController!.value.position.inMilliseconds;
    int index = _subtitles.indexWhere(
      (s) => pos >= s.start.inMilliseconds && pos <= s.end.inMilliseconds,
    );
    if (index != -1) {
      if (kDebugMode) {
        print("onCh listener $index - $pos");
      }
      setState(() {
        _currentActiveIndex = index;
        _currentSubText = _subtitles[index].text;
      });
    } else {
      setState(() {
        _currentSubText = "";
      });
    }
  }

  Future<void> _exportSrt() async {
    if (_subtitles.isEmpty) return;
    try {
      final path = await SrtUtils.getExportPath();
      final file = File(path);
      await file.writeAsString(
        SrtUtils.generateSrtContent(_subtitles),
        encoding: utf8,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Lưu tại: $path"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("SRT Editor Pro"),
        actions: [
          IconButton(icon: Icon(Icons.file_open), onPressed: _pickFiles),
          IconButton(icon: Icon(Icons.save_alt), onPressed: _exportSrt),
        ],
      ),
      body: Column(
        children: [
          _buildVideoPlayer(),
          Divider(height: 2, color: Colors.blue, thickness: 2),
          _buildSubtitleList(),
        ],
      ),
    );
  }

  Widget _buildVideoPlayer() {
    return Expanded(
      flex: 3,
      child: Container(
        color: Colors.black,
        child: _chewieController != null
            ? Stack(
                alignment: Alignment.center,
                children: [
                  Chewie(controller: _chewieController!),
                  if (_currentSubText.isNotEmpty) _buildOverlaySub(),
                ],
              )
            : Center(
                child: Text(
                  "Chọn Video để bắt đầu",
                  style: TextStyle(color: Colors.white),
                ),
              ),
      ),
    );
  }

  Widget _buildOverlaySub() {
    return Positioned(
      bottom: 162,
      left: 20,
      right: 20,
      child: IgnorePointer(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.7),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            _currentSubText,
            style: TextStyle(color: Colors.white, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildSubtitleList() {
    return Expanded(
      flex: 7,
      child: _subtitles.isEmpty
          ? Center(child: Text("Chưa có phụ đề"))
          : ScrollablePositionedList.builder(
              itemCount: _subtitles.length,
              itemBuilder: (context, index) => SubtitleTile(
                item: _subtitles[index],
                isActive: index == _currentActiveIndex,
                onChanged: (val) {
                  _subtitles[index].text = val;
                  if (index == _currentActiveIndex) {
                    setState(() => _currentSubText = val);
                  }
                },
                onTap: () {
                  _isClickingSubtitle =
                      true; // Đánh dấu đang click vào subtitle
                  setState(() {
                    _currentActiveIndex = index;
                    _currentSubText = _subtitles[index].text;
                  });
                  if (kDebugMode) {
                    print(
                      "onChanged: $index - ${_subtitles[index].start} - ${_subtitles[index].text}",
                    );
                  }
                  _videoController?.pause();
                  _videoController?.seekTo(_subtitles[index].start);
                },
              ),
            ),
    );
  }

  @override
  void dispose() {
    _videoController?.removeListener(_videoListener);
    _videoController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }
}
