import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/emotion.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/golem/blob_view.dart';
import 'package:golem/state/lab_controller.dart';
import 'package:golem/state/settings_controller.dart';
import 'package:golem/ui/settings_view.dart';

class CallView extends ConsumerStatefulWidget {
  const CallView({super.key});

  @override
  ConsumerState<CallView> createState() => _CallViewState();
}

class _CallViewState extends ConsumerState<CallView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = LabPalette.of(context);
    final lab = ref.watch(labControllerProvider);
    final motion = ref.watch(settingsControllerProvider).motionEnabled;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              Theme.of(context).brightness == Brightness.dark
                  ? 'assets/art/background_dark.png'
                  : 'assets/art/background_light.png',
            ),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
              child: Row(
                children: <Widget>[
                  Text(
                    'Golem',
                    style: LabType.wordmark.copyWith(color: palette.fg),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Faces',
                    icon: const Icon(Icons.face_outlined),
                    color: palette.muted,
                    onPressed: () => _showFaces(context, lab),
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    icon: const Icon(Icons.tune),
                    color: palette.muted,
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SettingsView(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      _Orb(lab: lab, pulse: _pulse, motion: motion),
                      const SizedBox(height: 26),
                      Text(
                        _status(lab),
                        style: LabType.display.copyWith(color: palette.fg),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          _body(lab),
                          style: LabType.body.copyWith(color: palette.muted),
                          textAlign: TextAlign.center,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'face: ${lab.feeling.id}',
                        style: LabType.small.copyWith(color: palette.faint),
                      ),
                      if (lab.error != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            lab.error!,
                            style: LabType.small.copyWith(
                              color: const Color(0xFFE06A6A),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
              child: lab.callActive
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: <Widget>[
                        IconButton.filledTonal(
                          tooltip: lab.muted ? 'Unmute' : 'Mute',
                          icon: Icon(
                            lab.muted ? Icons.mic_off : Icons.mic,
                          ),
                          iconSize: 26,
                          onPressed: lab.toggleMute,
                        ),
                        IconButton.filled(
                          tooltip: lab.listening ? 'Stop' : 'Talk',
                          icon: const Icon(Icons.mic),
                          iconSize: 30,
                          style: IconButton.styleFrom(
                            minimumSize: const Size(72, 72),
                          ),
                          onPressed:
                              lab.listening ? lab.stopListening : lab.startListening,
                        ),
                        IconButton.filledTonal(
                          tooltip: 'End call',
                          icon: const Icon(Icons.call_end),
                          iconSize: 26,
                          onPressed: lab.endCall,
                        ),
                      ],
                    )
                  : SizedBox(
                      width: 220,
                      child: FilledButton(
                        onPressed: lab.speechReady ? lab.startCall : null,
                        child: Text(
                          lab.speechReady ? 'Start call' : 'Mic unavailable',
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  void _showFaces(BuildContext context, LabController lab) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        final palette = LabPalette.of(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Face lab',
                  style: LabType.wordmark.copyWith(color: palette.fg),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap a feeling to preview it on the blob.',
                  style: LabType.small.copyWith(color: palette.muted),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final feeling in BlobFeeling.values)
                      ChoiceChip(
                        label: Text(feeling.id),
                        selected: lab.feeling == feeling,
                        onSelected: (_) {
                          lab.previewFeeling(feeling);
                          Navigator.of(context).pop();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _status(LabController lab) {
    if (!lab.callActive) return 'Ready when you are';
    return switch (lab.state) {
      LabState.idle => 'Tap to talk',
      LabState.listening => 'Listening…',
      LabState.thinking => 'Thinking…',
      LabState.speaking => 'Speaking…',
    };
  }

  static String _body(LabController lab) {
    if (!lab.callActive) {
      return 'A little blob you can talk to. Its face is the experiment.';
    }
    return switch (lab.state) {
      LabState.listening =>
        lab.heard.isEmpty ? 'Go ahead, I’m listening.' : lab.heard,
      LabState.thinking => 'One moment…',
      LabState.speaking => lab.reply,
      LabState.idle =>
        lab.reply.isEmpty ? 'Say something when you’re ready.' : lab.reply,
    };
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.lab, required this.pulse, required this.motion});

  final LabController lab;
  final Animation<double> pulse;
  final bool motion;

  @override
  Widget build(BuildContext context) {
    final palette = LabPalette.of(context);
    final active = lab.callActive && lab.state != LabState.idle;

    return SizedBox(
      width: 250,
      height: 250,
      child: AnimatedBuilder(
        animation: pulse,
        builder: (context, _) {
          final wave = math.sin(pulse.value * 2 * math.pi);
          final scale = active && motion
              ? 1.0 + wave * 0.03 + lab.level * 0.06
              : 1.0;
          return Transform.scale(
            scale: scale,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.accent.withValues(alpha: active ? 0.32 : 0.10),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: BlobView(
                  feeling: lab.feeling,
                  size: 186,
                  animate: motion,
                  color: palette.blob,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
