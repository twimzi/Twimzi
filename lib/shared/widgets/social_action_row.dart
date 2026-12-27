import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/routes/app_router.dart';
import '../../features/favorites/presentation/providers/favorites_provider.dart';
import '../../features/follow/data/datasources/follow_remote_datasource.dart';

class SocialActionRow extends ConsumerStatefulWidget {
  const SocialActionRow({super.key, required this.entityId, required this.entityType, this.businessId});
  final String entityId;
  final String entityType;
  final String? businessId;
  @override
  ConsumerState<SocialActionRow> createState() => _SocialActionRowState();
}

class _SocialActionRowState extends ConsumerState<SocialActionRow> {
  late final FollowRemoteDataSource _followSource;
  bool _saving = false;
  bool _favorite = false;
  bool _following = false;
  int? _followers;

  @override
  void initState() {
    super.initState();
    _followSource = FollowRemoteDataSourceImpl(supabaseClient: Supabase.instance.client);
    _load();
  }

  Future<void> _load() async {
    try {
      final value = await ref.read(favoritesProvider.notifier).isFavorite(entityId: widget.entityId, entityType: widget.entityType);
      if (mounted) setState(() => _favorite = value);
    } catch (_) {}
    if (widget.businessId == null) return;
    try {
      final value = await _followSource.isFollowing(businessId: widget.businessId!);
      final count = await _followSource.getFollowersCount(businessId: widget.businessId!);
      if (mounted) setState(() { _following = value; _followers = count; });
    } catch (_) {}
  }

  void _requireAuth() {
    final current = GoRouterState.of(context).uri.toString();
    context.push('${AppRoutes.login}?from=${Uri.encodeComponent(current)}');
  }

  Future<void> _toggleFavorite() async {
    if (_saving) return;
    final oldValue = _favorite;
    setState(() { _saving = true; _favorite = !oldValue; });
    try {
      await ref.read(favoritesProvider.notifier).toggle(entityId: widget.entityId, entityType: widget.entityType);
    } catch (error) {
      if (!mounted) return;
      setState(() => _favorite = oldValue);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update saved item: $error')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  Future<void> _toggleFollow() async {
    final id = widget.businessId;
    if (id == null || _saving) return;
    final oldValue = _following;
    final oldCount = _followers;
    setState(() {
      _saving = true;
      _following = !oldValue;
      if (_followers != null) _followers = (_followers! + (oldValue ? -1 : 1)).clamp(0, 1 << 30);
    });
    try {
      await _followSource.toggleFollow(businessId: id);
      final count = await _followSource.getFollowersCount(businessId: id);
      if (mounted) setState(() => _followers = count);
    } catch (error) {
      if (!mounted) return;
      setState(() { _following = oldValue; _followers = oldCount; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update follow status: $error')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = Supabase.instance.client.auth.currentUser != null;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      OutlinedButton.icon(
        onPressed: _saving ? null : signedIn ? _toggleFavorite : _requireAuth,
        icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(_favorite ? Icons.bookmark : Icons.bookmark_border),
        label: Text(_favorite ? 'Saved' : 'Save'),
      ),
      if (widget.businessId != null)
        OutlinedButton.icon(
          onPressed: _saving ? null : signedIn ? _toggleFollow : _requireAuth,
          icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(_following ? Icons.person_remove_alt_1 : Icons.person_add_alt_1),
          label: Text(_following ? 'Following' : 'Follow${_followers == null ? '' : ' · $_followers'}'),
        ),
    ]);
  }
}