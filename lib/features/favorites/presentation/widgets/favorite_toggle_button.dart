import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/favorite.dart';
import '../providers/favorites_provider.dart';

class FavoriteToggleButton extends ConsumerStatefulWidget {
  const FavoriteToggleButton({
    super.key,
    required this.entityId,
    required this.type,
    this.iconOnly = false,
  });

  final String entityId;
  final FavoriteType type;
  final bool iconOnly;

  @override
  ConsumerState<FavoriteToggleButton> createState() => _FavoriteToggleButtonState();
}

class _FavoriteToggleButtonState extends ConsumerState<FavoriteToggleButton> {
  bool _isFavorite = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant FavoriteToggleButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entityId != widget.entityId || oldWidget.type != widget.type) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final value = await ref.read(favoritesProvider.notifier).isFavorite(
        entityId: widget.entityId,
        entityType: widget.type.name,
      );
      if (mounted) setState(() => _isFavorite = value);
    } catch (_) {
      if (mounted) setState(() => _isFavorite = false);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle() async {
    if (_saving) return;
    if (ref.read(favoritesProvider.notifier) == null) return;
    setState(() => _saving = true);
    try {
      await ref.read(favoritesProvider.notifier).toggle(
        entityId: widget.entityId,
        entityType: widget.type.name,
      );
      if (mounted) {
        setState(() => _isFavorite = !_isFavorite);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isFavorite ? 'Added to saved items.' : 'Removed from saved items.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update saved items: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final icon = _isFavorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded;
    final label = _isFavorite ? 'Saved' : 'Save';
    if (widget.iconOnly) {
      return IconButton(
        tooltip: label,
        onPressed: _loading || _saving ? null : _toggle,
        icon: _saving || _loading
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(icon),
      );
    }
    return OutlinedButton.icon(
      onPressed: _loading || _saving ? null : _toggle,
      icon: _saving || _loading
          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(icon),
      label: Text(label),
    );
  }
}
