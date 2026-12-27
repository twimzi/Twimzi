import 'package:flutter/material.dart';

import '../discovery_policy.dart';

class DiscoveryCategoryChips extends StatelessWidget {
  const DiscoveryCategoryChips({
    super.key,
    required this.selectedId,
    required this.onSelected,
    this.categories = DiscoveryCategories.entityFilters,
  });

  final String selectedId;
  final ValueChanged<DiscoveryCategory> onSelected;
  final List<DiscoveryCategory> categories;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          scrollDirection: Axis.horizontal,
          itemCount: categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final category = categories[index];
            final selected = category.id == selectedId;
            return Semantics(
              button: true,
              selected: selected,
              label: '${category.label} category',
              child: ChoiceChip(
                avatar: Icon(category.icon, size: 17),
                label: Text(category.label),
                selected: selected,
                onSelected: (_) => onSelected(category),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                tooltip: 'Filter by ${category.label}',
              ),
            );
          },
        ),
      );
}
