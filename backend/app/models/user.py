from datetime import datetime
from typing import List, Optional

from sqlalchemy import String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .base import Base


class Parent(Base):
    id: Mapped[int] = mapped_column(primary_key=True, index=True)
    firebase_uid: Mapped[str] = mapped_column(String(128), unique=True, nullable=False, index=True)
    email: Mapped[Optional[str]] = mapped_column(String(255), unique=True, nullable=True, index=True)
    phone_number: Mapped[Optional[str]] = mapped_column(String(20), unique=True, nullable=True)
    full_name: Mapped[Optional[str]] = mapped_column(String(255))
    created_at: Mapped[datetime] = mapped_column(default=datetime.utcnow)

    children: Mapped[List["Child"]] = relationship(back_populates="parent", cascade="all, delete-orphan")
    subscriptions: Mapped[List["Subscription"]] = relationship(back_populates="parent")
    payments: Mapped[List["Payment"]] = relationship(back_populates="parent")
    session_bookings: Mapped[List["SessionBooking"]] = relationship(back_populates="created_by")
    feedback_entries: Mapped[List["LessonFeedback"]] = relationship(
        back_populates="parent", cascade="all, delete-orphan"
    )

