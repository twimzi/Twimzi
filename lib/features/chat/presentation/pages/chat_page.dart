import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, this.initialConversationId, this.initialTitle});
  final String? initialConversationId;
  final String? initialTitle;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _client = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _conversations;

  @override
  void initState() {
    super.initState();
    _conversations = _loadConversations();
  }

  Future<List<Map<String, dynamic>>> _loadConversations() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];
    final rows = await _client.rpc('get_my_conversation_summaries');
    return (rows as List).cast<Map<String, dynamic>>();
  }

  Future<void> _refresh() async {
    setState(() => _conversations = _loadConversations());
    await _conversations;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.initialConversationId != null) {
      return _ConversationPage(
        conversationId: widget.initialConversationId!,
        title: widget.initialTitle ?? 'Messages',
      );
    }
    if (_client.auth.currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Messages')),
        body: const Center(child: Text('Sign in to view your conversations.')),
      );
    }
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _conversations,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ChatState(
              icon: Icons.cloud_off_outlined,
              title: 'Messages could not be loaded',
              message: snapshot.error.toString(),
              action: _refresh,
            );
          }
          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const _ChatState(
              icon: Icons.forum_outlined,
              title: 'No conversations yet',
              message: 'When you contact a business or someone messages you, your conversations will appear here.',
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(14),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = items[index];
                final name = (item['counterpart_business_name'] ??
                    item['title'] ?? item['counterpart_name'] ?? 'Twimzi User').toString();
                final unread = (item['unread_count'] as num?)?.toInt() ?? 0;
                final preview = item['last_message']?.toString() ?? 'Start a conversation';
                return Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE1F3F0),
                      child: Text(name.trim().isEmpty ? 'T' : name.trim()[0].toUpperCase(),
                        style: const TextStyle(color: TwimziColors.primary, fontWeight: FontWeight.w800)),
                    ),
                    title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: unread > 0
                        ? CircleAvatar(radius: 12, backgroundColor: TwimziColors.primary,
                            child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 11)))
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => _ConversationPage(
                          conversationId: item['conversation_id'].toString(),
                          title: name,
                        ),
                      ));
                      if (mounted) _refresh();
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _ConversationPage extends StatefulWidget {
  const _ConversationPage({required this.conversationId, required this.title});
  final String conversationId;
  final String title;

  @override
  State<_ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<_ConversationPage> {
  final _client = Supabase.instance.client;
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _channel = _client.channel('chat-${widget.conversationId}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id',
          value: widget.conversationId,
        ),
        callback: (_) => _loadMessages(),
      )
      .subscribe();
  }

  Future<void> _loadMessages() async {
    try {
      final rows = await _client.from('messages').select(
        'id,conversation_id,sender_profile_id,message_type,message,created_at,media_url,status',
      ).eq('conversation_id', widget.conversationId)
        .isFilter('deleted_at', null)
        .order('created_at');
      final loaded = (rows as List).cast<Map<String, dynamic>>();
      final myId = _client.auth.currentUser?.id;
      if (myId != null) {
        for (final message in loaded) {
          if (message['sender_profile_id'] != myId &&
              message['status']?.toString() != 'read') {
            try {
              await _client.rpc('mark_message_read', params: {
                'p_message_id': message['id'],
              });
            } catch (_) {
              // Message visibility must not fail if a read receipt cannot be written.
            }
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _messages = loaded;
        _loading = false;
        _error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    final user = _client.auth.currentUser;
    if (text.isEmpty || user == null || _sending) return;
    setState(() => _sending = true);
    try {
      await _client.rpc('send_message', params: {
        'p_conversation_id': widget.conversationId,
        'p_message': text,
        'p_message_type': 'text',
        'p_reply_to_message_id': null,
        'p_client_message_id': null,
        'p_metadata': <String, dynamic>{},
      });
      _controller.clear();
      await _loadMessages();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Message could not be sent: $error')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    if (_channel != null) _client.removeChannel(_channel!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myId = _client.auth.currentUser?.id;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: Column(children: [
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _ChatState(icon: Icons.error_outline, title: 'Unable to load messages',
                      message: _error!, action: _loadMessages)
                  : _messages.isEmpty
                      ? const _ChatState(icon: Icons.waving_hand_outlined,
                          title: 'Start the conversation', message: 'Send a message to get things started.')
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(14),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final message = _messages[index];
                            final mine = message['sender_profile_id'] == myId;
                            final body = message['message']?.toString() ?? '';
                            final time = DateTime.tryParse(message['created_at']?.toString() ?? '');
                            return Align(
                              alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                                margin: const EdgeInsets.only(bottom: 9),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: mine ? TwimziColors.primary : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                  Text(body, style: TextStyle(color: mine ? Colors.white : Colors.black87)),
                                  if (time != null) Text(
                                    TimeOfDay.fromDateTime(time.toLocal()).format(context),
                                    style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : Colors.black45),
                                  ),
                                ]),
                              ),
                            );
                          },
                        ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(children: [
              Expanded(child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Write a message...',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                onSubmitted: (_) => _send(),
              )),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_rounded),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _ChatState extends StatelessWidget {
  const _ChatState({required this.icon, required this.title, required this.message, this.action});
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: TwimziColors.primary),
        const SizedBox(height: 14),
        Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        if (action != null) ...[
          const SizedBox(height: 14),
          FilledButton.icon(onPressed: action, icon: const Icon(Icons.refresh), label: const Text('Retry')),
        ],
      ]),
    ),
  );
}
