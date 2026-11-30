import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/glyphs.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/engine/model_controller.dart';
import 'package:golem/golem/golem_profile.dart';
import 'package:golem/golem/golem_view.dart';
import 'package:golem/state/call_controller.dart';

class InstallView extends ConsumerWidget {
  const InstallView({super.key, required this.profile, required this.animate});

  final GolemProfile profile;
  final bool animate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = GolemPalette.of(context);
    final call = ref.watch(callControllerProvider);
    final engine = call.engine;
    final installing = engine.status == EngineStatus.installing;
    final failed = engine.status == EngineStatus.failed;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 26, 28, 30),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 56),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      'Golem',
                      style: GolemType.wordmark.copyWith(color: palette.fg),
                    ),
                    const SizedBox(height: 30),
                    GolemView(profile: profile, size: 132, animate: animate),
                    const SizedBox(height: 34),
                    Text(
                      'One download. Then it stays here.',
                      textAlign: TextAlign.center,
                      style: GolemType.headline.copyWith(color: palette.fg),
                    ),
                    const SizedBox(height: 14),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 390),
                      child: Text(
                        'Golem needs its small brain before it can talk. The '
                        'model is about 1.6 GB. Keep this screen open while it '
                        'downloads; after that, calls work without internet.',
                        textAlign: TextAlign.center,
                        style: GolemType.body.copyWith(color: palette.muted),
                      ),
                    ),
                    const SizedBox(height: 34),
                    if (installing) ...<Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: engine.progress / 100,
                          minHeight: 3,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${engine.progress}%  ·  downloading model',
                        style: GolemType.small.copyWith(color: palette.muted),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'This only happens once.',
                        style: GolemType.small.copyWith(color: palette.faint),
                      ),
                    ] else ...<Widget>[
                      SizedBox(
                        width: 220,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.fg,
                            foregroundColor: palette.bg,
                            disabledBackgroundColor: palette.fillStrong,
                            disabledForegroundColor: palette.faint,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () => call.install(),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text(failed ? 'Try again' : 'Install model'),
                              if (!failed) ...<Widget>[
                                const SizedBox(width: 8),
                                GolemGlyphView(
                                  glyph: GolemGlyph.chevronRight,
                                  size: 17,
                                  color: palette.bg,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (failed) ...<Widget>[
                        const SizedBox(height: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: Text(
                            engine.error ?? 'Something went wrong.',
                            textAlign: TextAlign.center,
                            style: GolemType.small.copyWith(color: palette.muted),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        'Qwen2.5 1.5B  ·  brain and voice stay on device',
                        style: GolemType.small.copyWith(color: palette.faint),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
