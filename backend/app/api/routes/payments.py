from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_parent, get_db_session
from app.models import Payment, PaymentStatus, Parent, Subscription
from app.schemas.payment import PaymentRead

router = APIRouter(prefix="/payments", tags=["payments"])


@router.get("/{payment_id}", response_model=PaymentRead)
async def get_payment(
    payment_id: int,
    parent: Parent = Depends(get_current_parent),
    db: AsyncSession = Depends(get_db_session),
):
    result = await db.execute(
        select(Payment).where(Payment.id == payment_id, Payment.parent_id == parent.id)
    )
    payment = result.scalar_one_or_none()
    if not payment:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment not found")
    return payment


@router.post("/callback", status_code=status.HTTP_200_OK)
async def mpesa_callback(
    payload: dict,
    db: AsyncSession = Depends(get_db_session),
):
    body = payload.get("Body", {})
    stk = body.get("stkCallback", {})
    checkout_request_id = stk.get("CheckoutRequestID")
    result_code = stk.get("ResultCode")

    if not checkout_request_id:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid payload")

    result = await db.execute(select(Payment).where(Payment.provider_reference == checkout_request_id))
    payment = result.scalar_one_or_none()
    if not payment:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment not found")

    if result_code == 0:
        payment.status = PaymentStatus.SUCCESS
        subscription = await db.get(Subscription, payment.subscription_id)
        if subscription:
            subscription.activate()
    else:
        payment.status = PaymentStatus.FAILED

    await db.commit()
    return {"ResultCode": 0, "ResultDesc": "Success"}
