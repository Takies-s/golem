import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/app/app_shell.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/state/settings_controller.dart';

class GolemApp extends ConsumerWidget {
  const GolemApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Golem',
      theme: GolemTheme.light(),
      darkTheme: GolemTheme.dark(),
      themeMode: settings.themeMode,
      home: const AppShell(),
    );
  }
}
