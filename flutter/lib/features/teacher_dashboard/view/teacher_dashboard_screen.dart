import 'package:flutter/material.dart';

import 'widgets/dashboard_card_grid.dart';
import 'widgets/dashboard_hero_header.dart';
import 'widgets/media_upload_panel.dart';
import 'widgets/metrics_panel.dart';
import 'widgets/session_manager.dart';
import 'widgets/supporting_rail.dart';

class TeacherDashboardScreen extends StatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  final _scrollController = ScrollController();
  final _mediaSectionKey = GlobalKey();
  final _metricsSectionKey = GlobalKey();
  final _sessionsSectionKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _scrollTo(GlobalKey key) async {
    final context = key.currentContext;
    if (context == null) return;
    await Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
      alignment: 0.05,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Teacher Dashboard'),
        centerTitle: false,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final showSupportingRail = constraints.maxWidth >= 1400;
          final content = _DashboardScrollView(
            controller: _scrollController,
            mediaSectionKey: _mediaSectionKey,
            metricsSectionKey: _metricsSectionKey,
            sessionsSectionKey: _sessionsSectionKey,
            onJumpToMedia: () => _scrollTo(_mediaSectionKey),
            onJumpToMetrics: () => _scrollTo(_metricsSectionKey),
            onJumpToSessions: () => _scrollTo(_sessionsSectionKey),
          );

          if (!showSupportingRail) {
            return content;
          }

          return Row(
            children: [
              Expanded(child: content),
              const SizedBox(width: 1),
              const SizedBox(width: 320, child: SupportingRail()),
            ],
          );
        },
      ),
    );
  }
}

class _DashboardScrollView extends StatelessWidget {
  const _DashboardScrollView({
    required this.controller,
    required this.mediaSectionKey,
    required this.metricsSectionKey,
    required this.sessionsSectionKey,
    required this.onJumpToMedia,
    required this.onJumpToMetrics,
    required this.onJumpToSessions,
  });

  final ScrollController controller;
  final GlobalKey mediaSectionKey;
  final GlobalKey metricsSectionKey;
  final GlobalKey sessionsSectionKey;
  final VoidCallback onJumpToMedia;
  final VoidCallback onJumpToMetrics;
  final VoidCallback onJumpToSessions;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: DashboardHeroHeader(
              onUploadTap: onJumpToMedia,
              onMetricsTap: onJumpToMetrics,
              onSessionsTap: onJumpToSessions,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          sliver: SliverToBoxAdapter(
            child: ResponsiveCardGrid(
              cards: [
                DashboardCardConfig(
                  key: mediaSectionKey,
                  icon: Icons.cloud_upload_outlined,
                  title: 'Media uploads',
                  subtitle: 'Send new lessons to Firebase and sync metadata.',
                  body: const MediaUploadPanel(),
                  height: 560,
                ),
                DashboardCardConfig(
                  key: metricsSectionKey,
                  icon: Icons.insights_outlined,
                  title: 'Engagement analytics',
                  subtitle: 'Attendance, stars, and plan performance snapshot.',
                  body: const MetricsPanel(),
                  height: 520,
                ),
                DashboardCardConfig(
                  key: sessionsSectionKey,
                  icon: Icons.calendar_today_outlined,
                  title: 'Session bookings',
                  subtitle: 'Manage physical meetups and capacity in real time.',
                  body: const SessionManager(),
                  height: 520,
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

