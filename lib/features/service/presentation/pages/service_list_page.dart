import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../business/presentation/providers/business_provider.dart';
import '../providers/owner_service_provider.dart';

import '../../../../core/theme/app_colors.dart';

class ServiceListPage extends ConsumerStatefulWidget {
  const ServiceListPage({super.key});

  @override
  ConsumerState<ServiceListPage> createState() => _ServiceListPageState();
}

class _ServiceListPageState extends ConsumerState<ServiceListPage> {
  String _query = '';
  bool _activeOnly = false;

  @override
  Widget build(BuildContext context) {
    final services = ref.watch(ownerServicesProvider);
    return Scaffold(
      backgroundColor: TwimziColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          try {
            final businesses = await ref.read(myBusinessesProvider.future);
            final active = businesses.where((item) => item.isActive && item.deletedAt == null).toList();
            if (!context.mounted) return;
            if (active.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Create an active business profile before adding a service.')),
              );
              return;
            }
            if (active.length == 1) {
              await context.push('/business/${active.first.id}/services/create');
            } else {
              final selected = await showModalBottomSheet<String>(
                context: context,
                showDragHandle: true,
                builder: (sheetContext) => SafeArea(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text('Choose a business', style: Theme.of(sheetContext).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      ...active.map((business) => ListTile(
                        leading: const Icon(Icons.storefront_outlined),
                        title: Text(business.businessName),
                        onTap: () => Navigator.pop(sheetContext, business.id),
                      )),
                    ],
                  ),
                ),
              );
              if (selected != null && context.mounted) {
                await context.push('/business/$selected/services/create');
              }
            }
            ref.invalidate(ownerServicesProvider);
          } catch (error) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Could not load your businesses: $error')),
              );
            }
          }
        },
        backgroundColor: TwimziColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Service'),
      ),
      appBar: AppBar(
        title: const Text('My services'),
        actions: [
          IconButton(
            tooltip: 'Refresh services',
            onPressed: () => ref.invalidate(ownerServicesProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search your services',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () => setState(() => _query = ''),
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text('Manage your published services',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: TwimziColors.textSecondary)),
                ),
                FilterChip(
                  label: const Text('Active only'),
                  selected: _activeOnly,
                  onSelected: (value) => setState(() => _activeOnly = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: services.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => _ServicesState(
                icon: Icons.cloud_off_outlined,
                title: 'Services could not be loaded',
                message: error is AuthException
                    ? error.message
                    : 'Check your connection and try again.',
                action: 'Retry',
                onPressed: () => ref.invalidate(ownerServicesProvider),
              ),
              data: (items) {
                final filtered = items.where((item) {
                  final active = item['is_active'] == true;
                  if (_activeOnly && !active) return false;
                  if (_query.isEmpty) return true;
                  final search = [
                    item['service_name'],
                    item['short_description'],
                    item['description'],
                    item['pricing_type'],
                  ].whereType<Object>().join(' ').toLowerCase();
                  return search.contains(_query);
                }).toList(growable: false);

                if (items.isEmpty) {
                  return _ServicesState(
                    icon: Icons.handyman_outlined,
                    title: 'No services added yet',
                    message: 'Services associated with your business profiles will appear here.',
                    action: 'Add Service',
                    onPressed: () async {
                      try {
                        final businesses = await ref.read(myBusinessesProvider.future);
                        final active = businesses
                            .where((business) =>
                                business.isActive && business.deletedAt == null)
                            .toList();
                        if (!context.mounted) return;
                        String? selectedBusiness;
                        if (active.length == 1) {
                          selectedBusiness = active.first.id;
                        } else if (active.length > 1) {
                          selectedBusiness = await showModalBottomSheet<String>(
                            context: context,
                            showDragHandle: true,
                            builder: (sheetContext) => SafeArea(
                              child: ListView(
                                shrinkWrap: true,
                                padding: const EdgeInsets.all(16),
                                children: [
                                  const Text('Choose a business'),
                                  ...active.map((business) => ListTile(
                                        title: Text(business.businessName),
                                        onTap: () => Navigator.pop(
                                          sheetContext,
                                          business.id,
                                        ),
                                      )),
                                ],
                              ),
                            ),
                          );
                        }
                        if (selectedBusiness == null) {
                          if (active.isEmpty && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Create an active business profile before adding a service.',
                                ),
                              ),
                            );
                          }
                          return;
                        }
                        if (!context.mounted) return;
                        await context.push(
                          '/business/$selectedBusiness/services/create',
                        );
                        ref.invalidate(ownerServicesProvider);
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Could not load your businesses: $error',
                              ),
                            ),
                          );
                        }
                      }
                    },
                  );
                }
                if (filtered.isEmpty) {
                  return const _ServicesState(
                    icon: Icons.search_off_rounded,
                    title: 'No matching services',
                    message: 'Try a different name or clear the active-only filter.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(ownerServicesProvider),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _ServiceCard(
                      service: filtered[index],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});
  final Map<String, dynamic> service;

  @override
  Widget build(BuildContext context) {
    final name = service['service_name']?.toString() ?? 'Service';
    final description = service['short_description']?.toString() ?? '';
    final active = service['is_active'] == true;
    final featured = service['is_featured'] == true;
    final price = (service['starting_price'] as num?)?.toDouble() ?? 0;
    final duration = (service['duration_minutes'] as num?)?.toInt() ?? 0;


    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: Theme.of(sheetContext).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text((service['description'] ?? description).toString()),
                  const SizedBox(height: 14),
                  Text(
                    price > 0 ? '₹${price.toStringAsFixed(2)}' : 'Price on request',
                    style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                      color: TwimziColors.primary, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text('Estimated duration: ${duration > 0 ? '$duration min' : 'Not specified'}'),
                ],
              ),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 88,
                  height: 88,
                  color: TwimziColors.primary.withValues(alpha: .09),
                  child: const Icon(Icons.handyman_outlined, color: TwimziColors.primary, size: 34),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                      if (featured) const Icon(Icons.star_rounded, color: TwimziColors.accent, size: 20),
                    ]),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(description, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: TwimziColors.textSecondary)),
                    ],
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Text(price > 0 ? '₹${price.toStringAsFixed(0)}' : 'Price on request',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: TwimziColors.primary, fontWeight: FontWeight.w700)),
                      if (duration > 0) Text('• $duration min',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: TwimziColors.textSecondary)),
                      _StatusPill(active: active),
                    ]),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.active});
  final bool active;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: active ? TwimziColors.primary.withValues(alpha: .10) : Colors.orange.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(active ? 'Active' : 'Draft',
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
        color: active ? TwimziColors.primary : Colors.deepOrange)),
  );
}

class _ServicesState extends StatelessWidget {
  const _ServicesState({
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
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: TwimziColors.primary),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        if (action != null) ...[
          const SizedBox(height: 12),
          FilledButton(onPressed: onPressed, child: Text(action!)),
        ],
      ]),
    ),
  );
}
