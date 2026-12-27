import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../connections/domain/connection.dart';
import '../../connections/presentation/connection_providers.dart';
import '../../moderation/presentation/moderation_actions.dart';
import '../domain/chat.dart';
import 'chat_providers.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(meProvider).role;
    return Scaffold(
      appBar: AppBar(title: Text(context.l.chats)),
      body: AsyncView(ref.watch(connectionsProvider), (all) {
        final list = all.where((c) => c.isActive).toList()
          ..sort((a, b) =>
              (b.lastAt ?? DateTime(0)).compareTo(a.lastAt ?? DateTime(0)));
        if (list.isEmpty) return const EmptyState(icon: Icons.chat_bubble_outline);
        return ListView(children: [
          for (final c in list)
            ListTile(
              leading: Avatar(c.otherName(role)),
              title: Text(c.otherName(role)),
              subtitle: Text(c.lastMessage,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: c.unread(role) > 0
                  ? Badge(label: Text('${c.unread(role)}'))
                  : null,
              onTap: () => context.push(ChatScreen(connection: c)),
            ),
        ]);
      }),
    );
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.connection});
  final Connection connection;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();

  @override
  void initState() {
    super.initState();
    _markRead();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _markRead() async {
    try {
      await ref.read(chatRepositoryProvider).markRead(widget.connection.id,
          asClient: ref.read(meProvider).id == widget.connection.clientId);
    } catch (e) {
      debugPrint('$e');
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    try {
      await ref
          .read(chatRepositoryProvider)
          .send(widget.connection.id, ref.read(meProvider).id, text);
    } catch (_) {
      // Rules reject messages when either side has blocked the other.
      if (!mounted) return;
      _input.text = text;
      context.toast(context.l.blockedChat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final c = widget.connection;
    ref.listen(messagesProvider(c.id), (_, next) {
      final latest = next.valueOrNull?.firstOrNull;
      if (latest != null && latest.senderId != me.id) _markRead();
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(c.otherName(me.role)),
        actions: [
          SafetyMenu(targetId: c.otherId(me.role), targetName: c.otherName(me.role))
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: AsyncView(
              ref.watch(messagesProvider(c.id)),
              (messages) => ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(12),
                itemCount: messages.length,
                itemBuilder: (_, i) => _Bubble(messages[i],
                    mine: messages[i].senderId == me.id, connection: c),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(hintText: context.l.typeMessage),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                  tooltip: context.l.send,
                  onPressed: _send,
                  icon: const Icon(Icons.send_rounded)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble(this.message, {required this.mine, required this.connection});
  final ChatMessage message;
  final bool mine;
  final Connection connection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(meProvider).role;
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: GestureDetector(
        // Long-press a received message to report it with its text attached.
        onLongPress: mine
            ? null
            : () => reportUser(context, ref,
                targetId: connection.otherId(role),
                targetName: connection.otherName(role),
                evidence: message.text),
        child: Container(
          constraints:
              BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: mine
                ? AppColors.emerald
                : context.theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(message.text,
              style: TextStyle(color: mine ? Colors.white : null)),
        ),
      ),
    );
  }
}
