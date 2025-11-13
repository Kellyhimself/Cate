from datetime import datetime
from decimal import Decimal
from typing import List, Optional

from pydantic import BaseModel, Field

from app.models.payment import PaymentStatus
from app.models.subscription import SubscriptionPlan


class MonthlyEarning(BaseModel):
    month: str = Field(..., description="Month label in YYYY-MM format")
    total: float = Field(..., description="Total earnings for the month in KES")


class PaymentSummary(BaseModel):
    id: int
    amount_kes: float
    status: PaymentStatus
    created_at: datetime
    plan: Optional[SubscriptionPlan] = None


class PlanBreakdown(BaseModel):
    plan: SubscriptionPlan
    learner_count: int
    total_earnings: float


class LessonFeedbackHighlight(BaseModel):
    media_asset_id: int
    title: str
    average_rating: float
    feedback_count: int


class LessonFeedbackSummary(BaseModel):
    average_rating: float
    total_feedback: int
    top_lessons: List[LessonFeedbackHighlight]


class DashboardMetrics(BaseModel):
    active_learners: int
    total_children: int
    new_signups_last_7_days: int
    attendance_rate: float
    total_earnings: float
    earnings_this_month: float
    pending_payments: int
    monthly_earnings: List[MonthlyEarning]
    recent_payments: List[PaymentSummary]
    plan_breakdown: List[PlanBreakdown]
    feedback_summary: LessonFeedbackSummary

    @staticmethod
    def _to_float(value: Decimal | float | None) -> float:
        if value is None:
            return 0.0
        if isinstance(value, Decimal):
            return float(value)
        return float(value)

