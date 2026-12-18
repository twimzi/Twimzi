import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/service.dart';
import '../../../favorites/domain/entities/favorite.dart';
import '../../../favorites/presentation/widgets/favorite_toggle_button.dart';

class ServiceListPage extends StatefulWidget {
  const ServiceListPage({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<ServiceListPage> createState() => _ServiceListPageState();
}

class _ServiceListPageState extends State<ServiceListPage> {
  final _client = Supabase.instance.client;
  final _searchController = TextEditingController();
  late Future<List<ServiceModel>> _future;
  String _query = '';

  Future<List<ServiceModel>> _load() async {
    final rows = await _client.rpc('get_public_services', params: {
      'p_search': _query.isEmpty ? null : _query,
      'p_limit': 100,
      'p_offset': 0,
    });
    return (rows as List).cast<Map<String, dynamic>>()
      .map(ServiceModel.fromJson).toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery.trim();
    _searchController.text = _query;
    _future = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    _query = value.trim();
    setState(() => _future = _load());
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _requestBooking(ServiceModel service) async {
    if (_client.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to request a service booking.')),
      );
      return;
    }
    final notes = TextEditingController();
    var date = DateTime.now().add(const Duration(days: 1));
    var time = const TimeOfDay(hour: 10, minute: 0);
    var saving = false;
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(context).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Request service booking', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(service.serviceName, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: const Text('Booking date'),
                  subtitle: Text('${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'),
                  onTap: saving ? null : () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 180)),
                    );
                    if (picked != null) setSheetState(() => date = picked);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.access_time_rounded),
                  title: const Text('Start time'),
                  subtitle: Text(time.format(context)),
                  onTap: saving ? null : () async {
                    final picked = await showTimePicker(context: context, initialTime: time);
                    if (picked != null) setSheetState(() => time = picked);
                  },
                ),
                TextField(
                  controller: notes,
                  maxLength: 500,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Notes for the business (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(width: double.infinity, child: FilledButton.icon(
                  onPressed: saving ? null : () async {
                    setSheetState(() => saving = true);
                    try {
                      await _client.rpc('create_service_booking', params: {
                        'p_service_id': service.id,
                        'p_booking_date': date.toIso8601String().split('T').first,
                        'p_start_time': time.hour.toString().padLeft(2, '0') + ':' +
                            time.minute.toString().padLeft(2, '0') + ':00',
                        'p_notes': notes.text.trim().isEmpty ? null : notes.text.trim(),
                      });
                      if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                    } catch (error) {
                      if (sheetContext.mounted) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          SnackBar(content: Text('Booking request failed: $error')),
                        );
                        setSheetState(() => saving = false);
                      }
                    }
                  },
                  icon: saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.event_available_outlined),
                  label: Text(saving ? 'Sending request...' : 'Request booking'),
                )),
              ],
            ),
          ),
        ),
      ),
    );
    notes.dispose();
    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking request sent. Check My Bookings for updates.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Services'),
      actions: [
        IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded)),
      ],
    ),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: TextField(
          controller: _searchController,
          onSubmitted: _search,
          onChanged: (value) {
            if (value.trim().isEmpty) _search('');
          },
          decoration: InputDecoration(
            hintText: 'Search services',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              onPressed: () {
                _searchController.clear();
                _search('');
              },
              icon: const Icon(Icons.close_rounded),
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      Expanded(
        child: FutureBuilder<List<ServiceModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) return _ServiceState(
              icon: Icons.cloud_off_outlined,
              title: 'Services could not be loaded',
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
            final items = snapshot.data ?? [];
            if (items.isEmpty) return _ServiceState(
              icon: Icons.handyman_outlined,
              title: _query.isEmpty ? 'No public services yet' : 'No matching services',
              message: _query.isEmpty
                ? 'Services from approved businesses will appear here.'
                : 'Try another service name.',
              onRetry: _refresh,
            );
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final service = items[index];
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
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FavoriteToggleButton(entityId: service.id, type: FavoriteType.service, iconOnly: true),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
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
                                const SizedBox(height: 18),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _requestBooking(service);
                                    },
                                    icon: const Icon(Icons.event_available_outlined),
                                    label: const Text('Request booking'),
                                  ),
                                ),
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
