import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/dashboard_metrics.dart';
import '../../service/teacher_metrics_service.dart';
import 'dashboard_utils.dart';

class MetricsPanel extends StatefulWidget {
  const MetricsPanel({super.key});

  @override
  State<MetricsPanel> createState() => _MetricsPanelState();
}

class _MetricsPanelState extends State<MetricsPanel> {
  late TeacherMetricsService _metricsService;
  Future<TeacherDashboardMetrics>? _metricsFuture;
  bool _didInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInit) {
      _metricsService = context.read<TeacherMetricsService>();
      _metricsFuture = _metricsService.fetchMetrics();
      _didInit = true;
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _metricsFuture = _metricsService.fetchMetrics();
    });
    await _metricsFuture;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TeacherDashboardMetrics>(
      future: _metricsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return DashboardErrorState(
            error: snapshot.error.toString(),
            onRetry: _refresh,
            title: 'Could not load metrics',
          );
        }
        final metrics = snapshot.data;
        if (metrics == null) {
          return DashboardErrorState(
            error: 'No metrics available.',
            onRetry: _refresh,
            title: 'Metrics unavailable',
          );
        }

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              MetricsSummaryCards(metrics: metrics),
              const SizedBox(height: 24),
              FeedbackInsightsCard(summary: metrics.feedbackSummary),
              const SizedBox(height: 24),
              PlanBreakdownCard(planBreakdown: metrics.planBreakdown),
              const SizedBox(height: 24),
              MonthlyEarningsCard(earnings: metrics.monthlyEarnings),
              const SizedBox(height: 24),
              RecentPaymentsCard(payments: metrics.recentPayments),
            ],
          ),
        );
      },
    );
  }
}

class MetricsSummaryCards extends StatelessWidget {
  const MetricsSummaryCards({super.key, required this.metrics});

  final TeacherDashboardMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = NumberFormat.currency(symbol: 'KES ');
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _SummaryCard(
          title: 'Active learners',
          value: metrics.activeLearners.toString(),
          subtitle:
              '${metrics.totalChildren} total children • ${metrics.attendanceRate.toStringAsFixed(1)}% attendance',
          icon: Icons.school_outlined,
          color: theme.colorScheme.primary,
        ),
        _SummaryCard(
          title: 'New signups (7 days)',
          value: metrics.newSignupsLast7Days.toString(),
          subtitle: 'Pending payments: ${metrics.pendingPayments}',
          icon: Icons.trending_up,
          color: theme.colorScheme.tertiary,
        ),
        _SummaryCard(
          title: 'Total earnings',
          value: currency.format(metrics.totalEarnings),
          subtitle: 'This month: ${currency.format(metrics.earningsThisMonth)}',
          icon: Icons.payments_outlined,
          color: theme.colorScheme.secondary,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 280,
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withOpacity(0.15),
                    foregroundColor: color,
                    child: Icon(icon),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FeedbackInsightsCard extends StatelessWidget {
  const FeedbackInsightsCard({super.key, required this.summary});

  final LessonFeedbackSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Stars from families',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text(
                    '${summary.totalFeedback} responses',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  backgroundColor: theme.colorScheme.primaryContainer,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.secondaryContainer,
                  foregroundColor: theme.colorScheme.secondary,
                  child: const Icon(Icons.star_rounded, size: 32),
                ),
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.averageRating.toStringAsFixed(1),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Average rating across recent lessons',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (summary.topLessons.isEmpty)
              Text(
                'No feedback yet. Once parents begin sharing stars, top lessons will appear here.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              )
            else
              Column(
                children: summary.topLessons.map((lesson) {
                  final title =
                      lesson.title.isEmpty ? 'Lesson ${lesson.mediaAssetId}' : lesson.title;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor:
                            theme.colorScheme.tertiaryContainer,
                        foregroundColor: theme.colorScheme.tertiary,
                        child: Text(
                          lesson.averageRating.toStringAsFixed(1),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(title),
                      subtitle: Text(
                        '${lesson.feedbackCount} families shared stars',
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class PlanBreakdownCard extends StatelessWidget {
  const PlanBreakdownCard({super.key, required this.planBreakdown});

  final List<PlanBreakdown> planBreakdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = NumberFormat.currency(symbol: 'KES ');

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Plan performance',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (planBreakdown.isEmpty)
              Text(
                'No enrolments yet. Once parents subscribe, plan analytics will appear here.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Plan')),
                    DataColumn(label: Text('Learners')),
                    DataColumn(label: Text('Earnings')),
                  ],
                  rows: planBreakdown
                      .map(
                        (entry) => DataRow(
                          cells: [
                            DataCell(Text(formatPlanLabel(entry.plan))),
                            DataCell(Text(entry.learnerCount.toString())),
                            DataCell(Text(currency.format(entry.totalEarnings))),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class MonthlyEarningsCard extends StatelessWidget {
  const MonthlyEarningsCard({super.key, required this.earnings});

  final List<MonthlyEarning> earnings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = NumberFormat.currency(symbol: 'KES ');

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly earnings (last 6 months)',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (earnings.isEmpty)
              Text(
                'No payment history yet. Earnings will show as soon as parents complete subscriptions.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              )
            else
              Column(
                children: earnings
                    .map(
                      (entry) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_month_outlined),
                        title: Text(entry.month),
                        trailing: Text(
                          currency.format(entry.total),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class RecentPaymentsCard extends StatelessWidget {
  const RecentPaymentsCard({super.key, required this.payments});

  final List<PaymentSummary> payments;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = NumberFormat.currency(symbol: 'KES ');

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent payments',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (payments.isEmpty)
              Text(
                'No payments recorded yet.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              )
            else
              Column(
                children: payments
                    .map(
                      (payment) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          payment.status == 'success'
                              ? Icons.check_circle_outline
                              : Icons.pending_outlined,
                          color: payment.status == 'success'
                              ? theme.colorScheme.secondary
                              : theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                        title: Text(currency.format(payment.amountKes)),
                        subtitle: Text(
                          '${formatPlanLabel(payment.plan ?? '')} • ${DateFormat('MMM d, h:mm a').format(payment.createdAt.toLocal())}',
                        ),
                        trailing: Text(
                          payment.status.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}
