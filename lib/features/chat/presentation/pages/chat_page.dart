import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

final chatInboxProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final client = Supabase.instance.client;
  final userId = client.auth.currentUser?.id;
  if (userId == null) throw AuthException('Sign in to view your conversations.');

  final participantRows = await client
      .from('conversation_participants')
      .select('conversation_id,last_read_at,is_muted')
      .eq('profile_id', userId)
      .isFilter('left_at', null)
      .isFilter('archived_at', null);

  if (participantRows.isEmpty) return [];

  final ids = participantRows.map((row) => row['conversation_id'] as String).toList();
  final conversations = await client
      .from('conversations')
      .select('id,title,is_group,business_id,customer_profile_id,created_by,created_at,last_message_at,last_sender_profile_id,conversation_status')
      .inFilter('id', ids)
      .isFilter('deleted_at', null)
      .order('last_message_at', ascending: false, nullsFirst: false);

  final results = <Map<String, dynamic>>[];
  for (final conversation in conversations) {
    Map<String, dynamic>? lastMessage;
    final rows = await client.from('messages')
        .select('message,message_type,created_at,sender_profile_id')
        .eq('conversation_id', conversation['id'])
        .eq('deleted_for_everyone', false)
        .isFilter('deleted_at', null)
        .order('created_at', ascending: false)
        .limit(1);
    if (rows.isNotEmpty) lastMessage = rows.first;

    var title = (conversation['title'] as String?)?.trim() ?? '';
    if (title.isEmpty && conversation['business_id'] != null) {
      final businesses = await client.from('businesses')
          .select('business_name')
          .eq('id', conversation['business_id']).limit(1);
      if (businesses.isNotEmpty) title = businesses.first['business_name'] as String? ?? '';
    }
    if (title.isEmpty) {
      final otherId = conversation['customer_profile_id'] == userId
          ? conversation['created_by'] as String?
          : conversation['customer_profile_id'] as String?;
      if (otherId != null && otherId != userId) {
        final profiles = await client.from('profiles')
            .select('full_name').eq('id', otherId).limit(1);
        if (profiles.isNotEmpty) title = profiles.first['full_name'] as String? ?? '';
      }
    }
    results.add({
      ...conversation,
      'display_title': title.isEmpty ? 'Conversation' : title,
      'last_message': lastMessage,
    });
  }
  return results;
});

class ChatPage extends ConsumerWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inbox = ref.watch(chatInboxProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Refresh messages',
            onPressed: () => ref.invalidate(chatInboxProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: inbox.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _ChatMessageState(
          icon: Icons.cloud_off_outlined,
          title: 'Messages unavailable',
          message: error is AuthException ? error.message : 'We could not load your conversations. Check your connection and try again.',
          action: TextButton.icon(
            onPressed: () => ref.invalidate(chatInboxProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ),
        data: (items) => items.isEmpty
            ? const _ChatMessageState(
                icon: Icons.chat_bubble_outline_rounded,
                title: 'No conversations yet',
                message: 'When you contact a business or a customer messages your business, your conversations will appear here.',
              )
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(chatInboxProvider),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 76),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final last = item['last_message'] as Map<String, dynamic>?;
                    final preview = last?['message'] as String? ??
                        (last?['message_type'] == 'image' ? 'Photo' : 'Start a conversation');
                    final date = DateTime.tryParse(item['last_message_at'] as String? ?? '');
                    return Semantics(
                      label: 'Open conversation with ${item['display_title']}',
                      button: true,
                      child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      leading: CircleAvatar(
                        radius: 25,
                        backgroundColor: TwimziColors.primary.withValues(alpha: .12),
                        child: Icon(item['is_group'] == true ? Icons.groups_rounded : Icons.storefront_rounded,
                            color: TwimziColors.primary),
                      ),
                      title: Text(item['display_title'] as String,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      trailing: date == null ? null : Text(
                        TimeOfDay.fromDateTime(date.toLocal()).format(context),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ChatConversationPage(
                          conversationId: item['id'] as String,
                          title: item['display_title'] as String,
                        ),
                      )),
                    ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class ChatConversationPage extends ConsumerStatefulWidget {
  const ChatConversationPage({super.key, required this.conversationId, required this.title});
  final String conversationId;
  final String title;

  @override
  ConsumerState<ChatConversationPage> createState() => _ChatConversationPageState();
}

class _ChatConversationPageState extends ConsumerState<ChatConversationPage> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (text.isEmpty || userId == null || _sending) return;
    setState(() => _sending = true);
    try {
      final client = Supabase.instance.client;
      await client.from('messages').insert({
        'conversation_id': widget.conversationId,
        'sender_profile_id': userId,
        'message_type': 'text',
        'message': text,
        'status': 'sent',
      });
      _controller.clear();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Message could not be sent: $error')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Back to conversations',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.inbox_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: client.from('messages').stream(primaryKey: ['id'])
                  .eq('conversation_id', widget.conversationId)
                  .order('created_at'),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.cloud_off_outlined, size: 40),
                    const SizedBox(height: 8),
                    const Text('Could not load messages.'),
                    TextButton.icon(
                      onPressed: () => setState(() {}),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                  ]),
                );
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final messages = snapshot.data!
                    .where((message) => message['deleted_for_everyone'] != true && message['deleted_at'] == null)
                    .toList();
                if (messages.isEmpty) return const _ChatMessageState(
                  icon: Icons.waving_hand_outlined,
                  title: 'Say hello',
                  message: 'Send a message to start this conversation.',
                );
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[messages.length - 1 - index];
                    final mine = message['sender_profile_id'] == userId;
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: mine ? TwimziColors.primary : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(message['message'] as String? ?? 'Attachment',
                            style: TextStyle(color: mine ? Colors.white : TwimziColors.textPrimary)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Write a message…',
                      labelText: 'Message',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                    onSubmitted: (_) => _send(),
                  )),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessageState extends StatelessWidget {
  const _ChatMessageState({required this.icon, required this.title, required this.message, this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 52, color: TwimziColors.primary),
        const SizedBox(height: 14),
        Text(title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ]),
    ),
  );
}
