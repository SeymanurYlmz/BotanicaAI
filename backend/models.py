from datetime import date,datetime, time
from decimal import Decimal
from sqlalchemy import Integer, SmallInteger, Date
from sqlalchemy.dialects.postgresql import JSONB

from sqlalchemy import BigInteger, Boolean, DateTime, ForeignKey, Identity, Numeric, Text, Time, text
from sqlalchemy.orm import Mapped, mapped_column

from database import Base


class User(Base):
    __tablename__ = "users"
    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    full_name: Mapped[str] = mapped_column(Text)
    email: Mapped[str] = mapped_column(Text)
    password_hash: Mapped[str] = mapped_column(Text)
    profile_photo_url: Mapped[str | None] = mapped_column(Text)
    language: Mapped[str] = mapped_column(Text, server_default=text("'tr'"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=text("clock_timestamp()"))
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=text("clock_timestamp()"))
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

class UserSettings(Base):
    __tablename__ = "user_settings"
    user_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("users.id",ondelete="CASCADE"), primary_key=True)
    watering_notif_enabled: Mapped[bool] = mapped_column(Boolean,server_default=text("true"))
    daily_fact_enabled: Mapped[bool] = mapped_column(Boolean,server_default=text("true"))
    reminder_time: Mapped[time] = mapped_column(Time,server_default=text("'09:00:00'"))
    timezone: Mapped[str] = mapped_column(Text,server_default=text("'Europe/Istanbul'"))

class AuthSession(Base):
    __tablename__ = "auth_sessions"
    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    user_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("users.id",ondelete="CASCADE"))
    token_hash: Mapped[str] = mapped_column(Text,unique=True)
    device_info: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=text("clock_timestamp()"))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

class EnvironmentCondition(Base):
    __tablename__ = "environment_conditions"
    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    user_id: Mapped[int] = mapped_column(BigInteger, ForeignKey("users.id",ondelete="CASCADE"))
    temperature_c: Mapped[Decimal] = mapped_column(Numeric(4, 1))
    humidity_pct: Mapped[Decimal] = mapped_column(Numeric(5, 2))
    recorded_at: Mapped[datetime] = mapped_column(DateTime(timezone=True),server_default=text("clock_timestamp()"))

class PlantSpecies(Base):
    __tablename__ = "plant_species"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    species_code: Mapped[str] = mapped_column(Text, unique=True)
    name_tr: Mapped[str] = mapped_column(Text)
    name_en: Mapped[str] = mapped_column(Text)
    scientific_name: Mapped[str | None] = mapped_column(Text)


class PlantAnalysis(Base):
    __tablename__ = "plant_analyses"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    plant_id: Mapped[int | None] = mapped_column(ForeignKey("plants.id", ondelete="SET NULL"))
    environment_id: Mapped[int | None] = mapped_column(ForeignKey("environment_conditions.id", ondelete="SET NULL"))
    species_id: Mapped[int | None] = mapped_column(ForeignKey("plant_species.id", ondelete="SET NULL"))
    condition_id: Mapped[int | None] = mapped_column(BigInteger)
    condition_confidence: Mapped[Decimal | None] = mapped_column(Numeric(3, 2))
    detected_species: Mapped[str | None] = mapped_column(Text)
    species_confidence: Mapped[Decimal | None] = mapped_column(Numeric(3, 2))
    recognition_status: Mapped[str | None] = mapped_column(Text)
    health_percent: Mapped[int | None] = mapped_column(SmallInteger)
    care_score: Mapped[int | None] = mapped_column(SmallInteger)
    summary_text: Mapped[str | None] = mapped_column(Text)
    status: Mapped[str] = mapped_column(Text, server_default="pending")
    error_code: Mapped[str | None] = mapped_column(Text)
    model_version: Mapped[str | None] = mapped_column(Text)
    raw_ai_response: Mapped[dict | None] = mapped_column(JSONB)
    photo_url: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=text("clock_timestamp()"))
    analyzed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class CareRecommendation(Base):
    __tablename__ = "care_recommendations"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    analysis_id: Mapped[int] = mapped_column(ForeignKey("plant_analyses.id", ondelete="CASCADE"), unique=True)
    watering_interval_days: Mapped[int | None] = mapped_column(Integer)
    light_requirement: Mapped[str | None] = mapped_column(Text)
    temp_min_c: Mapped[Decimal | None] = mapped_column(Numeric(4, 1))
    temp_max_c: Mapped[Decimal | None] = mapped_column(Numeric(4, 1))
    humidity_min_pct: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    humidity_max_pct: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    pot_type: Mapped[str | None] = mapped_column(Text)
    soil_type: Mapped[str | None] = mapped_column(Text)
    fertilizer_interval_days: Mapped[int | None] = mapped_column(Integer)
    extra_notes: Mapped[str | None] = mapped_column(Text)

class SpeciesCareTemplate(Base):
    __tablename__ = "species_care_templates"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    species_id: Mapped[int] = mapped_column(ForeignKey("plant_species.id", ondelete="CASCADE"), unique=True)
    watering_interval_days: Mapped[int] = mapped_column(Integer)
    light_requirement: Mapped[str] = mapped_column(Text)
    temp_min_c: Mapped[Decimal | None] = mapped_column(Numeric(4, 1))
    temp_max_c: Mapped[Decimal | None] = mapped_column(Numeric(4, 1))
    humidity_min_pct: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    humidity_max_pct: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    pot_type: Mapped[str | None] = mapped_column(Text)
    soil_type: Mapped[str | None] = mapped_column(Text)
    fertilizer_interval_days: Mapped[int | None] = mapped_column(Integer)
    extra_notes: Mapped[str | None] = mapped_column(Text)

class Plant(Base):
    __tablename__ = "plants"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    species_id: Mapped[int | None] = mapped_column(ForeignKey("plant_species.id", ondelete="SET NULL"))
    species_source: Mapped[str | None] = mapped_column(Text, server_default="ai")
    nickname: Mapped[str | None] = mapped_column(Text)
    cover_photo_url: Mapped[str | None] = mapped_column(Text)
    notes: Mapped[str | None] = mapped_column(Text)
    added_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=text("clock_timestamp()"))
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class CareReminder(Base):
    __tablename__ = "care_reminders"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    plant_id: Mapped[int] = mapped_column(ForeignKey("plants.id", ondelete="CASCADE"))
    care_type: Mapped[str] = mapped_column(Text)
    interval_days: Mapped[int] = mapped_column(Integer)
    next_due_date: Mapped[date] = mapped_column(Date)
    is_active: Mapped[bool] = mapped_column(Boolean, server_default=text("true"))


class CareLog(Base):
    __tablename__ = "care_logs"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    plant_id: Mapped[int] = mapped_column(ForeignKey("plants.id", ondelete="CASCADE"))
    care_type: Mapped[str] = mapped_column(Text)
    performed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=text("clock_timestamp()"))
    note: Mapped[str | None] = mapped_column(Text)

class PlantFact(Base):
    __tablename__ = "plant_facts"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    title: Mapped[str] = mapped_column(Text)
    content: Mapped[str] = mapped_column(Text)
    category: Mapped[str | None] = mapped_column(Text)
    species_id: Mapped[int | None] = mapped_column(ForeignKey("plant_species.id", ondelete="SET NULL"))
    language: Mapped[str] = mapped_column(Text, server_default=text("'tr'"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=text("clock_timestamp()"))

class DeviceToken(Base):
    __tablename__ = "device_tokens"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    push_token: Mapped[str] = mapped_column(Text)
    platform: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=text("clock_timestamp()"))


class PasswordResetToken(Base):
    __tablename__ = "password_reset_tokens"

    id: Mapped[int] = mapped_column(BigInteger, Identity(always=True), primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    token_hash: Mapped[str] = mapped_column(Text, unique=True)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True))
    used_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))