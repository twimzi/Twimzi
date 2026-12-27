import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class DiscoveryStateView extends StatelessWidget {
  const DiscoveryStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  const DiscoveryStateView.error({
    super.key,
    required this.message,
    required String retryLabel,
    required VoidCallback onRetry,
    String? clearLabel,
    VoidCallback? onClear,
  })  : icon = Icons.cloud_off_rounded,
        title = 'Could not load results',
        actionLabel = retryLabel,
        onAction = onRetry,
        secondaryLabel = clearLabel,
        onSecondary = onClear;

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: TwimziColors.cyan),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: TwimziColors.textSecondary,
                    ),
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
              if (secondaryLabel != null) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onSecondary,
                  child: Text(secondaryLabel!),
                ),
              ],
            ],
          ),
        ),
      );
}

class DiscoveryLoadingView extends StatelessWidget {
  const DiscoveryLoadingView({
    super.key,
    this.label = 'Loading discovery results…',
  });

  final String label;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: TwimziColors.textSecondary,
                  ),
            ),
          ],
        ),
      );
}
