import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/glyphs.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/golem/golem_view.dart';
import 'package:golem/state/call_controller.dart';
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
    final palette = GolemPalette.of(context);
    final call = ref.watch(callControllerProvider);
    final settings = ref.watch(settingsControllerProvider);
    final muted = call.muted;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 0),
              child: Row(
                children: <Widget>[
                  Text(
                    'Golem',
                    style: GolemType.wordmark.copyWith(
                      color: palette.fg,
                      fontSize: 22,
                    ),
                  ),
                  const Spacer(),
                  GlyphButton(
                    glyph: GolemGlyph.sliders,
                    semanticLabel: 'Settings',
                    onTap: () {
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
                      _CallOrb(call: call, pulse: _pulse),
                      const SizedBox(height: 26),
                      Text(
                        _statusText(call),
                        textAlign: TextAlign.center,
                        style: GolemType.headline.copyWith(color: palette.fg),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30),
                        child: Text(
                          _bodyText(call),
                          textAlign: TextAlign.center,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: GolemType.body.copyWith(color: palette.muted),
                        ),
                      ),
                      if (call.error != null) ...<Widget>[
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          child: Text(
                            call.error!,
                            textAlign: TextAlign.center,
                            style: GolemType.small.copyWith(
                              color: const Color(0xFFE06A6A),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  if (call.callActive) ...<Widget>[
                    GlyphButton(
                      glyph: muted ? GolemGlyph.close : GolemGlyph.mic,
                      semanticLabel: muted ? 'Unmute' : 'Mute',
                      onTap: call.toggleMute,
                      size: 52,
                      glyphSize: 23,
                    ),
                    GlyphButton(
                      glyph: GolemGlyph.plus,
                      semanticLabel:
                          call.listening ? 'Stop listening' : 'Talk',
                      onTap: call.listening ? call.stopListening : call.startListening,
                      size: 64,
                      glyphSize: 26,
                      background: palette.accent,
                      color: palette.bg,
                    ),
                    GlyphButton(
                      glyph: GolemGlyph.close,
                      semanticLabel: 'End call',
                      onTap: call.endCall,
                      size: 52,
                      glyphSize: 23,
                      background: palette.fillStrong,
                    ),
                  ] else
                    SizedBox(
                      width: 220,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.accent,
                          foregroundColor: palette.bg,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: call.speechReady ? call.startCall : null,
                        child: Text(
                          call.speechReady ? 'Start call' : 'Mic unavailable',
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (!settings.motionEnabled)
              const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  static String _statusText(CallController call) {
    if (!call.callActive) return 'Ready when you are';
    return switch (call.state) {
      CallState.idle => 'Tap to talk',
      CallState.listening => 'Listening…',
      CallState.thinking => 'Thinking…',
      CallState.speaking => 'Speaking…',
    };
  }

  static String _bodyText(CallController call) {
    if (!call.callActive) {
      return 'A little golem that listens, thinks, and speaks back.';
    }
    return switch (call.state) {
      CallState.listening => call.heard.isEmpty
          ? 'Go ahead, I’m listening.'
          : call.heard,
      CallState.thinking => 'One moment…',
      CallState.speaking => call.reply,
      CallState.idle => call.reply.isEmpty
          ? 'Say something when you’re ready.'
          : call.reply,
    };
  }
}

class _CallOrb extends StatelessWidget {
  const _CallOrb({required this.call, required this.pulse});

  final CallController call;
  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);
    final active = call.callActive && call.state != CallState.idle;

    return SizedBox(
      width: 240,
      height: 240,
      child: AnimatedBuilder(
        animation: pulse,
        builder: (context, _) {
          final wave = math.sin(pulse.value * 2 * math.pi);
          final scale = active ? 1.0 + wave * 0.035 + call.level * 0.06 : 1.0;
          return Transform.scale(
            scale: scale,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.accent.withValues(alpha: active ? 0.35 : 0.12),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: GolemView(
                  profile: call.profile,
                  size: 176,
                  mood: call.mood,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
