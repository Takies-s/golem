import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/glyphs.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/engine/model_controller.dart';
import 'package:golem/state/app_controller.dart';
import 'package:golem/state/settings_controller.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = GolemPalette.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final app = ref.watch(appControllerProvider);

    return Scaffold(
      appBar: AppBar(
        leading: GlyphButton(
          glyph: GolemGlyph.back,
          semanticLabel: 'Back',
          onTap: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Settings',
          style: GolemType.titleMedium.copyWith(color: palette.fg),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 36),
        children: <Widget>[
          _SectionLabel('Appearance'),
          for (final option in <ThemeMode>[
            ThemeMode.system,
            ThemeMode.light,
            ThemeMode.dark,
          ])
            ListTile(
              title: Text(_themeName(option)),
              trailing: settings.themeMode == option
                  ? GolemGlyphView(
                      glyph: GolemGlyph.check,
                      size: 18,
                      color: palette.fg,
                    )
                  : null,
              onTap: () => settings.setThemeMode(option),
            ),
          const Divider(height: 26),
          _SectionLabel('Golem'),
          SwitchListTile(
            title: const Text('Gentle floating'),
            subtitle: const Text('A slow drift and an occasional blink.'),
            value: settings.motionEnabled,
            activeThumbColor: palette.fg,
            activeTrackColor: palette.fillStrong,
            onChanged: (value) => settings.setMotion(value),
          ),
          const Divider(height: 26),
          _SectionLabel('Model'),
          ListTile(
            title: const Text('On-device brain'),
            subtitle: Text(_modelStatus(app.engine.status)),
          ),
          ListTile(
            title: const Text('Uninstall model'),
            subtitle:
                const Text('Frees about 1.6 GB. You can install it again.'),
            onTap: () async {
              final confirmed = await _confirm(
                context,
                'Uninstall the model?',
                'Golem will need to download it again before chatting.',
              );
              if (confirmed == true && context.mounted) {
                await app.uninstallModel();
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
          const Divider(height: 26),
          _SectionLabel('Data'),
          ListTile(
            title: const Text('Delete all chats'),
            subtitle: const Text('Removes every conversation from this phone.'),
            onTap: () async {
              final confirmed = await _confirm(
                context,
                'Delete every chat?',
                'This cannot be undone.',
              );
              if (confirmed == true) await app.deleteEverything();
            },
          ),
          const Divider(height: 26),
          _SectionLabel('Diagnostics'),
          ListTile(
            title: const Text('Last raw reply'),
            subtitle: Text(
              app.lastRawReply ?? 'Nothing yet',
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Divider(height: 26),
          _SectionLabel('About'),
          const ListTile(
            title: Text('Golem'),
            subtitle: Text('Version 0.1.7'),
          ),
          ListTile(
            title: const Text('Privacy'),
            subtitle: const Text(
              'Chats never leave the phone. The model is downloaded once.',
            ),
            enabled: false,
          ),
        ],
      ),
    );
  }

  static String _themeName(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Follow device',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  static String _modelStatus(EngineStatus status) => switch (status) {
    EngineStatus.ready => 'Qwen2.5 1.5B · installed',
    EngineStatus.installing => 'Downloading…',
    EngineStatus.warming => 'Waking up…',
    EngineStatus.needsInstall => 'Not installed',
    EngineStatus.failed => 'Needs attention',
    EngineStatus.checking ||
    EngineStatus.idle =>
      'Checking…',
  };

  static Future<bool?> _confirm(
    BuildContext context,
    String title,
    String body,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Text(
        text.toUpperCase(),
        style: GolemType.label.copyWith(color: palette.faint),
      ),
    );
  }
}
