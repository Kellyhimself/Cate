from datetime import datetime, timedelta

from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db_session
from app.models.child import Child
from app.models.feedback import LessonFeedback
from app.models.media import MediaAsset
from app.models.payment import Payment, PaymentStatus
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus
from app.schemas.dashboard import (
    DashboardMetrics,
    LessonFeedbackHighlight,
    LessonFeedbackSummary,
    MonthlyEarning,
    PaymentSummary,
    PlanBreakdown,
)

router = APIRouter(prefix="/dashboard", tags=["dashboard"])


@router.get("/metrics", response_model=DashboardMetrics)
async def get_dashboard_metrics(
    db: AsyncSession = Depends(get_db_session),
) -> DashboardMetrics:
    now = datetime.utcnow()
    start_of_month = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
    seven_days_ago = now - timedelta(days=7)

    # Total earnings
    total_earnings_result = await db.execute(
        select(func.coalesce(func.sum(Payment.amount_kes), 0)).where(
            Payment.status == PaymentStatus.SUCCESS
        )
    )
    total_earnings = float(total_earnings_result.scalar() or 0.0)

    earnings_this_month_result = await db.execute(
        select(func.coalesce(func.sum(Payment.amount_kes), 0)).where(
            Payment.status == PaymentStatus.SUCCESS,
            Payment.created_at >= start_of_month,
        )
    )
    earnings_this_month = float(earnings_this_month_result.scalar() or 0.0)

    # Active learners: distinct children with active subscriptions tied to successful payments
    active_learners_result = await db.execute(
        select(func.count(func.distinct(Subscription.child_id))).join(
            Payment, Payment.subscription_id == Subscription.id
        ).where(
            Payment.status == PaymentStatus.SUCCESS,
            Subscription.child_id.isnot(None),
        )
    )
    active_learners = int(active_learners_result.scalar() or 0)

    total_children_result = await db.execute(select(func.count(Child.id)))
    total_children = int(total_children_result.scalar() or 0)

    # New signups last 7 days
    new_signups_result = await db.execute(
        select(func.count(Subscription.id)).where(
            Subscription.created_at >= seven_days_ago
        )
    )
    new_signups = int(new_signups_result.scalar() or 0)

    # Pending payments
    pending_payments_result = await db.execute(
        select(func.count(Payment.id)).where(
            Payment.status.in_([PaymentStatus.INITIATED, PaymentStatus.PENDING])
        )
    )
    pending_payments = int(pending_payments_result.scalar() or 0)

    # Monthly earnings for the last 6 months
    month_series = (
        select(
            func.date_trunc("month", Payment.created_at).label("month"),
            func.coalesce(func.sum(Payment.amount_kes), 0).label("total"),
        )
        .where(Payment.status == PaymentStatus.SUCCESS)
        .group_by(func.date_trunc("month", Payment.created_at))
        .order_by(func.date_trunc("month", Payment.created_at).desc())
        .limit(6)
    )
    monthly_results = await db.execute(month_series)
    monthly_earnings = [
        MonthlyEarning(
            month=month.strftime("%Y-%m"),
            total=float(total or 0.0),
        )
        for month, total in monthly_results.fetchall()
        if month is not None
    ]
    monthly_earnings.reverse()

    # Plan breakdown
    plan_results = await db.execute(
        select(
            Subscription.plan,
            func.count(func.distinct(Subscription.child_id)),
            func.coalesce(func.sum(Payment.amount_kes), 0),
        )
        .join(Payment, Payment.subscription_id == Subscription.id)
        .where(Payment.status == PaymentStatus.SUCCESS)
        .group_by(Subscription.plan)
    )
    plan_breakdown = [
        PlanBreakdown(
            plan=plan,
            learner_count=int(learner_count or 0),
            total_earnings=float(total or 0.0),
        )
        for plan, learner_count, total in plan_results.fetchall()
    ]

    # Recent payments
    recent_payments_query = (
        select(
            Payment.id,
            Payment.amount_kes,
            Payment.status,
            Payment.created_at,
            Subscription.plan,
        )
        .join(Subscription, Subscription.id == Payment.subscription_id)
        .order_by(Payment.created_at.desc())
        .limit(10)
    )
    recent_payment_rows = await db.execute(recent_payments_query)
    recent_payments = [
        PaymentSummary(
            id=payment_id,
            amount_kes=float(amount or 0.0),
            status=status,
            created_at=created_at,
            plan=plan,
        )
        for payment_id, amount, status, created_at, plan in recent_payment_rows.fetchall()
    ]

    feedback_stats_result = await db.execute(
        select(
            func.coalesce(func.avg(LessonFeedback.rating), 0),
            func.count(LessonFeedback.id),
        )
    )
    avg_rating_value, total_feedback_value = feedback_stats_result.one()
    average_rating = float(avg_rating_value or 0.0)
    total_feedback = int(total_feedback_value or 0)

    top_lessons_query = (
        select(
            LessonFeedback.media_asset_id,
            MediaAsset.title,
            func.avg(LessonFeedback.rating),
            func.count(LessonFeedback.id),
        )
        .join(MediaAsset, MediaAsset.id == LessonFeedback.media_asset_id)
        .group_by(LessonFeedback.media_asset_id, MediaAsset.title)
        .order_by(
            func.avg(LessonFeedback.rating).desc(),
            func.count(LessonFeedback.id).desc(),
        )
        .limit(5)
    )
    top_lessons_rows = await db.execute(top_lessons_query)
    top_lessons = [
        LessonFeedbackHighlight(
            media_asset_id=media_id,
            title=title,
            average_rating=float(avg or 0.0),
            feedback_count=int(count or 0),
        )
        for media_id, title, avg, count in top_lessons_rows.fetchall()
    ]

    feedback_summary = LessonFeedbackSummary(
        average_rating=round(average_rating, 2),
        total_feedback=total_feedback,
        top_lessons=top_lessons,
    )

    attendance_rate = 0.0
    if total_children > 0:
        attendance_rate = min(
            100.0, round((active_learners / total_children) * 100, 2)
        )

    return DashboardMetrics(
        active_learners=active_learners,
        total_children=total_children,
        new_signups_last_7_days=new_signups,
        attendance_rate=attendance_rate,
        total_earnings=total_earnings,
        earnings_this_month=earnings_this_month,
        pending_payments=pending_payments,
        monthly_earnings=monthly_earnings,
        recent_payments=recent_payments,
        plan_breakdown=plan_breakdown,
        feedback_summary=feedback_summary,
    )

