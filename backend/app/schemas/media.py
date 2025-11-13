from datetime import datetime

from pydantic import BaseModel

from app.models.child import AgeBracket
from app.models.media import MediaType


class MediaAssetRead(BaseModel):
    id: int
    title: str
    description: str | None
    media_type: MediaType
    age_bracket: AgeBracket
    video_url: str
    thumbnail_url: str | None
    created_at: datetime

    class Config:
        from_attributes = True


class MediaUploadSignRequest(BaseModel):
    filename: str
    content_type: str
    size_bytes: int | None = None
    prefix: str | None = None


class MediaUploadSignResponse(BaseModel):
    upload_url: str
    object_key: str
    public_url: str
    expires_in: int = 900
