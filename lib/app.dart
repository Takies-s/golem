import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/state/lab_controller.dart';
import 'package:golem/state/settings_controller.dart';
import 'package:golem/ui/call_view.dart';
import 'package:golem/ui/status_views.dart';

class GolemApp extends ConsumerWidget {
  const GolemApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final lab = ref.watch(labControllerProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Golem',
      theme: LabTheme.light(),
      darkTheme: LabTheme.dark(),
      themeMode: settings.themeMode,
      home: switch (lab.phase) {
        LabPhase.bootstrapping => const SplashView(),
        LabPhase.install => const InstallView(),
        LabPhase.failed => ErrorView(message: lab.error ?? 'Unknown error'),
        LabPhase.ready => const CallView(),
      },
    );
  }
}
