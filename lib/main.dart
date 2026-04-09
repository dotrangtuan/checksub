import 'package:checksub/srt_editor_screen.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CheckSub',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: SrtEditorScreen(),
    );
  }
}
