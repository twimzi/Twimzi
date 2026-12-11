import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../chat/presentation/pages/chat_page.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/utils/business_workflow_utils.dart';
import '../providers/business_provider.dart';
import '../../../product/presentation/pages/product_details_page.dart';
import '../../../media/data/services/supabase_media_service.dart';
import '../../../follow/data/datasources/follow_remote_datasource.dart';
import '../../../favorites/domain/entities/favorite.dart';
import '../../../favorites/presentation/widgets/favorite_toggle_button.dart';

class BusinessDetailPage extends ConsumerWidget {
  const BusinessDetailPage({super.key, required this.businessId});
  final String businessId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final business = ref.watch(businessProvider(businessId));
    return Scaffold(
      backgroundColor: TwimziColors.background,
      body: business.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.store_mall_directory_outlined, size: 48),
            const SizedBox(height: 12),
            const Text('This business could not be opened.'),
            TextButton(onPressed: () => ref.invalidate(businessProvider(businessId)),
              child: const Text('Try again')),
          ]),
        ),
        data: (item) => CustomScrollView(slivers: [
          SliverAppBar(
            expandedHeight: 210,
            pinned: true,
            backgroundColor: TwimziColors.primary,
            foregroundColor: Colors.white,
            actions: [
              if (Supabase.instance.client.auth.currentUser?.id != item.ownerProfileId)
                FavoriteToggleButton(entityId: item.id, type: FavoriteType.business, iconOnly: true),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(item.businessName, maxLines: 1, overflow: TextOverflow.ellipsis),
              background: item.coverMediaId == null
                  ? Container(
                      decoration: const BoxDecoration(gradient: LinearGradient(
                        colors: [TwimziColors.primary, TwimziColors.primaryDark],
                        begin: Alignment.topLeft, end: Alignment.bottomRight)),
                      child: const Center(child: Icon(Icons.storefront_rounded,
                        size: 76, color: Colors.white70)),
                    )
                  : FutureBuilder<String?>(
                      future: SupabaseMediaService().getUrl(mediaId: item.coverMediaId!),
                      builder: (context, snapshot) {
                        final url = snapshot.data;
                        if (url == null || url.isEmpty) {
                          return Container(
                            decoration: const BoxDecoration(gradient: LinearGradient(
                              colors: [TwimziColors.primary, TwimziColors.primaryDark],
                              begin: Alignment.topLeft, end: Alignment.bottomRight)),
                            child: const Center(child: Icon(Icons.storefront_rounded,
                              size: 76, color: Colors.white70)),
                          );
                        }
                        return Image.network(url, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: TwimziColors.primary,
                            child: const Icon(Icons.storefront_rounded, size: 76, color: Colors.white70),
                          ),
                        );
                      },
                    ),
            ),
          ),
          SliverToBoxAdapter(child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(item.businessType,
                  style: Theme.of(context).textTheme.titleMedium)),
                if (item.verificationStatus.toLowerCase() == 'verified')
                  const Icon(Icons.verified_rounded, color: TwimziColors.primary),
              ]),
              if ((item.handle ?? '').isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('@${item.handle}', style: Theme.of(context).textTheme.bodyMedium),
              ],
              const SizedBox(height: 18),
              Row(children: [
                const Icon(Icons.star_rounded, color: TwimziColors.accent),
                const SizedBox(width: 6),
                Text(item.averageRating.toStringAsFixed(1)),
                const SizedBox(width: 8),
                Text('${item.totalReviews} reviews',
                  style: Theme.of(context).textTheme.bodyMedium),
              ]),
              if (Supabase.instance.client.auth.currentUser?.id != item.ownerProfileId) ...[
                const SizedBox(height: 16),
                _FollowBusinessButton(businessId: item.id),
              ],
              const SizedBox(height: 26),
              Text('About this business', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text((item.description ?? '').trim().isEmpty
                ? 'No business description has been added yet.' : item.description!,
                style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 24),
              if (Supabase.instance.client.auth.currentUser?.id != item.ownerProfileId)
                _BusinessReviewsSection(businessId: item.id),
              const SizedBox(height: 18),
              _BusinessHoursSection(businessId: item.id),
              const SizedBox(height: 18),
              _BusinessGallerySection(businessId: item.id),
              const SizedBox(height: 18),
              _BusinessProductsSection(businessId: item.id),
              const SizedBox(height: 18),
              _BusinessServicesSection(businessId: item.id),
              if ((item.whatsappNumber ?? '').isNotEmpty) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final digits = item.whatsappNumber!.replaceAll(RegExp(r'[^0-9]'), '');
                      launchUrl(Uri.parse('https://wa.me/$digits'), mode: LaunchMode.externalApplication);
                    },
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('Chat on WhatsApp'),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              if (item.ownerProfileId.isNotEmpty && Supabase.instance.client.auth.currentUser?.id != item.ownerProfileId) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final user = Supabase.instance.client.auth.currentUser;
                      if (user == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Sign in to message this business.')),
                        );
                        return;
                      }
                      try {
                        final conversationId = await Supabase.instance.client.rpc(
                          'create_direct_conversation',
                          params: {
                            'p_target_profile_id': item.ownerProfileId,
                            'p_target_business_id': item.id,
                            'p_source_business_id': null,
                            'p_title': item.businessName,
                          },
                        );
                        if (!context.mounted) return;
                        Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ChatPage(
                            initialConversationId: conversationId.toString(),
                            initialTitle: item.businessName,
                          ),
                        ));
                      } catch (error) {
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Could not start chat: $error')),
                        );
                      }
                    },
                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                    label: const Text('Message business'),
                  ),
                ),
                const SizedBox(height: 20),
              ],
              if ((item.email ?? '').isNotEmpty || (item.phone ?? '').isNotEmpty ||
                  (item.website ?? '').isNotEmpty) ...[
                Text('Contact', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                if ((item.phone ?? '').isNotEmpty)
                  _ContactRow(icon: Icons.call_outlined, label: item.phone!,
                    onTap: () => launchUrl(Uri(scheme: 'tel', path: item.phone))),
                if ((item.email ?? '').isNotEmpty)
                  _ContactRow(icon: Icons.email_outlined, label: item.email!,
                    onTap: () => launchUrl(Uri(scheme: 'mailto', path: item.email))),
                if ((item.website ?? '').isNotEmpty)
                  _ContactRow(icon: Icons.language_rounded, label: item.website!,
                    onTap: () {
                      final raw = item.website!.startsWith('http') ? item.website! : 'https://${item.website}';
                      launchUrl(Uri.parse(raw), mode: LaunchMode.externalApplication);
                    }),
              ],
            ]),
          )),
        ]),
      ),
    );
  }
}

class _FollowBusinessButton extends StatefulWidget {
  const _FollowBusinessButton({required this.businessId});
  final String businessId;

  @override
  State<_FollowBusinessButton> createState() => _FollowBusinessButtonState();
}

class _FollowBusinessButtonState extends State<_FollowBusinessButton> {
  late final FollowRemoteDataSourceImpl _source = FollowRemoteDataSourceImpl(
    supabaseClient: Supabase.instance.client,
  );
  bool _following = false;
  int _followers = 0;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final values = await Future.wait<dynamic>([
        _source.isFollowing(businessId: widget.businessId),
        _source.getFollowersCount(businessId: widget.businessId),
      ]);
      if (mounted) {
        setState(() {
          _following = values[0] == true;
          _followers = values[1] as int;
        });
      }
    } catch (_) {
      // The follow control remains usable; errors are shown when the user acts.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle() async {
    if (_saving) return;
    if (Supabase.instance.client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to follow this business.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      if (_following) {
        await _source.unfollowBusiness(businessId: widget.businessId);
      } else {
        await _source.followBusiness(businessId: widget.businessId);
      }
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_following ? 'You are following this business.' : 'Business unfollowed.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update follow status: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      FilledButton.tonalIcon(
        onPressed: _loading || _saving ? null : _toggle,
        icon: _saving || _loading
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(_following ? Icons.check_rounded : Icons.person_add_alt_1_rounded),
        label: Text(_following ? 'Following' : 'Follow'),
      ),
      const SizedBox(width: 12),
      Text('$_followers followers', style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _BusinessReviewsSection extends StatefulWidget {
  const _BusinessReviewsSection({required this.businessId});
  final String businessId;

  @override
  State<_BusinessReviewsSection> createState() => _BusinessReviewsSectionState();
}

class _BusinessReviewsSectionState extends State<_BusinessReviewsSection> {
  late Future<List<Map<String, dynamic>>> _reviews = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    final response = await Supabase.instance.client.rpc(
      'get_public_business_reviews',
      params: {'p_business_id': widget.businessId, 'p_limit': 20, 'p_offset': 0},
    );
    if (response is! List) return const [];
    return response.cast<Map<String, dynamic>>();
  }

  Future<void> _writeReview() async {
    if (Supabase.instance.client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to write a review.')),
      );
      return;
    }
    final title = TextEditingController();
    final review = TextEditingController();
    var rating = 5;
    var saving = false;
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(context).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Write a review', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Row(children: List.generate(5, (index) => IconButton(
                    onPressed: saving ? null : () => setSheetState(() => rating = index + 1),
                    icon: Icon(index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: TwimziColors.accent, size: 30),
                  ))),
                  TextField(controller: title, maxLength: 100,
                    decoration: const InputDecoration(labelText: 'Review title')),
                  const SizedBox(height: 10),
                  TextField(controller: review, minLines: 3, maxLines: 6, maxLength: 2000,
                    decoration: const InputDecoration(labelText: 'Share your experience', alignLabelWithHint: true)),
                  const SizedBox(height: 16),
                  SizedBox(width: double.infinity, child: FilledButton(
                    onPressed: saving ? null : () async {
                      setSheetState(() => saving = true);
                      try {
                        await Supabase.instance.client.rpc('create_business_review', params: {
                          'p_business_id': widget.businessId,
                          'p_rating': rating,
                          'p_title': title.text.trim().isEmpty ? null : title.text.trim(),
                          'p_review': review.text.trim().isEmpty ? null : review.text.trim(),
                        });
                        if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                      } catch (error) {
                        if (sheetContext.mounted) {
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            SnackBar(content: Text('Review could not be saved: $error')),
                          );
                          setSheetState(() => saving = false);
                        }
                      }
                    },
                    child: Text(saving ? 'Saving...' : 'Submit review'),
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    title.dispose();
    review.dispose();
    if (submitted == true && mounted) {
      setState(() => _reviews = _load());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you. Your review has been saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _reviews,
    builder: (context, snapshot) {
      final rows = snapshot.data ?? const [];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text('Customer reviews', style: Theme.of(context).textTheme.titleLarge)),
            TextButton(onPressed: _writeReview, child: const Text('Write a review')),
          ]),
          if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator()
          else if (snapshot.hasError)
            TextButton.icon(onPressed: () => setState(() => _reviews = _load()),
              icon: const Icon(Icons.refresh), label: const Text('Could not load reviews. Retry'))
          else if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No reviews yet. Be the first to share your experience.'),
            )
          else
            ...rows.map((row) => Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      ...List.generate(5, (index) => Icon(
                        index < ((row['rating'] as num?)?.toInt() ?? 0)
                            ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: TwimziColors.accent, size: 17,
                      )),
                      const Spacer(),
                      Text(_reviewDate(row['created_at']), style: Theme.of(context).textTheme.bodySmall),
                    ]),
                    if ((row['title'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(row['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                    if ((row['review'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(row['review'].toString()),
                    ],
                  ],
                ),
              ),
            )),
        ],
      );
    },
  );

  String _reviewDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    return date.day.toString().padLeft(2, '0') + '/' +
        date.month.toString().padLeft(2, '0') + '/' + date.year.toString();
  }
}

class _BusinessHoursSection extends StatefulWidget {
  const _BusinessHoursSection({required this.businessId});
  final String businessId;

  @override
  State<_BusinessHoursSection> createState() => _BusinessHoursSectionState();
}

class _BusinessHoursSectionState extends State<_BusinessHoursSection> {
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    final response = await Supabase.instance.client.rpc(
      'get_public_business_hours',
      params: {'p_business_id': widget.businessId},
    );
    if (response is! List) return const [];
    return response.cast<Map<String, dynamic>>();
  }

  @override
  void didUpdateWidget(covariant _BusinessHoursSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.businessId != widget.businessId) _future = _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _future,
    builder: (context, snapshot) {
      final rows = snapshot.data;
      if (snapshot.hasError || rows == null || rows.isEmpty) return const SizedBox.shrink();
      const days = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
      final today = DateTime.now().weekday % 7;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Opening hours', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: rows.map((row) {
                final databaseDay = (row['day_of_week'] as num).toInt();
                final day = databaseWeekdayToUi(databaseDay);
                final closed = row['is_closed'] == true;
                final allDay = row['is_24_hours'] == true;
                final opening = row['opening_time']?.toString().substring(0, 5);
                final closing = row['closing_time']?.toString().substring(0, 5);
                final value = closed
                    ? 'Closed'
                    : allDay
                        ? 'Open 24 hours'
                        : (opening ?? '--:--') + ' – ' + (closing ?? '--:--');
                return ListTile(
                  dense: true,
                  title: Text(days[day], style: TextStyle(
                    fontWeight: day == today ? FontWeight.w800 : FontWeight.w400,
                  )),
                  trailing: Text(value, style: TextStyle(
                    color: closed ? Theme.of(context).colorScheme.error : Theme.of(context).colorScheme.onSurface,
                    fontWeight: day == today ? FontWeight.w700 : FontWeight.w400,
                  )),
                );
              }).toList(),
            ),
          ),
        ],
      );
    },
  );
}

class _BusinessGallerySection extends StatefulWidget {
  const _BusinessGallerySection({required this.businessId});
  final String businessId;

  @override
  State<_BusinessGallerySection> createState() => _BusinessGallerySectionState();
}

class _BusinessGallerySectionState extends State<_BusinessGallerySection> {
  late Future<List<String>> _future = _loadImages();

  Future<List<String>> _loadImages() async {
    final rows = await Supabase.instance.client.rpc(
      'get_public_business_gallery',
      params: {'p_business_id': widget.businessId},
    );
    if (rows is! List || rows.isEmpty) return const [];
    final media = SupabaseMediaService();
    final urls = <String>[];
    for (final row in rows.cast<Map<String, dynamic>>()) {
      final id = row['media_id']?.toString();
      if (id == null || id.isEmpty) continue;
      final url = await media.getUrl(mediaId: id);
      if (url != null && url.isNotEmpty) urls.add(url);
    }
    return urls;
  }

  @override
  void didUpdateWidget(covariant _BusinessGallerySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.businessId != widget.businessId) _future = _loadImages();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasError || snapshot.data == null || snapshot.data!.isEmpty) {
        return const SizedBox.shrink();
      }
      final images = snapshot.data!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Gallery', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) => ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  images[index],
                  width: 148,
                  height: 112,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _BusinessProductsSection extends StatelessWidget {
  const _BusinessProductsSection({required this.businessId});
  final String businessId;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: Supabase.instance.client.rpc('get_public_business_products', params: {
      'p_business_id': businessId, 'p_limit': 12, 'p_offset': 0,
    }).then((rows) => (rows as List).cast<Map<String, dynamic>>()),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const LinearProgressIndicator();
      }
      if (snapshot.hasError || snapshot.data == null || snapshot.data!.isEmpty) {
        return const SizedBox.shrink();
      }
      final products = snapshot.data!;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Products', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        SizedBox(
          height: 184,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final product = products[index];
              final image = product['thumbnail_url']?.toString() ?? '';
              final price = (product['selling_price'] as num?)?.toDouble();
              return SizedBox(
                width: 148,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => ProductDetailsPage(productId: product['id'].toString()),
                    )),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: SizedBox(
                          width: double.infinity,
                          child: image.isEmpty
                            ? const ColoredBox(color: Color(0xFFEAF5F3), child: Icon(Icons.inventory_2_outlined, size: 36))
                            : Image.network(image, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFEAF5F3), child: Icon(Icons.inventory_2_outlined))),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(9),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(product['product_name']?.toString() ?? 'Product', maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                          if (price != null) Text('₹${price.toStringAsFixed(0)}'),
                        ]),
                      ),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      ]);
    },
  );
}

class _BusinessServicesSection extends StatelessWidget {
  const _BusinessServicesSection({required this.businessId});
  final String businessId;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
    future: Supabase.instance.client.rpc('get_public_business_services', params: {
      'p_business_id': businessId, 'p_limit': 12, 'p_offset': 0,
    }).then((rows) => (rows as List).cast<Map<String, dynamic>>()),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const LinearProgressIndicator();
      }
      if (snapshot.hasError || snapshot.data == null || snapshot.data!.isEmpty) {
        return const SizedBox.shrink();
      }
      final services = snapshot.data!;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Services', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        ...services.map((service) => Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.handyman_outlined)),
            title: Text(service['service_name']?.toString() ?? 'Service'),
            subtitle: Text(service['short_description']?.toString() ?? ''),
            trailing: service['price'] == null
              ? const Icon(Icons.chevron_right_rounded)
              : Text('₹${(service['price'] as num).toStringAsFixed(0)}'),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              builder: (sheetContext) => SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(service['service_name']?.toString() ?? 'Service', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 10),
                    Text(service['description']?.toString().isNotEmpty == true
                      ? service['description'].toString()
                      : service['short_description']?.toString() ?? 'No description available.'),
                    const SizedBox(height: 12),
                    if (service['booking_required'] == true)
                      const Text('Booking required'),
                  ]),
                ),
              ),
            ),
          ),
        )),
      ]);
    },
  );
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon, color: TwimziColors.primary),
      title: Text(label),
      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
      onTap: onTap,
    ),
  );
}