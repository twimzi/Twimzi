import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/service_provider.dart';

class ServiceListPage extends ConsumerStatefulWidget {
  const ServiceListPage({super.key});

  @override
  ConsumerState<ServiceListPage> createState() => _ServiceListPageState();
}

class _ServiceListPageState extends ConsumerState<ServiceListPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final services = ref.watch(serviceRepositoryProvider).watchServices();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Services'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search services...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty ? null : IconButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
                icon: const Icon(Icons.close_rounded),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder(
            stream: services,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return _ServiceState(
                  icon: Icons.cloud_off_outlined,
                  title: 'Services could not be loaded',
                  message: snapshot.error.toString(),
                  onRetry: () => setState(() {}),
                );
              }
              final all = snapshot.data ?? [];
              final visible = all.where((service) =>
                service.isActive && service.deletedAt == null &&
                (_query.isEmpty ||
                  service.serviceName.toLowerCase().contains(_query) ||
                  (service.shortDescription ?? '').toLowerCase().contains(_query))
              ).toList();
              if (visible.isEmpty) return _ServiceState(
                icon: Icons.handyman_outlined,
                title: _query.isEmpty ? 'No published services yet' : 'No matching services',
                message: _query.isEmpty
                  ? 'Services published by businesses will appear here.'
                  : 'Try another service name.',
              );
              return RefreshIndicator(
                onRefresh: () async => setState(() {}),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final service = visible[index];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: CircleAvatar(
                          radius: 28,
                          backgroundColor: const Color(0xFFEAF5F3),
                          child: Icon(Icons.handyman_outlined,
                            color: Theme.of(context).colorScheme.primary),
                        ),
                        title: Text(service.serviceName,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text([
                          if ((service.shortDescription ?? '').isNotEmpty) service.shortDescription!,
                          'From ₹${service.startingPrice.toStringAsFixed(0)}',
                          if (service.durationMinutes != null && service.durationMinutes! > 0)
                            '${service.durationMinutes} min',
                        ].join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          builder: (context) => SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(service.serviceName,
                                    style: Theme.of(context).textTheme.titleLarge),
                                  const SizedBox(height: 10),
                                  Text(service.description?.isNotEmpty == true
                                    ? service.description! : service.shortDescription ?? 'No description available.'),
                                  const SizedBox(height: 14),
                                  Text('Starting price: ₹${service.startingPrice.toStringAsFixed(0)}'),
                                  if (service.durationMinutes != null)
                                    Text('Duration: ${service.durationMinutes} minutes'),
                                ],
                              ),
                            ),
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
      ]),
    );
  }
}

class _ServiceState extends StatelessWidget {
  const _ServiceState({required this.icon, required this.title, required this.message, this.onRetry});
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 14),
        Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        if (onRetry != null) TextButton.icon(
          onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: const Text('Retry')),
      ]),
    ),
  );
}
