import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/business_registration_provider.dart';
import '../widgets/business_step_1.dart';
import '../widgets/business_step_2.dart';
import '../widgets/business_step_3.dart';
import '../widgets/business_step_4.dart';
import '../widgets/business_step_5.dart';

class BusinessRegistrationPage extends ConsumerStatefulWidget {
  const BusinessRegistrationPage({super.key});

  @override
  ConsumerState<BusinessRegistrationPage> createState() =>
      _BusinessRegistrationPageState();
}

class _BusinessRegistrationPageState
    extends ConsumerState<BusinessRegistrationPage> {
  int _currentStep = 0;
  final PageController _pageController = PageController();

  String get _title => const [
        'Business information',
        'Business location',
        'Contact details',
        'Brand identity',
        'Review and submit',
      ][_currentStep];

  void _showValidationMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _nextStep() {
    final details = ref.read(businessRegistrationProvider);
    final isValid = switch (_currentStep) {
      0 => details.isStep1Valid,
      1 => details.isStep2Valid,
      2 => details.isStep3Valid,
      _ => true,
    };

    if (!isValid) {
      final message = switch (_currentStep) {
        0 => 'Enter the business name, type and category to continue.',
        1 => 'Complete the address, city, state and country to continue.',
        2 => 'Enter a business phone number to continue.',
        _ => 'Please review your details.',
      };
      _showValidationMessage(message);
      return;
    }

    if (_currentStep >= 4) return;
    setState(() => _currentStep++);
    _pageController.animateToPage(
      _currentStep,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _previousStep() {
    if (_currentStep == 0) return;
    setState(() => _currentStep--);
    _pageController.animateToPage(
      _currentStep,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final registration = ref.watch(businessRegistrationProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create business profile'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('STEP ${_currentStep + 1} OF 5',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      )),
                    const Spacer(),
                    Text('${((_currentStep + 1) * 20)}%',
                      style: Theme.of(context).textTheme.labelMedium),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: (_currentStep + 1) / 5,
                    minHeight: 7,
                  ),
                ),
                const SizedBox(height: 14),
                Text(_title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'A complete profile helps customers discover and trust your business.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: const [
                BusinessStep1(),
                BusinessStep2(),
                BusinessStep3(),
                BusinessStep4(),
                BusinessStep5(),
              ],
            ),
          ),
          if (_currentStep < 4)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: registration.isSubmitting ? null : _nextStep,
                    child: const Text('Continue'),
                  ),
                ),
              ),
            )
          else
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: registration.isSubmitting ? null : _previousStep,
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Back to edit details'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}