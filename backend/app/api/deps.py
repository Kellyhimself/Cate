import logging

from fastapi import Depends, Header, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.models import Parent
from app.services.firebase import verify_firebase_token

logger = logging.getLogger(__name__)


async def get_db_session() -> AsyncSession:
    async for session in get_db():
        yield session


async def get_current_parent(
    authorization: str = Header(..., alias="Authorization"),
    db: AsyncSession = Depends(get_db_session),
) -> Parent:
    auth_preview = (
        f"{authorization[:40]}..." if len(authorization) > 40 else authorization
    )
    logger.debug("Received Authorization header: %s", auth_preview)
    if not authorization.startswith("Bearer "):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Missing bearer token")

    token = authorization.split(" ", 1)[1]
    user_record = verify_firebase_token(token)
    logger.debug(
        "Verified Firebase token for uid=%s email=%s phone=%s",
        user_record.uid,
        getattr(user_record, "email", None),
        getattr(user_record, "phone_number", None),
    )

    result = await db.execute(select(Parent).where(Parent.firebase_uid == user_record.uid))
    parent = result.scalar_one_or_none()
    if parent:
        logger.debug("Found existing parent id=%s for uid=%s", parent.id, user_record.uid)
        return parent

    phone_number = getattr(user_record, "phone_number", None)
    email = getattr(user_record, "email", None)
    new_parent = Parent(
        firebase_uid=user_record.uid,
        phone_number=phone_number,
        email=email,
        full_name=user_record.display_name,
    )
    db.add(new_parent)
    await db.commit()
    await db.refresh(new_parent)
    logger.debug("Created new parent id=%s for uid=%s", new_parent.id, user_record.uid)
    return new_parent
