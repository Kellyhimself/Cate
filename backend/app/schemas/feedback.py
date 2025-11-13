from datetime import datetime
from typing import Optional

from pydantic import BaseModel, Field


class LessonFeedbackBase(BaseModel):
    media_asset_id: int = Field(..., description="ID of the media asset being rated")
    rating: int = Field(..., ge=1, le=3, description="Stars earned (1-3)")
    child_id: Optional[int] = Field(
        None, description="Optional child identifier to tie feedback to a learner"
    )
    notes: Optional[str] = Field(
        None,
        max_length=500,
        description="Optional comment from the parent after the class",
    )


class LessonFeedbackCreate(LessonFeedbackBase):
    pass


class LessonFeedbackRead(LessonFeedbackBase):
    id: int
    parent_id: int
    created_at: datetime

    class Config:
        from_attributes = True

