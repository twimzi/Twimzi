import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

final notificationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final client = Supabase.instance.client;
  if (client.auth.currentUser == null) return const [];

  final response = await client
      .from('notifications')
      .select(
        'id,notification_type,title,message,is_read,created_at,'
        'reference_type,reference_id,image_url,priority',
      )
      .isFilter('deleted_at', null)
      .order('created_at', ascending: false)
      .limit(100);
  return (response as List).cast<Map<String, dynamic>>();
});

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  Future<void> _markRead(WidgetRef ref, String id) async {
    await Supabase.instance.client
        .from('notifications')
        .update({
          'is_read': true,
          'read_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id);
    ref.invalidate(notificationsProvider);
  }

  Future<void> _markAllRead(WidgetRef ref) async {
    await Supabase.instance.client
        .from('notifications')
        .update({
          'is_read': true,
          'read_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('is_read', false)
        .isFilter('deleted_at', null);
    ref.invalidate(notificationsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          notifications.maybeWhen(
            data: (items) => items.any((item) => item['is_read'] != true)
                ? TextButton(
                    onPressed: () async {
                      try {
                        await _markAllRead(ref);
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Could not update notifications.'),
                            ),
                          );
                        }
                      }
                    },
                    child: const Text('Mark all read'),
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: notifications.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _NotificationState(
          icon: Icons.cloud_off_outlined,
          title: 'Notifications unavailable',
          message: 'Check your connection and try again.',
          action: 'Retry',
          onPressed: () => ref.invalidate(notificationsProvider),
        ),
        data: (items) {
          if (Supabase.instance.client.auth.currentUser == null) {
            return const _NotificationState(
              icon: Icons.lock_outline_rounded,
              title: 'Sign in to view notifications',
              message: 'Your business updates and activity alerts will appear here.',
            );
          }
          if (items.isEmpty) {
            return const _NotificationState(
              icon: Icons.notifications_none_rounded,
              title: 'You’re all caught up',
              message: 'New updates from businesses and your account will appear here.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(notificationsProvider),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = items[index];
                final isRead = item['is_read'] == true;
                final createdAt =
                    DateTime.tryParse(item['created_at']?.toString() ?? '');
                return Card(
                  color: isRead ? Colors.white : const Color(0xFFEFF9F7),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: isRead
                        ? null
                        : () async {
                            try {
                              await _markRead(ref, item['id'].toString());
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Could not mark as read.'),
                                  ),
                                );
                              }
                            }
                          },
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                TwimziColors.primary.withValues(alpha: .10),
                            foregroundColor: TwimziColors.primary,
                            child: Icon(_notificationIcon(
                                item['notification_type']?.toString())),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['title']?.toString() ?? 'Twimzi update',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                if ((item['message'] ?? '')
                                    .toString()
                                    .trim()
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(item['message'].toString()),
                                ],
                                const SizedBox(height: 7),
                                Text(
                                  createdAt == null
                                      ? 'Recently'
                                      : _notificationDate(createdAt),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (!isRead)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(top: 5, left: 8),
                              decoration: const BoxDecoration(
                                color: TwimziColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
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

IconData _notificationIcon(String? type) {
  final value = (type ?? '').toLowerCase();
  if (value.contains('review')) return Icons.star_outline_rounded;
  if (value.contains('follow')) return Icons.person_add_alt_1_rounded;
  if (value.contains('offer')) return Icons.local_offer_outlined;
  if (value.contains('message') || value.contains('chat')) {
    return Icons.chat_bubble_outline_rounded;
  }
  if (value.contains('business') || value.contains('verification')) {
    return Icons.storefront_outlined;
  }
  return Icons.notifications_none_rounded;
}

String _notificationDate(DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now();
  final difference = now.difference(local);
  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inHours < 1) return '${difference.inMinutes}m ago';
  if (difference.inDays < 1) return '${difference.inHours}h ago';
  if (difference.inDays < 7) return '${difference.inDays}d ago';
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}

class _NotificationState extends StatelessWidget {
  const _NotificationState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 52, color: TwimziColors.primary),
              const SizedBox(height: 14),
              Text(title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (action != null) ...[
                const SizedBox(height: 16),
                FilledButton(onPressed: onPressed, child: Text(action!)),
              ],
            ],
          ),
        ),
      );
}
