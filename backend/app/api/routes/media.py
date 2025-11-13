import logging

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_parent, get_db_session
from app.models import AgeBracket, MediaAsset, Parent
from app.schemas.media import (
    MediaAssetRead,
    MediaUploadSignRequest,
    MediaUploadSignResponse,
)
from app.services.cloudflare import (
    build_object_key,
    build_public_url,
    generate_presigned_upload_url,
)

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/media", tags=["media"])


@router.get("/", response_model=list[MediaAssetRead])
async def list_media_assets(
    parent: Parent = Depends(get_current_parent),
    db: AsyncSession = Depends(get_db_session),
    age_bracket: AgeBracket | None = None,
):
    query = select(MediaAsset)
    if age_bracket:
        query = query.where(MediaAsset.age_bracket == age_bracket)

    result = await db.execute(query)
    return [media for media in result.scalars().all()]


@router.post("/uploads/sign", response_model=MediaUploadSignResponse)
async def sign_media_upload(
    payload: MediaUploadSignRequest,
    parent: Parent = Depends(get_current_parent),
):
    try:
        object_key = build_object_key(
            payload.filename,
            prefix=payload.prefix or "lessons/uploads",
            teacher_id=parent.id,
        )
        upload_url = generate_presigned_upload_url(
            key=object_key,
            content_type=payload.content_type,
        )
    except Exception as exc:  # noqa: BLE001
        logger.exception("Failed to generate upload URL for %s", payload.filename)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Could not prepare Cloudflare upload",
        ) from exc

    return MediaUploadSignResponse(
        upload_url=upload_url,
        object_key=object_key,
        public_url=build_public_url(object_key),
    )
