from datetime import datetime
from typing import Optional

from sqlalchemy import ForeignKey, Integer, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .base import Base


class LessonFeedback(Base):
    id: Mapped[int] = mapped_column(primary_key=True)
    parent_id: Mapped[int] = mapped_column(
        ForeignKey("parent.id", ondelete="CASCADE"), nullable=False
    )
    child_id: Mapped[Optional[int]] = mapped_column(
        ForeignKey("child.id", ondelete="SET NULL"), nullable=True
    )
    media_asset_id: Mapped[int] = mapped_column(
        ForeignKey("mediaasset.id", ondelete="CASCADE"), nullable=False
    )
    rating: Mapped[int] = mapped_column(Integer, nullable=False)
    notes: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(default=datetime.utcnow)

    parent: Mapped["Parent"] = relationship(back_populates="feedback_entries")
    child: Mapped[Optional["Child"]] = relationship()
    media_asset: Mapped["MediaAsset"] = relationship(
        back_populates="feedback_entries"
    )

