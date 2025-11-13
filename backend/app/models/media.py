from datetime import datetime
from enum import Enum
from typing import List

from sqlalchemy import Enum as SqlEnum, ForeignKey, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .base import Base
from .child import AgeBracket


class MediaType(str, Enum):
    RECORDED = "recorded"
    LIVE = "live"


class MediaAsset(Base):
    id: Mapped[int] = mapped_column(primary_key=True)
    title: Mapped[str] = mapped_column(String(255), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=True)
    media_type: Mapped[MediaType] = mapped_column(SqlEnum(MediaType), nullable=False)
    age_bracket: Mapped[AgeBracket] = mapped_column(SqlEnum(AgeBracket), nullable=False)
    video_url: Mapped[str] = mapped_column(Text, nullable=False)
    thumbnail_url: Mapped[str] = mapped_column(Text, nullable=True)
    uploaded_by_id: Mapped[int] = mapped_column(ForeignKey("parent.id", ondelete="SET NULL"), nullable=True)
    created_at: Mapped[datetime] = mapped_column(default=datetime.utcnow)

    feedback_entries: Mapped[List["LessonFeedback"]] = relationship(
        back_populates="media_asset",
        cascade="all, delete-orphan",
    )
