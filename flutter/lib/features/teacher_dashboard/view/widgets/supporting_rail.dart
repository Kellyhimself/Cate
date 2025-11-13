import 'package:flutter/material.dart';

class SupportingRail extends StatelessWidget {
  const SupportingRail({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
        border: Border(
          left: BorderSide(
            color: theme.colorScheme.outlineVariant.withOpacity(0.4),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            _RailSectionTitle(title: 'Recent activity'),
            SizedBox(height: 16),
            _ActivityList(),
            SizedBox(height: 32),
            _RailSectionTitle(title: 'Quick links'),
            SizedBox(height: 16),
            _QuickLinkList(),
          ],
        ),
      ),
    );
  }
}

class _RailSectionTitle extends StatelessWidget {
  const _RailSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _ActivityList extends StatelessWidget {
  const _ActivityList();

  @override
  Widget build(BuildContext context) {
    final entries = const [
      _ActivityEntry(
        icon: Icons.cloud_done_outlined,
        description: 'Uploaded “Shapes Warm-Up”',
        timestamp: '3 minutes ago',
      ),
      _ActivityEntry(
        icon: Icons.star_rate_outlined,
        description: 'PP2 stars average bumped to 4.8 ⭐️',
        timestamp: '1 hour ago',
      ),
      _ActivityEntry(
        icon: Icons.event_available_outlined,
        description: 'Saturday Playgroup confirmed 8/12 seats',
        timestamp: '2 hours ago',
      ),
    ];

    return Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          entries[i],
          if (i != entries.length - 1) const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _ActivityEntry extends StatelessWidget {
  const _ActivityEntry({
    required this.icon,
    required this.description,
    required this.timestamp,
  });

  final IconData icon;
  final String description;
  final String timestamp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: theme.colorScheme.secondary.withOpacity(0.12),
          foregroundColor: theme.colorScheme.secondary,
          child: Icon(icon, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                description,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                timestamp,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickLinkList extends StatelessWidget {
  const _QuickLinkList();

  @override
  Widget build(BuildContext context) {
    final links = const [
      _QuickLink(icon: Icons.help_outline, label: 'Knowledge base'),
      _QuickLink(icon: Icons.support_agent, label: 'Contact support'),
      _QuickLink(icon: Icons.description_outlined, label: 'Daraja documentation'),
    ];

    return Column(
      children: [
        for (var i = 0; i < links.length; i++) ...[
          links[i],
          if (i != links.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () {},
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        minimumSize: const Size.fromHeight(44),
      ),
    );
  }
}
