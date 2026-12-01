import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/emotion.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/engine/model_controller.dart';
import 'package:golem/state/lab_controller.dart';
import 'package:golem/state/settings_controller.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = LabPalette.of(context);
    final settings = ref.watch(settingsControllerProvider);
    final lab = ref.watch(labControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: palette.bg,
        foregroundColor: palette.fg,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
        children: <Widget>[
          _Label('Appearance'),
          for (final mode in ThemeMode.values)
            ListTile(
              title: Text(_modeName(mode)),
              trailing: settings.themeMode == mode
                  ? Icon(Icons.check, color: palette.accent)
                  : null,
              onTap: () => settings.setThemeMode(mode),
            ),
          SwitchListTile(
            title: const Text('Gentle motion'),
            subtitle: const Text('Slow floating and occasional blinks.'),
            value: settings.motionEnabled,
            onChanged: settings.setMotion,
          ),
          const Divider(),
          _Label('Model'),
          ListTile(
            title: const Text('On-device brain'),
            subtitle: Text(_status(lab.engine.status)),
          ),
          ListTile(
            title: const Text('Uninstall model'),
            subtitle: const Text('Frees about 1.6 GB.'),
            onTap: lab.uninstallModel,
          ),
          const Divider(),
          _Label('Expression lab'),
          ListTile(
            title: const Text('Face vocabulary'),
            subtitle: Text(
              BlobFeeling.values.map((f) => f.id).join(' · '),
            ),
          ),
          ListTile(
            title: const Text('Body manual'),
            subtitle: Text(bodyManual),
          ),
          ListTile(
            title: const Text('Clear conversation'),
            onTap: lab.clearHistory,
          ),
          const Divider(),
          _Label('Diagnostics'),
          ListTile(
            title: const Text('Last raw model reply'),
            subtitle: Text(
              lab.lastRaw ?? 'Nothing yet',
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  static String _modeName(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Follow system',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  static String _status(EngineStatus status) => switch (status) {
    EngineStatus.ready => 'Qwen2.5 1.5B · installed',
    EngineStatus.installing => 'Downloading…',
    EngineStatus.warming => 'Waking up…',
    EngineStatus.needsInstall => 'Not installed',
    EngineStatus.failed => 'Needs attention',
    _ => 'Checking…',
  };
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = LabPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: palette.faint,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
