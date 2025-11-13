from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import and_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db_session
from app.models import SessionBooking, SessionStatus
from app.schemas.session import (
    SessionBookingCreate,
    SessionBookingRead,
    SessionBookingUpdate,
)

router = APIRouter(prefix="/sessions", tags=["sessions"])


@router.get("/", response_model=list[SessionBookingRead])
async def list_sessions(
    db: AsyncSession = Depends(get_db_session),
    status: SessionStatus | None = None,
) -> list[SessionBooking]:
    query = select(SessionBooking)
    if status:
        query = query.where(SessionBooking.status == status)
    result = await db.execute(query.order_by(SessionBooking.date.asc(), SessionBooking.start_time.asc()))
    return result.scalars().all()


@router.post("/", response_model=SessionBookingRead, status_code=status.HTTP_201_CREATED)
async def create_session(
    payload: SessionBookingCreate,
    db: AsyncSession = Depends(get_db_session),
) -> SessionBooking:
    overlaps_query = select(SessionBooking).where(
        and_(
            SessionBooking.date == payload.date,
            SessionBooking.age_bracket == payload.age_bracket,
            SessionBooking.status != SessionStatus.CANCELLED,
            SessionBooking.start_time < payload.end_time,
            SessionBooking.end_time > payload.start_time,
        )
    )
    overlaps_result = await db.execute(overlaps_query)
    if overlaps_result.first():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="A session already exists in this timeslot for the selected age bracket.",
        )

    session = SessionBooking(
        title=payload.title,
        description=payload.description,
        date=payload.date,
        start_time=payload.start_time,
        end_time=payload.end_time,
        age_bracket=payload.age_bracket,
        capacity=payload.capacity,
        available_slots=payload.capacity,
        location=payload.location,
        status=SessionStatus.DRAFT,
    )
    db.add(session)
    await db.commit()
    await db.refresh(session)
    return session


@router.put("/{session_id}", response_model=SessionBookingRead)
async def update_session(
    session_id: int,
    payload: SessionBookingUpdate,
    db: AsyncSession = Depends(get_db_session),
) -> SessionBooking:
    session = await db.get(SessionBooking, session_id)
    if not session:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Session not found")

    for field, value in payload.dict(exclude_unset=True).items():
        setattr(session, field, value)
    session.updated_at = datetime.utcnow()

    if payload.capacity is not None:
        session.available_slots = max(0, min(session.available_slots, payload.capacity))

    await db.commit()
    await db.refresh(session)
    return session


@router.delete("/{session_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_session(
    session_id: int,
    db: AsyncSession = Depends(get_db_session),
) -> None:
    session = await db.get(SessionBooking, session_id)
    if not session:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Session not found")

    await db.delete(session)
    await db.commit()

