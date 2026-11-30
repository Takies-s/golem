import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/glyphs.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/data/models.dart';
import 'package:golem/golem/golem_expression.dart';
import 'package:golem/golem/golem_profile.dart';
import 'package:golem/golem/golem_view.dart';
import 'package:golem/state/app_controller.dart';
import 'package:golem/ui/golem_drawer.dart';
import 'package:golem/ui/settings_view.dart';

class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key, required this.animate, required this.warming});

  final bool animate;
  final bool warming;

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();
  bool _hasText = false;
  GolemMood _mood = GolemMood.idle;
  Timer? _moodTimer;
  Timer? _idleTimer;
  DateTime _lastActivity = DateTime.now();

  void _noteActivity() {
    _lastActivity = DateTime.now();
    if (_mood == GolemMood.sleepy && mounted) {
      setState(() => _mood = GolemMood.idle);
    }
  }

  void _setMood(GolemMood mood, {Duration? hold}) {
    if (!mounted) return;
    setState(() => _mood = mood);
    _moodTimer?.cancel();
    if (hold != null) {
      _moodTimer = Timer(hold, () {
        if (!mounted) return;
        final sleepy = DateTime.now().difference(_lastActivity) >
            const Duration(seconds: 60);
        setState(() => _mood = sleepy ? GolemMood.sleepy : GolemMood.idle);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _input.addListener(() {
      if (mounted && _hasText != _input.text.isNotEmpty) {
        _hasText = _input.text.isNotEmpty;
        _noteActivity();
        _setMood(_hasText ? GolemMood.curious : GolemMood.idle);
        setState(() {});
      }
    });
    _idleTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || _mood != GolemMood.idle) return;
      if (DateTime.now().difference(_lastActivity) >
          const Duration(seconds: 60)) {
        setState(() => _mood = GolemMood.sleepy);
      }
    });
  }

  @override
  void dispose() {
    _moodTimer?.cancel();
    _idleTimer?.cancel();
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _submit() {
    final text = _input.text.trim();
    if (text.isEmpty || !ref.read(appControllerProvider).canSend) return;
    _input.clear();
    setState(() => _hasText = false);
    ref.read(appControllerProvider).send(text);
  }

  void _useSuggestion(String text) {
    _input.text = text;
    _input.selection = TextSelection.fromPosition(
      TextPosition(offset: text.length),
    );
    setState(() => _hasText = true);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appControllerProvider);

    ref.listen<AppController>(appControllerProvider, (previous, next) {
      final changed = previous == null ||
          previous.messages.length != next.messages.length ||
          previous.sending != next.sending ||
          previous.activeChat?.id != next.activeChat?.id;
      if (changed) _scrollToBottom();

      final chatChanged = previous?.activeChat?.id != next.activeChat?.id;
      final gotError = next.error != null && previous?.error == null;
      final started = next.sending && previous?.sending != true;
      final finished = previous?.sending == true && !next.sending;
      if (chatChanged) {
        _setMood(GolemMood.surprised, hold: const Duration(seconds: 1));
      } else if (gotError) {
        _setMood(GolemMood.confused, hold: const Duration(seconds: 2));
      } else if (finished) {
        _setMood(GolemMood.happy, hold: const Duration(milliseconds: 1100));
      } else if (started) {
        _setMood(GolemMood.thinking);
      }
    });

    return Scaffold(
      drawer: const GolemDrawer(),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _TopBar(app: app, warming: widget.warming),
            Expanded(
              child: app.messages.isEmpty
                  ? _EmptyState(
                      app: app,
                      animate: widget.animate,
                      mood: _mood,
                      hidden: _hasText || app.sending,
                      onSuggestion: _useSuggestion,
                    )
                  : _Conversation(
                      controller: _scroll,
                      messages: app.messages,
                      profile: app.golem,
                      sending: app.sending,
                      animate: widget.animate,
                      mood: _mood,
                    ),
            ),
            _Composer(
              controller: _input,
              focus: _focus,
              app: app,
              warming: widget.warming,
              onSubmit: _submit,
              onStop: () => app.stop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.app, required this.warming});

  final AppController app;
  final bool warming;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 6),
      child: Row(
        children: <Widget>[
          GlyphButton(
            glyph: GolemGlyph.menu,
            semanticLabel: 'Open chat menu',
            onTap: () => Scaffold.of(context).openDrawer(),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Golem',
                  style: GolemType.wordmark.copyWith(
                    color: palette.fg,
                    fontSize: 22,
                  ),
                ),
                Text(
                  warming ? 'Waking up…' : 'On this phone',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GolemType.small.copyWith(color: palette.faint),
                ),
              ],
            ),
          ),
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
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.app,
    required this.animate,
    required this.mood,
    required this.hidden,
    required this.onSuggestion,
  });

  static const _suggestions = <String>[
    'Explain this simply',
    'Make a short plan',
    'Write something',
    'Give me a fresh idea',
  ];

  final AppController app;
  final bool animate;
  final GolemMood mood;
  final bool hidden;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final recent = app.store.chats.take(3).toList(growable: false);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: <Widget>[
          const Spacer(),
          if (!hidden && recent.isNotEmpty)
            Column(
              children: <Widget>[
                for (final chat in recent)
                  _RecentPrompt(
                    title: chat.title,
                    onTap: () => app.openChat(chat),
                  ),
              ],
            ),
          if (!hidden) ...<Widget>[
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final suggestion in _suggestions)
                  _SuggestionChip(
                    label: suggestion,
                    onTap: () => onSuggestion(suggestion),
                  ),
              ],
            ),
          ],
          const Spacer(),
          GolemView(
            profile: app.golem,
            size: 130,
            animate: animate,
            mood: mood,
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _RecentPrompt extends StatelessWidget {
  const _RecentPrompt({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        child: Row(
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: palette.fill,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: GolemGlyphView(
                  glyph: GolemGlyph.search,
                  size: 15,
                  color: palette.muted,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.fg, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);

    return ActionChip(
      label: Text(
        label,
        style: TextStyle(color: palette.fg, fontSize: 12.5),
      ),
      avatar: GolemGlyphView(
        glyph: GolemGlyph.spark,
        size: 13,
        color: palette.accent,
      ),
      backgroundColor: palette.fill,
      side: BorderSide(color: palette.line, width: 0.7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      onPressed: onTap,
    );
  }
}

class _Conversation extends StatelessWidget {
  const _Conversation({
    required this.controller,
    required this.messages,
    required this.profile,
    required this.sending,
    required this.animate,
    required this.mood,
  });

  final ScrollController controller;
  final List<ChatMessage> messages;
  final GolemProfile profile;
  final bool sending;
  final bool animate;
  final GolemMood mood;

  @override
  Widget build(BuildContext context) {
    var lastAssistantIndex = -1;
    for (var i = messages.length - 1; i >= 0; i--) {
      if (messages[i].isAssistant) {
        lastAssistantIndex = i;
        break;
      }
    }

    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: message.isUser
              ? _UserMessage(text: message.content)
              : _AssistantMessage(
                  profile: profile,
                  text: message.content,
                  streaming: sending && index == messages.length - 1,
                  showGolem: index == lastAssistantIndex,
                  animate: animate,
                  mood: mood,
                ),
        );
      },
    );
  }
}

class _UserMessage extends StatelessWidget {
  const _UserMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);

    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: SelectableText(
            text,
            textAlign: TextAlign.right,
            style: GolemType.body.copyWith(
              color: palette.fg,
              fontSize: 15,
              height: 1.45,
            ),
          ),
        ),
      ),
    );
  }
}

class _AssistantMessage extends StatelessWidget {
  const _AssistantMessage({
    required this.profile,
    required this.text,
    required this.streaming,
    required this.showGolem,
    required this.animate,
    required this.mood,
  });

  final GolemProfile profile;
  final String text;
  final bool streaming;
  final bool showGolem;
  final bool animate;
  final GolemMood mood;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showGolem) ...<Widget>[
          GolemView(
            profile: profile,
            size: 72,
            animate: animate,
            mood: mood,
          ),
          const SizedBox(height: 10),
        ],
        SelectableText(
          text,
          style: GolemType.body.copyWith(color: palette.fg, fontSize: 15.5),
        ),
        if (streaming && text.isEmpty) ...<Widget>[
          const SizedBox(height: 5),
          GolemDots(color: palette.accent),
        ],
      ],
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focus,
    required this.app,
    required this.warming,
    required this.onSubmit,
    required this.onStop,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final AppController app;
  final bool warming;
  final VoidCallback onSubmit;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);
    final hasText = controller.text.trim().isNotEmpty;
    final canSubmit = app.canSend && hasText;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
      child: Container(
        decoration: BoxDecoration(
          color: palette.fill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.line, width: 0.7),
        ),
        padding: const EdgeInsets.fromLTRB(10, 8, 9, 9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (warming && !app.sending)
              Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 5),
                child: Text(
                  'Waking your golem… you can type now.',
                  style: GolemType.small.copyWith(color: palette.faint),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                GlyphButton(
                  glyph: GolemGlyph.plus,
                  semanticLabel: 'New chat',
                  size: 38,
                  glyphSize: 18,
                  onTap: () => app.newChat(),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 118),
                    child: TextField(
                      controller: controller,
                      focusNode: focus,
                      maxLines: 4,
                      minLines: 1,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSubmit(),
                      style: GolemType.body.copyWith(color: palette.fg),
                      decoration: InputDecoration(
                        hintText: 'Ask anything…',
                        hintStyle: TextStyle(color: palette.faint),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GlyphButton(
                  glyph: app.sending ? GolemGlyph.stop : GolemGlyph.arrowUp,
                  semanticLabel: app.sending ? 'Stop reply' : 'Send message',
                  size: 38,
                  glyphSize: 18,
                  bordered: app.sending,
                  background: app.sending ? Colors.transparent : palette.accent,
                  color: app.sending ? palette.fg : palette.bg,
                  onTap: app.sending ? onStop : (canSubmit ? onSubmit : null),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
