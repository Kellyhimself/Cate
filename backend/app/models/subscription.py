from datetime import datetime, timedelta
from enum import Enum
from typing import Optional

from sqlalchemy import Enum as SqlEnum, ForeignKey, Numeric, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .base import Base


class SubscriptionPlan(str, Enum):
    PP1_DIGITAL = "pp1_digital"
    PP2_DIGITAL = "pp2_digital"
    PLAYGROUP_PHYSICAL = "playgroup_physical"
    BUNDLE = "bundle"


PLAN_PRICING_KES = {
    SubscriptionPlan.PP1_DIGITAL: 1,
    SubscriptionPlan.PP2_DIGITAL: 600,
    SubscriptionPlan.PLAYGROUP_PHYSICAL: 2500,
    SubscriptionPlan.BUNDLE: 3000,
}


class SubscriptionStatus(str, Enum):
    ACTIVE = "active"
    INACTIVE = "inactive"
    PENDING = "pending"
    CANCELLED = "cancelled"
    EXPIRED = "expired"


class Subscription(Base):
    id: Mapped[int] = mapped_column(primary_key=True)
    parent_id: Mapped[int] = mapped_column(ForeignKey("parent.id", ondelete="CASCADE"))
    child_id: Mapped[Optional[int]] = mapped_column(ForeignKey("child.id", ondelete="SET NULL"))
    plan: Mapped[SubscriptionPlan] = mapped_column(SqlEnum(SubscriptionPlan), nullable=False)
    price_kes: Mapped[float] = mapped_column(Numeric(10, 2), nullable=False)
    status: Mapped[SubscriptionStatus] = mapped_column(SqlEnum(SubscriptionStatus), default=SubscriptionStatus.PENDING)
    start_date: Mapped[Optional[datetime]]
    end_date: Mapped[Optional[datetime]]
    created_at: Mapped[datetime] = mapped_column(default=datetime.utcnow)

    parent: Mapped["Parent"] = relationship(back_populates="subscriptions")
    child: Mapped[Optional["Child"]] = relationship()

    def activate(self, duration_days: int = 30) -> None:
        now = datetime.utcnow()
        self.status = SubscriptionStatus.ACTIVE
        self.start_date = now
        self.end_date = now + timedelta(days=duration_days)

