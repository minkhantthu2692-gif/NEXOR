import 'package:flutter/material.dart';

import '../design_system/design_system.dart';
import 'shell/app_shell.dart';

class NexorApp extends StatelessWidget {
  const NexorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NEXOR',
      debugShowCheckedModeBanner: false,
      theme: NexorTheme.light(),
      darkTheme: NexorTheme.dark(),
      themeMode: ThemeMode.system,
      home: const AppShell(),
    );
  }
}
