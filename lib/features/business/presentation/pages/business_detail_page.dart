import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../chat/presentation/pages/chat_page.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/business_provider.dart';
import '../../../product/presentation/pages/product_details_page.dart';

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
            flexibleSpace: FlexibleSpaceBar(
              title: Text(item.businessName, maxLines: 1, overflow: TextOverflow.ellipsis),
              background: Container(
                decoration: const BoxDecoration(gradient: LinearGradient(
                  colors: [TwimziColors.primary, TwimziColors.primaryDark],
                  begin: Alignment.topLeft, end: Alignment.bottomRight)),
                child: const Center(child: Icon(Icons.storefront_rounded,
                  size: 76, color: Colors.white70)),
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
              const SizedBox(height: 26),
              Text('About this business', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text((item.description ?? '').trim().isEmpty
                ? 'No business description has been added yet.' : item.description!,
                style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 24),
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