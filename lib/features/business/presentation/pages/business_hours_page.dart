import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/utils/business_workflow_utils.dart';

class BusinessHoursPage extends StatefulWidget {
  const BusinessHoursPage({super.key, required this.businessId});
  final String businessId;

  @override
  State<BusinessHoursPage> createState() => _BusinessHoursPageState();
}

class _BusinessHoursPageState extends State<BusinessHoursPage> {
  static const _days = [
    'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday',
  ];
  final _client = Supabase.instance.client;
  bool _loading = true;
  bool _saving = false;
  String? _branchId;
  List<Map<String, dynamic>> _branches = [];
  String? _error;
  late List<_DayHours> _hours;

  @override
  void initState() {
    super.initState();
    _hours = List.generate(7, (day) => _DayHours(
      day: day,
      opening: const TimeOfDay(hour: 9, minute: 0),
      closing: const TimeOfDay(hour: 18, minute: 0),
      isClosed: day == 0,
    ));
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('Sign in to manage business hours.');
      final branches = await _client.from('business_branches')
          .select('id,branch_name,city,is_head_office')
          .eq('business_id', widget.businessId)
          .isFilter('deleted_at', null)
          .eq('is_active', true)
          .order('is_head_office', ascending: false)
          .order('branch_name');
      _branches = (branches as List).cast<Map<String, dynamic>>();
      if (_branches.isEmpty) {
        throw const PostgrestException(message: 'Add a business location before setting opening hours.');
      }
      if (_branchId == null || !_branches.any((branch) => branch['id'].toString() == _branchId)) {
        _branchId = _branches.first['id'].toString();
      }
      await _loadSelectedBranchHours();
          .select('day_of_week,opening_time,closing_time,is_closed,is_24_hours')
          .eq('branch_id', _branchId!)
          .isFilter('deleted_at', null)
          .order('day_of_week');
    } catch (error) {
      _branchId = null;
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadSelectedBranchHours() async {
      if (_branchId == null) return;
      final rows = await _client.from('business_hours')
          .select('day_of_week,opening_time,closing_time,is_closed,is_24_hours')
          .eq('branch_id', _branchId!)
          .isFilter('deleted_at', null)
          .order('day_of_week');
      _hours = List.generate(7, (day) => _DayHours(
        day: day,
        opening: const TimeOfDay(hour: 9, minute: 0),
        closing: const TimeOfDay(hour: 18, minute: 0),
        isClosed: day == 0,
      ));
      for (final row in (rows as List).cast<Map<String, dynamic>>()) {
        final databaseDay = (row['day_of_week'] as num).toInt();
        if (databaseDay < 1 || databaseDay > 7) continue;
        final day = databaseWeekdayToUi(databaseDay);
        _hours[day] = _DayHours(
          day: day,
          opening: _parseTime(row['opening_time']) ?? const TimeOfDay(hour: 9, minute: 0),
          closing: _parseTime(row['closing_time']) ?? const TimeOfDay(hour: 18, minute: 0),
          isClosed: row['is_closed'] == true,
          is24Hours: row['is_24_hours'] == true,
        );
      }
  }

  Future<void> _selectBranch(String? id) async {
    if (id == null || id == _branchId || _saving) return;
    setState(() { _loading = true; _error = null; _branchId = id; });
    try {
      await _loadSelectedBranchHours();
    } catch (error) {
      _error = error.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  TimeOfDay? _parseTime(dynamic value) {
    if (value == null) return null;
    final parts = value.toString().split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTime(TimeOfDay time) =>
      time.hour.toString().padLeft(2, '0') + ':' +
      time.minute.toString().padLeft(2, '0') + ':00';

  Future<void> _chooseTime(int index, bool opening) async {
    final day = _hours[index];
    final initial = opening ? day.opening : day.closing;
    final selected = await showTimePicker(context: context, initialTime: initial);
    if (selected == null) return;
    setState(() {
      _hours[index] = day.copyWith(
        opening: opening ? selected : day.opening,
        closing: opening ? day.closing : selected,
      );
    });
  }

  Future<void> _save() async {
    final user = _client.auth.currentUser;
    if (user == null || _branchId == null || _saving) return;
    for (final day in _hours) {
      if (!day.isClosed && !day.is24Hours &&
          (day.closing.hour * 60 + day.closing.minute) <=
          (day.opening.hour * 60 + day.opening.minute)) {
        setState(() => _error = 'Closing time must be later than opening time for ' + _days[day.day] + '.');
        return;
      }
    }
    setState(() { _saving = true; _error = null; });
    try {
      final payload = _hours.map((day) => <String, dynamic>{
        'branch_id': _branchId,
        'day_of_week': uiWeekdayToDatabase(day.day),
        'opening_time': day.isClosed || day.is24Hours ? null : _formatTime(day.opening),
        'closing_time': day.isClosed || day.is24Hours ? null : _formatTime(day.closing),
        'is_closed': day.isClosed,
        'is_24_hours': day.is24Hours,
        'is_active': true,
        'deleted_at': null,
        'updated_by': user.id,
        'updated_at': DateTime.now().toIso8601String(),
        'created_by': user.id,
      }).toList(growable: false);
      await _client.from('business_hours').upsert(
        payload,
        onConflict: 'branch_id,day_of_week',
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Business hours saved.')),
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TwimziColors.background,
    appBar: AppBar(
      title: const Text('Business hours'),
      actions: [
        IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh_rounded)),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null && _branchId == null
            ? Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_error!, textAlign: TextAlign.center),
                  TextButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                ]),
              ))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Set the opening hours customers will see on your public profile.',
                    style: Theme.of(context).textTheme.bodyMedium),
                  if (_branches.length > 1) ...[
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _branchId,
                      decoration: const InputDecoration(
                        labelText: 'Business location',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        border: OutlineInputBorder(),
                      ),
                      items: _branches.map((branch) {
                        final id = branch['id'].toString();
                        final name = branch['branch_name']?.toString() ?? 'Branch';
                        final city = branch['city']?.toString() ?? '';
                        return DropdownMenuItem(
                          value: id,
                          child: Text(city.isEmpty ? name : '$name · $city'),
                        );
                      }).toList(),
                      onChanged: _selectBranch,
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (_error != null) Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ),
                  ..._hours.asMap().entries.map((entry) {
                    final index = entry.key;
                    final day = entry.value;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: [
                            Row(children: [
                              Expanded(child: Text(_days[day.day],
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                              Switch(
                                value: !day.isClosed,
                                onChanged: (open) => setState(() {
                                  _hours[index] = day.copyWith(isClosed: !open);
                                }),
                              ),
                              Text(day.isClosed ? 'Closed' : 'Open'),
                            ]),
                            if (!day.isClosed) ...[
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Open 24 hours'),
                                value: day.is24Hours,
                                onChanged: (value) => setState(() {
                                  _hours[index] = day.copyWith(is24Hours: value);
                                }),
                              ),
                              if (!day.is24Hours)
                                Row(children: [
                                  Expanded(child: OutlinedButton(
                                    onPressed: () => _chooseTime(index, true),
                                    child: Text('Opens ' + day.opening.format(context)),
                                  )),
                                  const SizedBox(width: 10),
                                  Expanded(child: OutlinedButton(
                                    onPressed: () => _chooseTime(index, false),
                                    child: Text('Closes ' + day.closing.format(context)),
                                  )),
                                ]),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Saving...' : 'Save business hours'),
                  ),
                ],
              ),
  );
}

class _DayHours {
  const _DayHours({
    required this.day,
    required this.opening,
    required this.closing,
    this.isClosed = false,
    this.is24Hours = false,
  });

  final int day;
  final TimeOfDay opening;
  final TimeOfDay closing;
  final bool isClosed;
  final bool is24Hours;

  _DayHours copyWith({
    TimeOfDay? opening,
    TimeOfDay? closing,
    bool? isClosed,
    bool? is24Hours,
  }) => _DayHours(
    day: day,
    opening: opening ?? this.opening,
    closing: closing ?? this.closing,
    isClosed: isClosed ?? this.isClosed,
    is24Hours: is24Hours ?? this.is24Hours,
  );
}
