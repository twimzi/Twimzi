import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  final _client = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _future = _load();
  bool _cancelling = false;

  Future<List<Map<String, dynamic>>> _load() async {
    final response = await _client.rpc(
      'get_my_service_bookings',
      params: {'p_limit': 100, 'p_offset': 0},
    );
    if (response is! List) return const [];
    return response.cast<Map<String, dynamic>>();
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _cancel(String bookingId) async {
    if (_cancelling) return;
    setState(() => _cancelling = true);
    try {
      await _client.rpc('cancel_my_service_booking', params: {'p_booking_id': bookingId});
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking request cancelled.')),
      );
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not cancel booking: $error')),
      );
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  String _date(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return 'Date pending';
    return parsed.day.toString().padLeft(2, '0') + '/' +
        parsed.month.toString().padLeft(2, '0') + '/' + parsed.year.toString();
  }

  String _time(dynamic value) {
    final text = value?.toString() ?? '';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed': return Colors.green;
      case 'cancelled': return Colors.red;
      case 'completed': return Colors.blue;
      default: return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(
      title: const Text('My bookings'),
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
              const Text('Bookings could not be loaded.'),
              TextButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Retry')),
            ]),
          ));
        }
        final rows = snapshot.data ?? const [];
        if (rows.isEmpty) {
          return const Center(child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('You have no service bookings yet. Your booking requests will appear here.'),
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
              final canCancel = status == 'pending';
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(row['service_name']?.toString() ?? 'Service booking',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                      Text(status.toUpperCase(), style: TextStyle(
                        color: _statusColor(status), fontWeight: FontWeight.w800, fontSize: 11,
                      )),
                    ]),
                    const SizedBox(height: 4),
                    Text(row['business_name']?.toString() ?? ''),
                    const SizedBox(height: 10),
                    Text(_date(row['booking_date']) + ' • ' +
                      _time(row['start_time']) + ' – ' + _time(row['end_time'])),
                    if (row['amount'] is num)
                      Text('Amount: ₹${(row['amount'] as num).toStringAsFixed(0)}'),
                    if ((row['notes'] ?? '').toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('Notes: ${row['notes']}'),
                      ),
                    if (canCancel) Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _cancelling ? null : () => _cancel(row['id'].toString()),
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text('Cancel request'),
                      ),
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
