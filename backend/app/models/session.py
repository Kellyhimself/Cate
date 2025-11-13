from datetime import datetime, time
from enum import Enum
from typing import Optional

from sqlalchemy import Date, Enum as SqlEnum, ForeignKey, String, Time
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .base import Base
from .child import AgeBracket


class SessionStatus(str, Enum):
    DRAFT = "draft"
    PUBLISHED = "published"
    COMPLETED = "completed"
    CANCELLED = "cancelled"


class SessionBooking(Base):
    id: Mapped[int] = mapped_column(primary_key=True)
    title: Mapped[str] = mapped_column(String(200))
    description: Mapped[Optional[str]] = mapped_column(String(512))
    date: Mapped[datetime.date] = mapped_column(Date, nullable=False)
    start_time: Mapped[time] = mapped_column(Time, nullable=False)
    end_time: Mapped[time] = mapped_column(Time, nullable=False)
    age_bracket: Mapped[AgeBracket] = mapped_column(SqlEnum(AgeBracket), nullable=False)
    capacity: Mapped[int] = mapped_column(default=20)
    available_slots: Mapped[int] = mapped_column(default=20)
    location: Mapped[Optional[str]] = mapped_column(String(256))
    status: Mapped[SessionStatus] = mapped_column(
        SqlEnum(SessionStatus), default=SessionStatus.DRAFT
    )
    created_at: Mapped[datetime] = mapped_column(default=datetime.utcnow)
    updated_at: Mapped[datetime] = mapped_column(
        default=datetime.utcnow, onupdate=datetime.utcnow
    )

    # Optional link to teacher/creator if needed later
    created_by_id: Mapped[Optional[int]] = mapped_column(
        ForeignKey("parent.id", ondelete="SET NULL"), nullable=True
    )
    created_by: Mapped["Parent"] = relationship(back_populates="session_bookings", lazy="joined")

