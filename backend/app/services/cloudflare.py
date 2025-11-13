import logging
from functools import lru_cache
from typing import Optional

import boto3
from botocore.client import Config

from app.core.config import get_settings

logger = logging.getLogger(__name__)


@lru_cache()
def _get_boto_session() -> boto3.session.Session:
    return boto3.session.Session()


@lru_cache()
def _get_r2_client():
    settings = get_settings()
    session = _get_boto_session()
    return session.client(
        "s3",
        endpoint_url=settings.cloudflare_r2_endpoint,
        aws_access_key_id=settings.cloudflare_r2_access_key_id,
        aws_secret_access_key=settings.cloudflare_r2_secret_access_key,
        region_name="auto",
        config=Config(signature_version="s3v4"),
    )


def build_object_key(filename: str, *, prefix: str = "lessons/uploads", teacher_id: Optional[int] = None) -> str:
    safe_name = filename.replace("/", "_").replace("\\", "_")
    segments = [prefix.strip("/")]
    if teacher_id is not None:
        segments.append(f"teacher-{teacher_id}")
    segments.append(safe_name)
    key = "/".join(filter(None, segments))
    logger.debug("Constructed R2 object key: %s", key)
    return key


def generate_presigned_upload_url(
    *,
    key: str,
    content_type: str,
    expires_in: int = 900,
) -> str:
    settings = get_settings()
    client = _get_r2_client()
    logger.debug(
        "Generating presigned PUT URL for bucket=%s key=%s content_type=%s",
        settings.cloudflare_r2_bucket,
        key,
        content_type,
    )
    return client.generate_presigned_url(
        "put_object",
        Params={
            "Bucket": settings.cloudflare_r2_bucket,
            "Key": key,
            "ContentType": content_type,
        },
        ExpiresIn=expires_in,
    )


def build_public_url(key: str) -> str:
    settings = get_settings()
    base = settings.cloudflare_public_base_url.rstrip("/")
    return f"{base}/{key.lstrip('/')}"
