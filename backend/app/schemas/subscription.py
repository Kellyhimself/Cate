from datetime import datetime

from pydantic import BaseModel

from app.models.subscription import SubscriptionPlan, SubscriptionStatus
from app.schemas.payment import PaymentRead


class SubscriptionCreate(BaseModel):
    plan: SubscriptionPlan
    child_id: int | None = None
    phone_number: str


class SubscriptionRead(BaseModel):
    id: int
    plan: SubscriptionPlan
    status: SubscriptionStatus
    price_kes: float
    start_date: datetime | None
    end_date: datetime | None

    class Config:
        from_attributes = True


class SubscriptionWithPayment(BaseModel):
    subscription: SubscriptionRead
    payment: PaymentRead
