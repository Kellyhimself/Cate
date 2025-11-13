import 'package:flutter/material.dart';

class DashboardHeroHeader extends StatelessWidget {
  const DashboardHeroHeader({
    super.key,
    required this.onUploadTap,
    required this.onMetricsTap,
    required this.onSessionsTap,
  });

  final VoidCallback onUploadTap;
  final VoidCallback onMetricsTap;
  final VoidCallback onSessionsTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Karibu, Teacher Cate 👋',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Keep lessons fresh, review parent feedback, and lock in the upcoming meetups.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.7),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: onUploadTap,
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload new lessons'),
            ),
            OutlinedButton.icon(
              onPressed: onMetricsTap,
              icon: const Icon(Icons.auto_graph_outlined),
              label: const Text('View analytics'),
            ),
            OutlinedButton.icon(
              onPressed: onSessionsTap,
              icon: const Icon(Icons.event_available_outlined),
              label: const Text('Schedule session'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const QuickStatsRow(),
      ],
    );
  }
}

class QuickStatsRow extends StatelessWidget {
  const QuickStatsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final cards = [
      _QuickStat(
        icon: Icons.school_outlined,
        label: 'Active learners',
        value: '48',
        color: colorScheme.primary,
      ),
      _QuickStat(
        icon: Icons.star_half_outlined,
        label: 'Stars this week',
        value: '126',
        color: colorScheme.tertiary,
      ),
      _QuickStat(
        icon: Icons.play_circle_outline,
        label: 'Lessons uploaded',
        value: '12',
        color: colorScheme.secondary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        const spacing = 16.0;
        final stacked = maxWidth < 720;

        if (stacked) {
          return Column(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                cards[i],
                if (i != cards.length - 1) const SizedBox(height: spacing),
              ],
            ],
          );
        }

        return Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i != cards.length - 1) const SizedBox(width: spacing),
            ],
          ],
        );
      },
    );
  }
}

class _QuickStat extends StatelessWidget {
  const _QuickStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.12),
              foregroundColor: color,
              child: Icon(icon),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
