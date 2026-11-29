import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:golem/core/glyphs.dart';
import 'package:golem/core/theme.dart';
import 'package:golem/data/models.dart';
import 'package:golem/golem/golem_view.dart';
import 'package:golem/state/app_controller.dart';

class GolemDrawer extends ConsumerStatefulWidget {
  const GolemDrawer({super.key});

  @override
  ConsumerState<GolemDrawer> createState() => _GolemDrawerState();
}

class _GolemDrawerState extends ConsumerState<GolemDrawer> {
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = GolemPalette.of(context);
    final app = ref.watch(appControllerProvider);
    final width = MediaQuery.sizeOf(context).width * 0.86;

    return Drawer(
      width: width > 360 ? 360 : width,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 14, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Golem',
                      style: GolemType.wordmark.copyWith(color: palette.fg),
                    ),
                  ),
                  GlyphButton(
                    glyph: GolemGlyph.close,
                    semanticLabel: 'Close menu',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.fg,
                  side: BorderSide(color: palette.line),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const GolemGlyphView(glyph: GolemGlyph.plus, size: 18),
                label: const Text('New chat'),
                onPressed: () {
                  Navigator.of(context).pop();
                  app.newChat();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: palette.fill,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: <Widget>[
                    GolemGlyphView(
                      glyph: GolemGlyph.search,
                      size: 17,
                      color: palette.muted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _search,
                        style: TextStyle(color: palette.fg, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Search chats',
                          hintStyle: TextStyle(color: palette.faint),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: palette.line),
            Expanded(
              child: FutureBuilder<List<Chat>>(
                future: app.store.search(_search.text),
                builder: (context, snapshot) {
                  final chats = snapshot.data ?? const <Chat>[];
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      snapshot.data == null) {
                    return Center(
                      child: GolemDots(color: palette.faint),
                    );
                  }
                  if (chats.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 32),
                          child: Text(
                            _search.text.trim().isEmpty
                                ? 'No chats yet'
                                : 'Nothing found',
                            style: GolemType.small.copyWith(
                              color: palette.faint,
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
                    itemCount: chats.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      return _ChatTile(chat: chats[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatTile extends ConsumerWidget {
  const _ChatTile({required this.chat});

  final Chat chat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = GolemPalette.of(context);
    final app = ref.watch(appControllerProvider);
    final selected = app.activeChat?.id == chat.id;

    return Material(
      color: selected ? palette.fill : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.of(context).pop();
          app.openChat(chat);
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 5, 10),
          child: Row(
            children: <Widget>[
              GolemView(
                profile: chat.profile,
                size: 32,
                animate: false,
                interactive: false,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      chat.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.fg,
                        fontSize: 13.5,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${chat.profile.name}  ·  ${DateFormat.yMMMd().format(chat.updatedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.faint, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                color: palette.bg,
                surfaceTintColor: Colors.transparent,
                icon: GolemGlyphView(
                  glyph: GolemGlyph.more,
                  size: 17,
                  color: palette.muted,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: palette.line),
                ),
                itemBuilder: (context) => const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'rename',
                    child: Text('Rename'),
                  ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Text('Delete'),
                  ),
                ],
                onSelected: (value) async {
                  if (value == 'rename') {
                    await _renameChat(context, app, chat);
                  } else if (value == 'delete') {
                    await _confirmDelete(context, app, chat);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _renameChat(
    BuildContext context,
    AppController app,
    Chat chat,
  ) async {
    final palette = GolemPalette.of(context);
    final controller = TextEditingController(text: chat.title);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Rename chat'),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: palette.fg),
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    if (result != null && result.trim().isNotEmpty) {
      await app.renameChat(chat.id, result);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppController app,
    Chat chat,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete this chat?'),
          content: const Text('This removes the conversation from your phone.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) await app.deleteChat(chat.id);
  }
}
