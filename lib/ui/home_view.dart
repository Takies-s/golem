import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:golem/core/glyphs.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/data/models.dart';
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
  final ScrollController _scroll = ScrollController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _input.addListener(() {
      if (mounted && _hasText != _input.text.isNotEmpty) {
        setState(() => _hasText = _input.text.isNotEmpty);
      }
    });
  }

  @override
  void dispose() {
    _input.dispose();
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

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appControllerProvider);

    ref.listen<AppController>(appControllerProvider, (previous, next) {
      final changed = previous == null ||
          previous.messages.length != next.messages.length ||
          previous.sending != next.sending ||
          previous.activeChat?.id != next.activeChat?.id;
      if (changed) _scrollToBottom();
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
                      profile: app.golem,
                      animate: widget.animate,
                      hidden: _hasText || app.sending,
                    )
                  : _Conversation(
                      controller: _scroll,
                      messages: app.messages,
                      profile: app.golem,
                      sending: app.sending,
                      animate: widget.animate,
                    ),
            ),
            _Composer(
              controller: _input,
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
                  app.golem.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GolemType.titleMedium.copyWith(color: palette.fg),
                ),
                if (warming)
                  Text(
                    'Waking up…',
                    style: GolemType.small.copyWith(color: palette.faint),
                  ),
              ],
            ),
          ),
          GlyphButton(
            glyph: GolemGlyph.plus,
            semanticLabel: 'New chat',
            onTap: () => app.newChat(),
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
    required this.profile,
    required this.animate,
    required this.hidden,
  });

  final GolemProfile profile;
  final bool animate;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: <Widget>[
          const Spacer(),
          Text(
            'Ask anything.',
            textAlign: TextAlign.center,
            style: GolemType.display.copyWith(color: palette.fg),
          ),
          const SizedBox(height: 12),
          Text(
            'It stays on this phone.',
            textAlign: TextAlign.center,
            style: GolemType.body.copyWith(color: palette.muted),
          ),
          const Spacer(),
          if (!hidden)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: GolemView(
                profile: profile,
                size: 148,
                animate: animate,
              ),
            ),
        ],
      ),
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
  });

  final ScrollController controller;
  final List<ChatMessage> messages;
  final GolemProfile profile;
  final bool sending;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        if (sending)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: GolemView(
              profile: profile,
              size: 88,
              animate: animate,
              interactive: false,
            ),
          ),
        Expanded(
          child: ListView.builder(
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
                      ),
              );
            },
          ),
        ),
      ],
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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            color: palette.fill,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: palette.line, width: 0.7),
          ),
          child: SelectableText(
            text,
            style: GolemType.body.copyWith(color: palette.fg, fontSize: 15),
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
  });

  final GolemProfile profile;
  final String text;
  final bool streaming;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GolemView(
          profile: profile,
          size: 30,
          animate: false,
          interactive: false,
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SelectableText(
                text,
                style: GolemType.body.copyWith(color: palette.fg, fontSize: 15.5),
              ),
              if (streaming && text.isEmpty) ...<Widget>[
                const SizedBox(height: 5),
                GolemDots(color: palette.muted),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.app,
    required this.warming,
    required this.onSubmit,
    required this.onStop,
  });

  final TextEditingController controller;
  final AppController app;
  final bool warming;
  final VoidCallback onSubmit;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);
    final hasText = controller.text.trim().isNotEmpty;
    final canSubmit = app.canSend && hasText;

    return Container(
      decoration: BoxDecoration(
        color: palette.bg,
        border: Border(top: BorderSide(color: palette.line, width: 0.7)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 10, 14, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (warming && !app.sending)
            Padding(
              padding: const EdgeInsets.only(bottom: 7, left: 3),
              child: Text(
                'Waking your golem… you can type now.',
                style: GolemType.small.copyWith(color: palette.faint),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 124),
                  child: TextField(
                    controller: controller,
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
              const SizedBox(width: 10),
              GlyphButton(
                glyph: app.sending ? GolemGlyph.stop : GolemGlyph.arrowUp,
                semanticLabel: app.sending ? 'Stop reply' : 'Send message',
                size: 42,
                glyphSize: 19,
                bordered: app.sending,
                background: app.sending ? Colors.transparent : palette.fg,
                color: app.sending ? palette.fg : palette.bg,
                onTap: app.sending
                    ? onStop
                    : (canSubmit ? onSubmit : null),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
