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

class CareOut(BaseModel):
    watering_interval_days: int | None = None
    light_requirement: str | None = None
    temp_min_c: float | None = None
    temp_max_c: float | None = None
    humidity_min_pct: int | None = None
    humidity_max_pct: int | None = None
    pot_type: str | None = None
    soil_type: str | None = None
    fertilizer_interval_days: int | None = None
    extra_notes: str | None = None
    model_config = ConfigDict(from_attributes=True)


class AnalysisErrorOut(BaseModel):
    code: str
    message: str


class AnalysisOut(BaseModel):
    id: int
    status: str
    recognition_status: str | None = None
    photo_url: str | None = None
    species_id: int | None = None
    detected_species: str | None = None
    species_confidence: float | None = None
    health_percent: int | None = None
    care_score: int | None = None
    summary_text: str | None = None
    care: CareOut | None = None
    model_version: str | None = None
    analyzed_at: datetime | None = None
    error: AnalysisErrorOut | None = None
    model_config = ConfigDict(from_attributes=True)

class AnalysisListOut(BaseModel):
    page: int
    limit: int
    total: int
    items: list[AnalysisOut]