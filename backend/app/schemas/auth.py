from pydantic import BaseModel, EmailStr, Field


class EmailOtpRequest(BaseModel):
    email: EmailStr
    full_name: str | None = Field(default=None, max_length=255)


class EmailOtpVerify(BaseModel):
    email: EmailStr
    code: str = Field(..., min_length=6, max_length=6)
    full_name: str | None = Field(default=None, max_length=255)


class EmailOtpVerifyResponse(BaseModel):
    custom_token: str
    is_new_user: bool
