from functools import lru_cache
from typing import Optional

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_env: str = Field("development", alias="APP_ENV")
    app_name: str = Field("Tr Cate ECD Academy API", alias="APP_NAME")
    app_secret_key: str = Field(..., alias="APP_SECRET_KEY")

    database_url: str = Field(..., alias="DATABASE_URL")

    firebase_project_id: str = Field(..., alias="FIREBASE_PROJECT_ID")
    firebase_client_email: str = Field(..., alias="FIREBASE_CLIENT_EMAIL")
    firebase_private_key_id: str = Field(..., alias="FIREBASE_PRIVATE_KEY_ID")
    firebase_private_key: str = Field(..., alias="FIREBASE_PRIVATE_KEY")
    firebase_storage_bucket: str = Field(..., alias="FIREBASE_STORAGE_BUCKET")

    cloudflare_account_id: str = Field(..., alias="CLOUDFLARE_ACCOUNT_ID")
    cloudflare_r2_bucket: str = Field(..., alias="CLOUDFLARE_R2_BUCKET")
    cloudflare_r2_access_key_id: str = Field(..., alias="CLOUDFLARE_R2_ACCESS_KEY_ID")
    cloudflare_r2_secret_access_key: str = Field(..., alias="CLOUDFLARE_R2_SECRET_ACCESS_KEY")
    cloudflare_r2_endpoint: str = Field(..., alias="CLOUDFLARE_R2_ENDPOINT")
    cloudflare_public_base_url: str = Field(..., alias="CLOUDFLARE_PUBLIC_BASE_URL")

    mpesa_env: str = Field("sandbox", alias="MPESA_ENV")
    mpesa_consumer_key: str = Field(..., alias="MPESA_CONSUMER_KEY")
    mpesa_consumer_secret: str = Field(..., alias="MPESA_CONSUMER_SECRET")
    mpesa_short_code: str = Field(..., alias="MPESA_SHORT_CODE")
    mpesa_passkey: str = Field(..., alias="MPESA_PASSKEY")
    mpesa_callback_url: str = Field(..., alias="MPESA_CALLBACK_URL")

    mail_server: str = Field(..., alias="MAIL_SERVER")
    mail_port: int = Field(587, alias="MAIL_PORT")
    mail_username: str = Field(..., alias="MAIL_USERNAME")
    mail_password: str = Field(..., alias="MAIL_PASSWORD")
    mail_from: str = Field(..., alias="MAIL_FROM")
    mail_from_name: str = Field("Cate ECD Academy", alias="MAIL_FROM_NAME")
    mail_use_tls: bool = Field(True, alias="MAIL_USE_TLS")
    mail_use_ssl: bool = Field(False, alias="MAIL_USE_SSL")

    cors_origins: list[str] = Field(default_factory=list, alias="CORS_ORIGINS")
    render_port: Optional[int] = Field(8880, alias="PORT")

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=True,
        extra="ignore",
    )


@lru_cache()
def get_settings() -> Settings:
    return Settings()
