import 'package:flutter/material.dart';

class DashboardCardConfig {
  DashboardCardConfig({
    this.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.height,
  });

  final Key? key;
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget body;
  final double height;
}

class ResponsiveCardGrid extends StatelessWidget {
  const ResponsiveCardGrid({super.key, required this.cards, this.maxColumns = 3});

  final List<DashboardCardConfig> cards;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        const spacing = 24.0;
        final columns = maxWidth >= 1400
            ? maxColumns
            : maxWidth >= 900
                ? (maxColumns > 2 ? 2 : maxColumns)
                : 1;
        final itemWidth = columns == 1
            ? maxWidth
            : (maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards.map((card) {
            final cardWidth = columns == 1 ? maxWidth : itemWidth;
            return SizedBox(
              key: card.key,
              width: cardWidth,
              child: SizedBox(
                height: card.height,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CardHeader(
                        icon: card.icon,
                        title: card.title,
                        subtitle: card.subtitle,
                      ),
                      const Divider(height: 1),
                      Expanded(child: card.body),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: theme.colorScheme.primary.withOpacity(0.12),
            foregroundColor: theme.colorScheme.primary,
            child: Icon(icon),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
