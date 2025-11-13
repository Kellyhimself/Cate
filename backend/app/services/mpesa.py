import logging
from base64 import b64encode
from datetime import datetime
from typing import Any

import httpx
from fastapi import HTTPException, status

from app.core.config import get_settings

settings = get_settings()
logger = logging.getLogger(__name__)


class MpesaClient:
    def __init__(self) -> None:
        self.base_url = (
            "https://sandbox.safaricom.co.ke"
            if settings.mpesa_env == "sandbox"
            else "https://api.safaricom.co.ke"
        )

    async def _get_access_token(self) -> str:
        async with httpx.AsyncClient() as client:
            response = await client.get(
                f"{self.base_url}/oauth/v1/generate",
                params={"grant_type": "client_credentials"},
                auth=(settings.mpesa_consumer_key, settings.mpesa_consumer_secret),
                timeout=30,
            )
        response.raise_for_status()
        return response.json().get("access_token")

    async def stk_push(self, phone_number: str, amount: float, account_reference: str) -> dict[str, Any]:
        timestamp = datetime.utcnow().strftime("%Y%m%d%H%M%S")
        password_raw = f"{settings.mpesa_short_code}{settings.mpesa_passkey}{timestamp}"
        password = b64encode(password_raw.encode()).decode()

        token = await self._get_access_token()
        payload = {
            "BusinessShortCode": settings.mpesa_short_code,
            "Password": password,
            "Timestamp": timestamp,
            "TransactionType": "CustomerPayBillOnline",
            "Amount": int(amount),
            "PartyA": phone_number,
            "PartyB": settings.mpesa_short_code,
            "PhoneNumber": phone_number,
            "CallBackURL": settings.mpesa_callback_url,
            "AccountReference": account_reference,
            "TransactionDesc": "Tr Cate ECD Subscription",
        }
        logger.info(
            "Submitting STK push: parent=%s amount=%s phone=%s callback=%s",
            account_reference,
            amount,
            phone_number,
            settings.mpesa_callback_url,
        )

        headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}

        async with httpx.AsyncClient() as client:
            response = await client.post(
                f"{self.base_url}/mpesa/stkpush/v1/processrequest",
                json=payload,
                headers=headers,
                timeout=30,
            )
        logger.info(
            "STK push response status=%s body=%s",
            response.status_code,
            response.text,
            )

        if response.status_code >= 400:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=response.json())

        return response.json()


mpesa_client = MpesaClient()
