import 'package:flutter/material.dart';

String formatPlanLabel(String plan) {
  switch (plan) {
    case 'pp1_digital':
      return 'PP1 Digital';
    case 'pp2_digital':
      return 'PP2 Digital';
    case 'playgroup_physical':
      return 'Playgroup Physical';
    case 'bundle':
      return 'Bundle';
    case '':
      return 'General';
    default:
      return plan.replaceAll('_', ' ').toUpperCase();
  }
}

class DashboardErrorState extends StatelessWidget {
  const DashboardErrorState({
    super.key,
    required this.error,
    required this.onRetry,
    this.icon = Icons.wifi_off_outlined,
    this.title = 'Something went wrong',
  });

  final String error;
  final Future<void> Function() onRetry;
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => onRetry(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
