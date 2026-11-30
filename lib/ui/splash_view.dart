import 'package:flutter/material.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/golem/golem_profile.dart';
import 'package:golem/golem/golem_view.dart';

class SplashView extends StatelessWidget {
  const SplashView({super.key, required this.profile, required this.animate});

  final GolemProfile profile;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              GolemView(profile: profile, size: 128, animate: animate),
              const SizedBox(height: 18),
              Text('Golem', style: GolemType.wordmark.copyWith(color: palette.fg)),
              const SizedBox(height: 8),
              Text(
                'A little voice that stays on your phone',
                style: GolemType.small.copyWith(color: palette.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
