import logging

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_parent, get_db_session
from app.models import PLAN_PRICING_KES, Payment, PaymentStatus, Parent, Subscription, SubscriptionPlan
from app.schemas.subscription import (
    SubscriptionCreate,
    SubscriptionRead,
    SubscriptionWithPayment,
)
from app.services.mpesa import mpesa_client

router = APIRouter(prefix="/subscriptions", tags=["subscriptions"])
logger = logging.getLogger(__name__)


@router.post(
    "/",
    response_model=SubscriptionWithPayment,
    status_code=status.HTTP_201_CREATED,
)
async def create_subscription(
    payload: SubscriptionCreate,
    parent: Parent = Depends(get_current_parent),
    db: AsyncSession = Depends(get_db_session),
):
    if payload.plan not in PLAN_PRICING_KES:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Unsupported plan")

    subscription = Subscription(
        parent_id=parent.id,
        child_id=payload.child_id,
        plan=payload.plan,
        price_kes=PLAN_PRICING_KES[payload.plan],
    )

    db.add(subscription)
    await db.flush()

    mpesa_response = await mpesa_client.stk_push(
        phone_number=payload.phone_number,
        amount=subscription.price_kes,
        account_reference=str(subscription.id),
    )
    logger.info(
        "STK push request accepted: subscription=%s response=%s",
        subscription.id,
        mpesa_response,
    )

    payment = Payment(
        parent_id=parent.id,
        subscription_id=subscription.id,
        phone_number=payload.phone_number,
        amount_kes=subscription.price_kes,
        provider_reference=mpesa_response.get("CheckoutRequestID"),
        status=PaymentStatus.PENDING,
    )
    db.add(payment)

    await db.commit()
    await db.refresh(subscription)
    await db.refresh(payment)
    logger.info(
        "Persisted payment id=%s for subscription=%s checkout_id=%s status=%s",
        payment.id,
        subscription.id,
        payment.provider_reference,
        payment.status,
    )

    return {"subscription": subscription, "payment": payment}


@router.get("/", response_model=list[SubscriptionRead])
async def list_subscriptions(
    parent: Parent = Depends(get_current_parent),
    db: AsyncSession = Depends(get_db_session),
):
    result = await db.execute(select(Subscription).where(Subscription.parent_id == parent.id))
    return [subscription for subscription in result.scalars().all()]
