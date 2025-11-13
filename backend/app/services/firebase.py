import logging
import re
import time
from functools import lru_cache

from fastapi import HTTPException, status
from firebase_admin import auth, credentials, initialize_app

from app.core.config import get_settings

logger = logging.getLogger(__name__)


@lru_cache()
def _init_firebase_app():
    settings = get_settings()
    cred = credentials.Certificate(
        {
            "type": "service_account",
            "project_id": settings.firebase_project_id,
            "private_key_id": settings.firebase_private_key_id,
            "private_key": settings.firebase_private_key.replace("\\n", "\n"),
            "client_email": settings.firebase_client_email,
            "client_id": "dummy",
            "auth_uri": "https://accounts.google.com/o/oauth2/auth",
            "token_uri": "https://oauth2.googleapis.com/token",
            "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
            "client_x509_cert_url": "https://www.googleapis.com/robot/v1/metadata/x509/%s" % settings.firebase_client_email,
        }
    )
    return initialize_app(cred)


def ensure_firebase_app():
    return _init_firebase_app()


def verify_firebase_token(id_token: str) -> auth.UserRecord:
    _init_firebase_app()
    token_preview = f"{id_token[:20]}..." if len(id_token) > 20 else id_token
    logger.debug(
        "Attempting to verify Firebase token (length=%s, preview=%s)",
        len(id_token),
        token_preview,
    )

    retries = 3
    for attempt in range(1, retries + 1):
        try:
            decoded_token = auth.verify_id_token(id_token)
            user = auth.get_user(decoded_token["uid"])
            logger.debug("Firebase token verified for uid=%s", user.uid)
            return user
        except Exception as exc:  # noqa: BLE001
                message = str(exc)
                if "Token used too early" in message and attempt < retries:
                    wait_seconds = 1
                    match = re.search(r"Token used too early,\s*(\d+)\s*<\s*(\d+)", message)
                    if match:
                        current_ts, required_ts = match.groups()
                        try:
                            wait_seconds = max(1, min(5, int(required_ts) - int(current_ts) + 1))
                        except ValueError:
                            wait_seconds = 1
                    logger.warning(
                        "Firebase token used too early (attempt %s/%s); retrying after %s second(s)",
                        attempt,
                        retries,
                        wait_seconds,
                    )
                    time.sleep(wait_seconds)
                    continue
                logger.warning("Failed to verify Firebase token: %s", exc)
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid Firebase token",
                ) from exc
