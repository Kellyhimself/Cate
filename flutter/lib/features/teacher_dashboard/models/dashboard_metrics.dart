class TeacherDashboardMetrics {
  const TeacherDashboardMetrics({
    required this.activeLearners,
    required this.totalChildren,
    required this.newSignupsLast7Days,
    required this.attendanceRate,
    required this.totalEarnings,
    required this.earningsThisMonth,
    required this.pendingPayments,
    required this.monthlyEarnings,
    required this.recentPayments,
    required this.planBreakdown,
    required this.feedbackSummary,
  });

  factory TeacherDashboardMetrics.fromJson(Map<String, dynamic> json) {
    return TeacherDashboardMetrics(
      activeLearners: json['active_learners'] as int? ?? 0,
      totalChildren: json['total_children'] as int? ?? 0,
      newSignupsLast7Days: json['new_signups_last_7_days'] as int? ?? 0,
      attendanceRate: (json['attendance_rate'] as num?)?.toDouble() ?? 0.0,
      totalEarnings: (json['total_earnings'] as num?)?.toDouble() ?? 0.0,
      earningsThisMonth:
          (json['earnings_this_month'] as num?)?.toDouble() ?? 0.0,
      pendingPayments: json['pending_payments'] as int? ?? 0,
      monthlyEarnings: (json['monthly_earnings'] as List<dynamic>? ?? [])
          .map(
            (item) => MonthlyEarning.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
      recentPayments: (json['recent_payments'] as List<dynamic>? ?? [])
          .map(
            (item) => PaymentSummary.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
      planBreakdown: (json['plan_breakdown'] as List<dynamic>? ?? [])
          .map(
            (item) => PlanBreakdown.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
      feedbackSummary: LessonFeedbackSummary.fromJson(
        json['feedback_summary'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }

  final int activeLearners;
  final int totalChildren;
  final int newSignupsLast7Days;
  final double attendanceRate;
  final double totalEarnings;
  final double earningsThisMonth;
  final int pendingPayments;
  final List<MonthlyEarning> monthlyEarnings;
  final List<PaymentSummary> recentPayments;
  final List<PlanBreakdown> planBreakdown;
  final LessonFeedbackSummary feedbackSummary;
}

class MonthlyEarning {
  const MonthlyEarning({
    required this.month,
    required this.total,
  });

  factory MonthlyEarning.fromJson(Map<String, dynamic> json) {
    return MonthlyEarning(
      month: json['month'] as String? ?? '',
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
    );
  }

  final String month;
  final double total;
}

class PaymentSummary {
  const PaymentSummary({
    required this.id,
    required this.amountKes,
    required this.status,
    required this.createdAt,
    required this.plan,
  });

  factory PaymentSummary.fromJson(Map<String, dynamic> json) {
    return PaymentSummary(
      id: json['id'] as int? ?? 0,
      amountKes: (json['amount_kes'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? '',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      plan: json['plan'] as String?,
    );
  }

  final int id;
  final double amountKes;
  final String status;
  final DateTime createdAt;
  final String? plan;
}

class PlanBreakdown {
  const PlanBreakdown({
    required this.plan,
    required this.learnerCount,
    required this.totalEarnings,
  });

  factory PlanBreakdown.fromJson(Map<String, dynamic> json) {
    return PlanBreakdown(
      plan: json['plan'] as String? ?? '',
      learnerCount: json['learner_count'] as int? ?? 0,
      totalEarnings: (json['total_earnings'] as num?)?.toDouble() ?? 0.0,
    );
  }

  final String plan;
  final int learnerCount;
  final double totalEarnings;
}

class LessonFeedbackSummary {
  const LessonFeedbackSummary({
    required this.averageRating,
    required this.totalFeedback,
    required this.topLessons,
  });

  factory LessonFeedbackSummary.fromJson(Map<String, dynamic> json) {
    return LessonFeedbackSummary(
      averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0.0,
      totalFeedback: json['total_feedback'] as int? ?? 0,
      topLessons: (json['top_lessons'] as List<dynamic>? ?? [])
          .map(
            (item) => LessonFeedbackHighlight.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }

  final double averageRating;
  final int totalFeedback;
  final List<LessonFeedbackHighlight> topLessons;
}

class LessonFeedbackHighlight {
  const LessonFeedbackHighlight({
    required this.mediaAssetId,
    required this.title,
    required this.averageRating,
    required this.feedbackCount,
  });

  factory LessonFeedbackHighlight.fromJson(Map<String, dynamic> json) {
    return LessonFeedbackHighlight(
      mediaAssetId: json['media_asset_id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0.0,
      feedbackCount: json['feedback_count'] as int? ?? 0,
    );
  }

  final int mediaAssetId;
  final String title;
  final double averageRating;
  final int feedbackCount;
}

