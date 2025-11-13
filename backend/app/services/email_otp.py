import hashlib
import secrets
from datetime import datetime, timedelta, timezone
from typing import Optional

from fastapi import BackgroundTasks, HTTPException, status
from firebase_admin import auth  # type: ignore[import]
from sqlalchemy import delete, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.models import EmailOTP, Parent
from app.services.firebase import ensure_firebase_app
from app.services.mail import build_message, get_mail_client

OTP_EXPIRY_MINUTES = 10
OTP_LENGTH = 6
MAX_ATTEMPTS = 5


def _normalized_email(email: str) -> str:
    return email.strip().lower()


def _generate_code() -> str:
    return f"{secrets.randbelow(10 ** OTP_LENGTH):0{OTP_LENGTH}d}"


def _hash_code(code: str, salt: str) -> str:
    return hashlib.sha256(f"{salt}{code}".encode("utf-8")).hexdigest()


async def _send_email(email: str, code: str, full_name: Optional[str]) -> None:
    mail_client = get_mail_client()
    recipient_name = full_name or "there"
    body = (
        f"<p>Hi {recipient_name},</p>"
        f"<p>Your verification code for Cate Academy is <strong>{code}</strong>.</p>"
        f"<p>This code will expire in {OTP_EXPIRY_MINUTES} minutes.</p>"
        "<p>If you did not request this code, please ignore this email.</p>"
        "<p>— Tr Cate Academy Team</p>"
    )
    message = build_message(
        subject="Your Cate Academy verification code",
        recipients=[email],
        body=body,
    )
    await mail_client.send_message(message)


async def request_email_otp(
    *,
    db: AsyncSession,
    email: str,
    full_name: Optional[str],
    background_tasks: Optional[BackgroundTasks] = None,
) -> None:
    normalized_email = _normalized_email(email)
    now = datetime.now(timezone.utc)

    await db.execute(
        delete(EmailOTP).where(
            EmailOTP.email == normalized_email,
            EmailOTP.consumed.is_(True),
        )
    )
    await db.execute(
        delete(EmailOTP).where(
            EmailOTP.email == normalized_email,
            EmailOTP.expires_at < now,
        )
    )

    code = _generate_code()
    salt = secrets.token_hex(16)
    code_hash = _hash_code(code, salt)

    otp = EmailOTP(
        email=normalized_email,
        code_hash=code_hash,
        salt=salt,
        expires_at=now + timedelta(minutes=OTP_EXPIRY_MINUTES),
    )
    db.add(otp)
    await db.commit()

    if background_tasks:
        background_tasks.add_task(_send_email, normalized_email, code, full_name)
    else:
        await _send_email(normalized_email, code, full_name)


async def verify_email_otp(
    *,
    db: AsyncSession,
    email: str,
    code: str,
    full_name: Optional[str],
) -> tuple[str, bool]:
    normalized_email = _normalized_email(email)
    now = datetime.now(timezone.utc)

    result = await db.execute(
        select(EmailOTP)
        .where(EmailOTP.email == normalized_email)
        .order_by(EmailOTP.created_at.desc(), EmailOTP.id.desc())
        .limit(1)
    )
    otp = result.scalar_one_or_none()
    if otp is None or otp.consumed:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="No active verification code. Please request a new one.",
        )
    if otp.expires_at < now:
        await db.execute(
            update(EmailOTP)
            .where(EmailOTP.id == otp.id)
            .values(consumed=True, consumed_at=now)
        )
        await db.commit()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="The code has expired. Please request a new one.",
        )

    attempted = otp.attempts + 1
    if attempted > MAX_ATTEMPTS:
        await db.execute(
            update(EmailOTP)
            .where(EmailOTP.id == otp.id)
            .values(consumed=True, consumed_at=now)
        )
        await db.commit()
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Too many incorrect attempts. Please request a new code.",
        )

    expected_hash = _hash_code(code, otp.salt)
    if expected_hash != otp.code_hash:
        await db.execute(
            update(EmailOTP)
            .where(EmailOTP.id == otp.id)
            .values(attempts=attempted)
        )
        await db.commit()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid verification code.",
        )

    await db.execute(
        update(EmailOTP)
        .where(EmailOTP.id == otp.id)
        .values(consumed=True, consumed_at=now)
    )
    await db.commit()

    ensure_firebase_app()
    is_new_user = False
    try:
        user_record = auth.get_user_by_email(normalized_email)
        if full_name and user_record.display_name != full_name:
            auth.update_user(user_record.uid, display_name=full_name)
    except auth.UserNotFoundError:
        user_record = auth.create_user(
            email=normalized_email,
            display_name=full_name,
            email_verified=True,
        )
        is_new_user = True

    custom_token = auth.create_custom_token(user_record.uid).decode("utf-8")

    result_parent = await db.execute(
        select(Parent).where(Parent.firebase_uid == user_record.uid)
    )
    parent = result_parent.scalar_one_or_none()
    if parent is None:
        parent = Parent(
            firebase_uid=user_record.uid,
            email=normalized_email,
            full_name=full_name or user_record.display_name,
            phone_number=getattr(user_record, "phone_number", None),
        )
        db.add(parent)
    else:
        updated = False
        if parent.email != normalized_email:
            parent.email = normalized_email
            updated = True
        if full_name and parent.full_name != full_name:
            parent.full_name = full_name
            updated = True
        if updated:
            db.add(parent)
    await db.commit()

    return custom_token, is_new_user

