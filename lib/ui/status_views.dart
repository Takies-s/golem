import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/engine/model_controller.dart';
import 'package:golem/golem/blob_view.dart';
import 'package:golem/core/emotion.dart';
import 'package:golem/state/lab_controller.dart';

class SplashView extends ConsumerWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = LabPalette.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Image.asset(
              'assets/art/logo.png',
              width: 150,
              height: 150,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 18),
            Text('Golem', style: LabType.wordmark.copyWith(color: palette.fg)),
            const SizedBox(height: 8),
            Text(
              'An expression lab',
              style: LabType.small.copyWith(color: palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class InstallView extends ConsumerWidget {
  const InstallView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = LabPalette.of(context);
    final lab = ref.watch(labControllerProvider);
    final engine = lab.engine;
    final installing = engine.status == EngineStatus.installing;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                BlobView(
                  feeling: BlobFeeling.curious,
                  size: 132,
                  color: palette.blob,
                ),
                const SizedBox(height: 28),
                Text(
                  'One download',
                  style: LabType.display.copyWith(color: palette.fg),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'The model is about 1.6 GB. After it installs, the brain '
                  'and voice stay on your phone.',
                  style: LabType.body.copyWith(color: palette.muted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                if (installing)
                  Column(
                    children: <Widget>[
                      LinearProgressIndicator(value: engine.progress / 100),
                      const SizedBox(height: 10),
                      Text(
                        '${engine.progress}%',
                        style: LabType.small.copyWith(color: palette.muted),
                      ),
                    ],
                  )
                else
                  FilledButton(
                    onPressed: lab.install,
                    child: const Text('Install model'),
                  ),
                if (lab.error != null) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(
                    lab.error!,
                    style: LabType.small.copyWith(color: palette.muted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ErrorView extends ConsumerWidget {
  const ErrorView({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = LabPalette.of(context);
    final lab = ref.watch(labControllerProvider);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              BlobView(feeling: BlobFeeling.confused, size: 104, color: palette.blob),
              const SizedBox(height: 22),
              Text(
                'Golem needs a hand',
                style: LabType.display.copyWith(color: palette.fg),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: LabType.body.copyWith(color: palette.muted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton(onPressed: lab.retry, child: const Text('Try again')),
            ],
          ),
        ),
      ),
    );
  }
}
