from fastapi_mail import ConnectionConfig, FastMail, MessageSchema

from app.core.config import get_settings

_settings = get_settings()

mail_config = ConnectionConfig(
    MAIL_USERNAME=_settings.mail_username,
    MAIL_PASSWORD=_settings.mail_password,
    MAIL_FROM=_settings.mail_from,
    MAIL_PORT=_settings.mail_port,
    MAIL_SERVER=_settings.mail_server,
    MAIL_FROM_NAME=_settings.mail_from_name,
    MAIL_STARTTLS=_settings.mail_use_tls,
    MAIL_SSL_TLS=_settings.mail_use_ssl,
    USE_CREDENTIALS=True,
)


def get_mail_client() -> FastMail:
    return FastMail(mail_config)


def build_message(subject: str, recipients: list[str], body: str) -> MessageSchema:
    return MessageSchema(
        subject=subject,
        recipients=recipients,
        body=body,
        subtype="html",
    )

