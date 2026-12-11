import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

class BusinessBookingsPage extends StatefulWidget {
  const BusinessBookingsPage({super.key, required this.businessId, required this.businessName});
  final String businessId;
  final String businessName;

  @override
  State<BusinessBookingsPage> createState() => _BusinessBookingsPageState();
}

class _BusinessBookingsPageState extends State<BusinessBookingsPage> {
  final _client = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _future = _load();
  String? _updatingId;

  Future<List<Map<String, dynamic>>> _load() async {
    final response = await _client.rpc('get_business_service_bookings', params: {
      'p_business_id': widget.businessId,
      'p_limit': 100,
      'p_offset': 0,
    });
    if (response is! List) return const [];
    return response.cast<Map<String, dynamic>>();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _update(Map<String, dynamic> booking, String status) async {
    final id = booking['id'].toString();
    setState(() => _updatingId = id);
    try {
      await _client.rpc('update_business_booking_status', params: {
        'p_booking_id': id,
        'p_status': status,
      });
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking marked as $status.')),
      );
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking could not be updated: $error')),
      );
    } finally {
      if (mounted) setState(() => _updatingId = null);
    }
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'Date unavailable';
    return date.day.toString().padLeft(2, '0') + '/' +
        date.month.toString().padLeft(2, '0') + '/' + date.year.toString();
  }

  String _time(dynamic value) {
    final text = value?.toString() ?? '';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(
      title: const Text('Customer bookings'),
      actions: [IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined, size: 44),
              const SizedBox(height: 10),
              const Text('Customer bookings could not be loaded.'),
              TextButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Retry')),
            ]),
          ));
        }
        final rows = snapshot.data ?? const [];
        if (rows.isEmpty) {
          return const Center(child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('No service booking requests yet. New requests will appear here.'),
          ));
        }
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final row = rows[index];
              final status = row['booking_status']?.toString() ?? 'pending';
              final busy = _updatingId == row['id'].toString();
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(row['service_name']?.toString() ?? 'Service booking',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                      Text(status.toUpperCase(), style: TextStyle(
                        color: status == 'confirmed' ? Colors.green : status == 'cancelled' ? Colors.red : Colors.orange,
                        fontWeight: FontWeight.w800, fontSize: 11,
                      )),
                    ]),
                    const SizedBox(height: 8),
                    Text(_date(row['booking_date']) + ' • ' +
                      _time(row['start_time']) + ' – ' + _time(row['end_time'])),
                    if (row['amount'] is num)
                      Text('Amount: ₹${(row['amount'] as num).toStringAsFixed(0)}'),
                    if ((row['notes'] ?? '').toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('Customer notes: ${row['notes']}'),
                      ),
                    if (status == 'pending' || status == 'confirmed')
                      Wrap(
                        spacing: 8,
                        children: [
                          if (status == 'pending')
                            FilledButton.tonal(
                              onPressed: busy ? null : () => _update(row, 'confirmed'),
                              child: Text(busy ? 'Updating...' : 'Confirm'),
                            ),
                          OutlinedButton(
                            onPressed: busy ? null : () => _update(row, 'cancelled'),
                            child: const Text('Cancel'),
                          ),
                          if (status == 'confirmed')
                            OutlinedButton(
                              onPressed: busy ? null : () => _update(row, 'completed'),
                              child: const Text('Mark completed'),
                            ),
                        ],
                      ),
                  ]),
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
