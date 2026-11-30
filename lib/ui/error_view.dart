import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/golem/golem_profile.dart';
import 'package:golem/golem/golem_view.dart';
import 'package:golem/state/call_controller.dart';

class ErrorView extends ConsumerWidget {
  const ErrorView({
    super.key,
    required this.profile,
    required this.message,
  });

  final GolemProfile profile;
  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = GolemPalette.of(context);
    final call = ref.watch(callControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 34),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                GolemView(profile: profile, size: 104, animate: false),
                const SizedBox(height: 24),
                Text(
                  'Golem needs a hand',
                  style: GolemType.headline.copyWith(color: palette.fg),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: GolemType.body.copyWith(color: palette.muted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.fg,
                    side: BorderSide(color: palette.line),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => call.retry(),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
