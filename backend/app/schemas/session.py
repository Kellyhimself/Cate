from datetime import date, time, datetime
from typing import Optional

from pydantic import BaseModel, Field

from app.models.child import AgeBracket
from app.models.session import SessionStatus


class SessionBookingBase(BaseModel):
    title: str = Field(..., max_length=200)
    description: Optional[str] = Field(None, max_length=512)
    date: date
    start_time: time
    end_time: time
    age_bracket: AgeBracket
    capacity: int = Field(..., ge=1, le=200)
    location: Optional[str] = Field(None, max_length=256)


class SessionBookingCreate(SessionBookingBase):
    copy_last_template: bool = Field(False, description="Use previous session as template")


class SessionBookingUpdate(BaseModel):
    title: Optional[str] = Field(None, max_length=200)
    description: Optional[str] = Field(None, max_length=512)
    date: Optional[date]
    start_time: Optional[time]
    end_time: Optional[time]
    age_bracket: Optional[AgeBracket]
    capacity: Optional[int] = Field(None, ge=1, le=200)
    location: Optional[str] = Field(None, max_length=256)
    status: Optional[SessionStatus]


class SessionBookingRead(SessionBookingBase):
    id: int
    available_slots: int
    status: SessionStatus
    created_at: datetime
    updated_at: datetime

    class Config:
        orm_mode = True

