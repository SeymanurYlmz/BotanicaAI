from datetime import datetime, time
from decimal import Decimal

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