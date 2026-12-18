import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../business/presentation/pages/business_detail_page.dart';
import '../../../../core/theme/app_colors.dart';

class CategoryBusinessesPage extends StatefulWidget {
  const CategoryBusinessesPage({
    super.key,
    required this.categoryId,
    required this.categoryName,
  });

  final String categoryId;
  final String categoryName;

  @override
  State<CategoryBusinessesPage> createState() => _CategoryBusinessesPageState();
}

class _CategoryBusinessesPageState extends State<CategoryBusinessesPage> {
  final _client = Supabase.instance.client;
  final _searchController = TextEditingController();
  late Future<List<Map<String, dynamic>>> _businesses;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _businesses = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final response = await _client.rpc(
      'get_public_businesses_by_category',
      params: {
        'p_category_id': widget.categoryId,
        'p_search': _query.isEmpty ? null : _query,
        'p_limit': 60,
        'p_offset': 0,
      },
    );
    if (response is! List) {
      throw const FormatException('The category returned an unexpected response.');
    }
    return response.cast<Map<String, dynamic>>();
  }

  void _search(String value) {
    _query = value.trim();
    setState(() => _businesses = _load());
  }

  Future<void> _refresh() async {
    setState(() => _businesses = _load());
    await _businesses;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: TwimziColors.background,
        appBar: AppBar(
          title: Text(widget.categoryName),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                onSubmitted: _search,
                onChanged: (value) {
                  if (value.trim().isEmpty && _query.isNotEmpty) _search('');
                },
                decoration: InputDecoration(
                  hintText: 'Search ' + widget.categoryName.toLowerCase() + ' businesses',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      _search('');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _businesses,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.cloud_off_outlined, size: 44),
                            const SizedBox(height: 12),
                            const Text('Businesses could not be loaded.'),
                            const SizedBox(height: 8),
                            Text(snapshot.error.toString(), textAlign: TextAlign.center),
                            TextButton.icon(
                              onPressed: _refresh,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Try again'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final items = snapshot.data ?? const [];
                  if (items.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.storefront_outlined, size: 52),
                            const SizedBox(height: 14),
                            Text(
                              _query.isEmpty
                                  ? 'No businesses in ' + widget.categoryName + ' yet'
                                  : 'No matching businesses found',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'New and existing businesses can choose this category in their business profile settings.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final business = items[index];
                        final id = business['id']?.toString() ?? '';
                        final name = business['business_name']?.toString() ?? 'Business';
                        final type = business['business_type']?.toString() ?? '';
                        final description = business['description']?.toString() ?? '';
                        final rating = (business['average_rating'] as num?)?.toDouble() ?? 0;
                        final reviews = (business['total_reviews'] as num?)?.toInt() ?? 0;
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: CircleAvatar(
                              radius: 26,
                              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              child: Text(
                                name.isEmpty ? 'B' : name.characters.first.toUpperCase(),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (type.isNotEmpty) Text(type),
                                if (description.isNotEmpty)
                                  Text(description, maxLines: 2, overflow: TextOverflow.ellipsis),
                                if (rating > 0)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 5),
                                    child: Text('★ ' + rating.toStringAsFixed(1) + '  ·  ' + reviews.toString() + ' reviews'),
                                  ),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: id.isEmpty
                                ? null
                                : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => BusinessDetailPage(businessId: id),
                                      ),
                                    ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
}
