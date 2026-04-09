import 'package:flutter/material.dart';
import 'subtitle_item.dart';
import 'srt_utils.dart';

class SubtitleTile extends StatefulWidget {
  final SubtitleItem item;
  final bool isActive;
  final Function(String) onChanged;
  final VoidCallback onTap;
  final VoidCallback? onVoicePressed;

  const SubtitleTile({
    required this.item,
    required this.isActive,
    required this.onChanged,
    required this.onTap,
    this.onVoicePressed,
    Key? key,
  }) : super(key: key);

  @override
  _SubtitleTileState createState() => _SubtitleTileState();
}

class _SubtitleTileState extends State<SubtitleTile> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    // Khởi tạo controller một lần duy nhất
    _controller = TextEditingController(text: widget.item.text);
  }

  @override
  void didUpdateWidget(SubtitleTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Nếu text từ bên ngoài thay đổi (ví dụ do undo/redo), cập nhật lại controller
    if (widget.item.text != _controller.text) {
      _controller.text = widget.item.text;
      // Giữ con trỏ ở cuối nếu cần
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose(); // Luôn giải phóng bộ nhớ
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: widget.isActive ? Colors.blue.withOpacity(0.1) : null,
      child: ListTile(
        leading: CircleAvatar(
          radius: 15,
          backgroundColor: widget.isActive ? Colors.blue : Colors.grey,
          child: Text(
            "${widget.item.id}",
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
        title: TextField(
          controller: _controller, // Sử dụng controller cố định
          autofocus: widget.isActive,
          onChanged: (value) {
            widget.onChanged(value);
          },
          onTap: widget.onTap,
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: "Nhập phụ đề...",
            suffixIcon: IconButton(
              icon: Icon(
                Icons.mic, // Hoặc Icons.settings_voice nếu bạn thích
                color: widget.isActive ? Colors.blue : Colors.grey[600],
              ),
              onPressed: widget.onVoicePressed, // Xử lý khi nhấn vào icon
            ),
          ),
          style: TextStyle(
            color: widget.isActive ? Colors.blue : Colors.black,
            fontWeight: widget.isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Text(
          "${SrtUtils.formatDuration(widget.item.start)} --> ${SrtUtils.formatDuration(widget.item.end)}",
          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
        ),
      ),
    );
  }
}
