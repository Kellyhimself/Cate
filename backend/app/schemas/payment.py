from datetime import datetime

from pydantic import BaseModel

from app.models.payment import PaymentStatus


class PaymentInitiateResponse(BaseModel):
    checkout_request_id: str | None
    merchant_request_id: str | None
    response_code: str | None
    response_description: str | None
    customer_message: str | None


class PaymentRead(BaseModel):
    id: int
    status: PaymentStatus
    amount_kes: float
    provider_reference: str | None
    created_at: datetime

    class Config:
        from_attributes = True
