import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/state/call_controller.dart';
import 'package:golem/state/settings_controller.dart';
import 'package:golem/ui/call_view.dart';
import 'package:golem/ui/error_view.dart';
import 'package:golem/ui/install_view.dart';
import 'package:golem/ui/splash_view.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(callControllerProvider);
    final settings = ref.watch(settingsControllerProvider);
    final profile = ref.watch(callProfileProvider);

    return switch (call.phase) {
      CallPhase.bootstrapping => SplashView(
        profile: profile,
        animate: settings.motionEnabled,
      ),
      CallPhase.install => InstallView(
        profile: profile,
        animate: settings.motionEnabled,
      ),
      CallPhase.failed => ErrorView(
        profile: profile,
        message: call.error ?? 'Unknown error',
      ),
      CallPhase.ready => CallView(),
    };
  }
}
