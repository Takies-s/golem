import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/state/app_controller.dart';
import 'package:golem/state/settings_controller.dart';
import 'package:golem/ui/error_view.dart';
import 'package:golem/ui/home_view.dart';
import 'package:golem/ui/install_view.dart';
import 'package:golem/ui/splash_view.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appControllerProvider);
    final settings = ref.watch(settingsControllerProvider);
    final profile = ref.watch(launchProfileProvider);

    return switch (app.phase) {
      AppPhase.bootstrapping => SplashView(
        profile: profile,
        animate: settings.motionEnabled,
      ),
      AppPhase.install => InstallView(
        profile: profile,
        animate: settings.motionEnabled,
      ),
      AppPhase.warming || AppPhase.ready => HomeView(
        animate: settings.motionEnabled,
        warming: app.phase == AppPhase.warming,
      ),
      AppPhase.failed => ErrorView(
        profile: profile,
        message: app.error ?? 'Unknown error',
      ),
    };
  }
}
