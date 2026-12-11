import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/favorites_provider.dart';
import '../widgets/favorite_empty_widget.dart';
import '../widgets/favorite_loading_widget.dart';
import '../widgets/favorite_tile.dart';

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favorites'),
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(favoritesProvider.notifier).refresh(),
        child: Builder(
          builder: (context) {
            if (state.isLoading) {
              return const FavoriteLoadingWidget();
            }

            if (state.errorMessage != null && !state.hasData) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_outlined, size: 42),
                      const SizedBox(height: 12),
                      const Text('Saved items could not be loaded.'),
                      const SizedBox(height: 8),
                      Text(state.errorMessage!, textAlign: TextAlign.center),
                      TextButton.icon(
                        onPressed: () => ref.read(favoritesProvider.notifier).refresh(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (state.hasData) {
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: state.favorites.length,
                separatorBuilder: (_, _) =>
                const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return FavoriteTile(
                    favorite: state.favorites[index],
                  );
                },
              );
            }

            return const FavoriteEmptyWidget();
          },
        ),
      ),
    );
  }
}