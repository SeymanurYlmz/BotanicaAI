from pydantic import BaseModel, ConfigDict, EmailStr, Field
from datetime import date,datetime
from typing import Literal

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

class PlantCreate(BaseModel):
    analysis_id: int
    nickname: str | None = Field(default=None, max_length=100)
    watering_interval_days: int | None = Field(default=None, ge=1)


class PlantSummaryOut(BaseModel):
    id: int
    nickname: str | None = None
    species: str | None = None
    species_id: int | None = None
    species_source: str | None = None
    cover_photo_url: str | None = None
    latest_health_percent: int | None = None
    status_label: str | None = None
    next_watering_date: date | None = None
    days_until_watering: int | None = None
    added_at: datetime

class ReminderOut(BaseModel):
    id: int
    care_type: str
    interval_days: int
    next_due_date: date | None = None
    is_active: bool
    model_config = ConfigDict(from_attributes=True)


class AnalysisHistoryItem(BaseModel):
    id: int
    health_percent: int | None = None
    analyzed_at: datetime | None = None


class PlantDetailOut(PlantSummaryOut):
    notes: str | None = None
    latest_analysis: AnalysisOut | None = None
    reminders: list[ReminderOut] = []
    analysis_history: list[AnalysisHistoryItem] = []


class PlantListOut(BaseModel):
    page: int
    limit: int
    total: int
    items: list[PlantSummaryOut]


class PlantUpdate(BaseModel):
    nickname: str | None = Field(default=None, max_length=100)
    notes: str | None = None
    species_id: int | None = None

class CareLogCreate(BaseModel):
    care_type: Literal["watering", "fertilizing"]
    performed_at: datetime | None = None
    note: str | None = None


class CareLogCreatedOut(BaseModel):
    id: int
    care_type: str
    next_due_date: date | None = None


class CareLogOut(BaseModel):
    id: int
    care_type: str
    performed_at: datetime
    note: str | None = None
    model_config = ConfigDict(from_attributes=True)


class UpcomingItem(BaseModel):
    care_type: str
    due_date: date


class CalendarOut(BaseModel):
    month: str
    logs: list[CareLogOut]
    upcoming: list[UpcomingItem]


class ReminderUpdate(BaseModel):
    is_active: bool | None = None
    interval_days: int | None = Field(default=None, ge=1)

class UserUpdate(BaseModel):
    full_name: str | None = Field(default=None, min_length=1, max_length=100)
    profile_photo_url: str | None = None
    language: str | None = Field(default=None, min_length=2, max_length=10)


class SettingsOut(BaseModel):
    watering_notif_enabled: bool
    daily_fact_enabled: bool
    reminder_time: str
    timezone: str


class SettingsUpdate(BaseModel):
    watering_notif_enabled: bool | None = None
    daily_fact_enabled: bool | None = None
    reminder_time: str | None = Field(default=None, pattern=r"^([01]\d|2[0-3]):[0-5]\d$")
    timezone: str | None = Field(default=None, min_length=1, max_length=64)


class LogoutRequest(BaseModel):
    refresh_token: str | None = None


class FactOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str
    content: str
    category: str | None = None
    species_id: int | None = None


class SpeciesOut(BaseModel):
    id: int
    code: str
    name_tr: str
    name_en: str | None = None
    scientific_name: str | None = None


class SpeciesListOut(BaseModel):
    items: list[SpeciesOut]

class ChangePasswordRequest(BaseModel):
    current_password: str
    new_password: str = Field(min_length=8)


class DeviceTokenRequest(BaseModel):
    push_token: str = Field(min_length=1)
    platform: Literal["ios", "android"]


class ForgotPasswordRequest(BaseModel):
    email: EmailStr


class ResetPasswordRequest(BaseModel):
    token: str
    new_password: str = Field(min_length=8)