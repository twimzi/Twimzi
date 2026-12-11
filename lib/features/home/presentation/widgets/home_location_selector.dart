import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/selected_location_provider.dart';

class HomeLocationSelector extends ConsumerWidget {
  const HomeLocationSelector({super.key});

  Future<void> _openSelector(BuildContext context, WidgetRef ref) async {
    final cityController = TextEditingController();
    String? selectedState = ref.read(selectedLocationProvider)?.state;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20, 8, 20, MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Choose your location',
                style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text('Nearby businesses will be shown only from this state.',
                style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    try {
                      await ref.read(selectedLocationProvider.notifier)
                          .useCurrentLocation();
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.my_location_rounded),
                  label: const Text('Use my current location'),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cityController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'City or area',
                  hintText: 'e.g. Ludhiana',
                  prefixIcon: Icon(Icons.location_city_rounded),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedState,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'State / Union Territory',
                  border: OutlineInputBorder(),
                ),
                items: indianStates.map((name) => DropdownMenuItem(
                  value: name, child: Text(name),
                )).toList(),
                onChanged: (value) => setSheetState(() => selectedState = value),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    final city = cityController.text.trim();
                    if (city.isEmpty || selectedState == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Enter a city and select a state.')),
                      );
                      return;
                    }
                    Navigator.pop(sheetContext);
                    try {
                      await ref.read(selectedLocationProvider.notifier)
                          .setManualLocation(city: city, stateName: selectedState!);
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
                        );
                      }
                    }
                  },
                  child: const Text('Save location'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    cityController.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(selectedLocationProvider);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _openSelector(context, ref),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_on_rounded, color: Color(0xFF0D9488), size: 17),
            const SizedBox(width: 3),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(location?.city ?? 'Set location',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    )),
                  Text(location?.state ?? 'Choose your state',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    )),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 17),
          ],
        ),
      ),
    );
  }
}
