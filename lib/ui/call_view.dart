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
                        Listener(
                          onPointerDown: (_) => lab.holdStart(),
                          onPointerUp: (_) => lab.holdEnd(),
                          onPointerCancel: (_) => lab.holdEnd(),
                          child: _Orb(
                            lab: lab,
                            pulse: _pulse,
                            motion: motion,
                          ),
                        ),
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
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    Text(
                      lab.callActive
                          ? 'Hold the blob to talk'
                          : 'Hold the blob to begin',
                      style: LabType.small.copyWith(color: palette.muted),
                    ),
                    if (lab.callActive) ...<Widget>[
                      IconButton.filledTonal(
                        tooltip: lab.muted ? 'Unmute' : 'Mute',
                        icon: Icon(lab.muted ? Icons.mic_off : Icons.mic),
                        iconSize: 24,
                        onPressed: lab.toggleMute,
                      ),
                      IconButton.filledTonal(
                        tooltip: 'End call',
                        icon: const Icon(Icons.call_end),
                        iconSize: 24,
                        onPressed: lab.endCall,
                      ),
                    ],
                  ],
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
      LabState.idle => 'Hold to talk',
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
        lab.heard.isEmpty ? 'Listening while you hold…' : lab.heard,
      LabState.thinking => 'One moment…',
      LabState.speaking => lab.reply,
      LabState.idle =>
        lab.reply.isEmpty ? 'Say something when you’re ready.' : lab.reply,
    };
  }
}

class _Orb extends StatefulWidget {
  const _Orb({
    required this.lab,
    required this.pulse,
    required this.motion,
  });

  final LabController lab;
  final AnimationController pulse;
  final bool motion;

  @override
  State<_Orb> createState() => _OrbState();
}

class _OrbState extends State<_Orb> {
  // Crossfades the ring in and out instead of snapping when a call starts
  // or ends; settled states stop the pulse ticker to save battery.
  double _activeT = 0;
  double _smoothLevel = 0;

  @override
  Widget build(BuildContext context) {
    final palette = LabPalette.of(context);
    final active = widget.lab.callActive && widget.lab.state != LabState.idle;
    final target = active && widget.motion ? 1.0 : 0.0;

    return SizedBox(
      width: 250,
      height: 250,
      child: AnimatedBuilder(
        animation: widget.pulse,
        builder: (context, _) {
          _activeT += (target - _activeT) * 0.10;
          if ((target - _activeT).abs() < 0.002) _activeT = target;
          _smoothLevel +=
              (widget.lab.level.clamp(0.0, 1.0) - _smoothLevel) * 0.25;

          final settled = _activeT == 0;
          if (settled && widget.pulse.isAnimating) {
            widget.pulse.stop();
          } else if (!settled && !widget.pulse.isAnimating) {
            widget.pulse.repeat();
          }

          final wave = math.sin(widget.pulse.value * 2 * math.pi);
          final scale =
              1.0 + (wave * 0.03 + _smoothLevel * 0.06) * _activeT;
          return Transform.scale(
            scale: scale,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.accent.withValues(
                    alpha: 0.10 + 0.22 * _activeT,
                  ),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: BlobView(
                  feeling: widget.lab.feeling,
                  size: 186,
                  animate: widget.motion,
                  color: palette.blob,
                  holding: widget.lab.holding,
                  speaking: widget.lab.speaking,
                  level: widget.lab.level,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
