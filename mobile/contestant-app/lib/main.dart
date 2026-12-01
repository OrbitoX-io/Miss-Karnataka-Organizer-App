import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  runApp(const ProviderScope(child: MissKarnatakaApp()));
}

class MissKarnatakaApp extends StatelessWidget {
  const MissKarnatakaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Miss Karnataka',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFFC9A24D),
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(
          child: Text('Miss Karnataka — API-First Mobile Skeleton'),
        ),
      ),
    );
  }
}
