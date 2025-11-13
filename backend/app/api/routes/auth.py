from fastapi import APIRouter, BackgroundTasks, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db_session
from app.schemas.auth import EmailOtpRequest, EmailOtpVerify, EmailOtpVerifyResponse
from app.services.email_otp import request_email_otp, verify_email_otp

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post(
    "/email/request-otp",
    status_code=status.HTTP_202_ACCEPTED,
    summary="Request an email OTP",
)
async def request_email_otp_endpoint(
    payload: EmailOtpRequest,
    background_tasks: BackgroundTasks,
    db: AsyncSession = Depends(get_db_session),
) -> dict[str, str]:
    await request_email_otp(
        db=db,
        email=payload.email,
        full_name=payload.full_name,
        background_tasks=background_tasks,
    )
    return {"message": "Verification code sent"}


@router.post(
    "/email/verify-otp",
    response_model=EmailOtpVerifyResponse,
    summary="Verify an email OTP and obtain a Firebase custom token",
)
async def verify_email_otp_endpoint(
    payload: EmailOtpVerify,
    db: AsyncSession = Depends(get_db_session),
) -> EmailOtpVerifyResponse:
    custom_token, is_new_user = await verify_email_otp(
        db=db,
        email=payload.email,
        code=payload.code,
        full_name=payload.full_name,
    )
    return EmailOtpVerifyResponse(custom_token=custom_token, is_new_user=is_new_user)

