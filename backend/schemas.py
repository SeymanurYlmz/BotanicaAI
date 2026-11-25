from pydantic import BaseModel, ConfigDict, EmailStr, Field
from datetime import datetime

class RegisterRequest(BaseModel):
    full_name: str = Field(min_length=1, max_length=100)
    email: EmailStr 
    password: str = Field(min_length=8)


class LoginRequest(BaseModel):
    email : EmailStr
    password : str

class RefreshRequest(BaseModel):
    refresh_token: str


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    full_name: str
    email: str
    profile_photo_url: str | None=None
    language: str = "tr"

class EnvironmentInput(BaseModel):
    temperature_c: float = Field(ge=-10, le=50)
    humidity_pct: int = Field(ge=0, le=100)


class EnvironmentOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    temperature_c: float
    humidity_pct: int
    recorded_at: datetime