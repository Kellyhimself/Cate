from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_parent, get_db_session
from app.models import LessonFeedback, MediaAsset, Parent
from app.schemas.feedback import LessonFeedbackCreate, LessonFeedbackRead

router = APIRouter(prefix="/feedback", tags=["feedback"])


@router.post(
    "/",
    response_model=LessonFeedbackRead,
    status_code=status.HTTP_201_CREATED,
)
async def create_feedback(
    payload: LessonFeedbackCreate,
    parent: Parent = Depends(get_current_parent),
    db: AsyncSession = Depends(get_db_session),
) -> LessonFeedback:
    media_exists = await db.get(MediaAsset, payload.media_asset_id)
    if media_exists is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Lesson not found.",
        )

    feedback = LessonFeedback(
        parent_id=parent.id,
        child_id=payload.child_id,
        media_asset_id=payload.media_asset_id,
        rating=payload.rating,
        notes=payload.notes,
    )
    db.add(feedback)
    await db.commit()
    await db.refresh(feedback)
    return feedback


@router.get("/", response_model=list[LessonFeedbackRead])
async def list_my_feedback(
    parent: Parent = Depends(get_current_parent),
    db: AsyncSession = Depends(get_db_session),
) -> list[LessonFeedback]:
    query = (
        select(LessonFeedback)
        .where(LessonFeedback.parent_id == parent.id)
        .order_by(LessonFeedback.created_at.desc())
    )
    result = await db.execute(query)
    return list(result.scalars().all())

