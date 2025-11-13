from datetime import datetime
from enum import Enum
from typing import Optional

from sqlalchemy import Enum as SqlEnum, ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .base import Base


class AgeBracket(str, Enum):
    PLAYGROUP = "playgroup"
    PP1 = "pp1"
    PP2 = "pp2"


class Child(Base):
    id: Mapped[int] = mapped_column(primary_key=True)
    parent_id: Mapped[int] = mapped_column(ForeignKey("parent.id", ondelete="CASCADE"))
    first_name: Mapped[str] = mapped_column(String(100))
    age_bracket: Mapped[AgeBracket] = mapped_column(SqlEnum(AgeBracket), nullable=False)
    birthdate: Mapped[Optional[datetime]]
    created_at: Mapped[datetime] = mapped_column(default=datetime.utcnow)

    parent: Mapped["Parent"] = relationship(back_populates="children")

