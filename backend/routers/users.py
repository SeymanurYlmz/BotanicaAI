from datetime import time
from pathlib import Path

from fastapi import APIRouter, Depends, Response
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from config import settings
from database import get_db
from dependencies import get_current_user
from errors import AppError
from models import DeviceToken, Plant, PlantAnalysis, User, UserSettings
from schemas import (
    ChangePasswordRequest,
    DeviceTokenRequest,
    SettingsOut,
    SettingsUpdate,
    UserOut,
    UserUpdate,
)
from security import hash_password, verify_password

router = APIRouter(prefix="/api/v1", tags=["Profil"])


def get_settings_row(db: Session, user: User) -> UserSettings:
    row = db.get(UserSettings, user.id)
    if row is None:
        row = UserSettings(user_id=user.id)
        db.add(row)
        db.commit()
        db.refresh(row)
    return row


def build_settings_out(row: UserSettings) -> SettingsOut:
    return SettingsOut(
        watering_notif_enabled=row.watering_notif_enabled,
        daily_fact_enabled=row.daily_fact_enabled,
        reminder_time=row.reminder_time.strftime("%H:%M"),
        timezone=row.timezone,
    )


def collect_photo_paths(db: Session, user_id: int) -> set[Path]:
    analysis_urls = db.scalars(
        select(PlantAnalysis.photo_url).where(PlantAnalysis.user_id == user_id)
    ).all()
    cover_urls = db.scalars(
        select(Plant.cover_photo_url).where(Plant.user_id == user_id, Plant.cover_photo_url.is_not(None))
    ).all()
    paths = set()
    for url in [*analysis_urls, *cover_urls]:
        if url and url.startswith("/uploads/"):
            paths.add(Path(settings.upload_dir) / Path(url).name)
    return paths


@router.get("/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)):
    return user


@router.patch("/me", response_model=UserOut)
def update_me(
    data: UserUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    changes = data.model_dump(exclude_unset=True)
    for field, value in changes.items():
        if value is None and field != "profile_photo_url":
            continue
        setattr(user, field, value)
    db.commit()
    db.refresh(user)
    return user


@router.delete("/me", status_code=204)
def delete_me(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    photo_paths = collect_photo_paths(db, user.id)
    db.delete(user)
    db.commit()
    for path in photo_paths:
        try:
            path.unlink(missing_ok=True)
        except OSError:
            pass
    return Response(status_code=204)


@router.post("/me/change-password", status_code=204)
def change_password(
    data: ChangePasswordRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not verify_password(data.current_password, user.password_hash):
        raise AppError(
            400,
            "VALIDATION_ERROR",
            "Mevcut şifre hatalı.",
            {"current_password": "Mevcut şifre hatalı."},
        )
    user.password_hash = hash_password(data.new_password)
    db.commit()
    return Response(status_code=204)


@router.post("/me/device-tokens", status_code=204)
def save_device_token(
    data: DeviceTokenRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    existing = db.scalar(
        select(DeviceToken).where(
            DeviceToken.user_id == user.id,
            DeviceToken.push_token == data.push_token,
        )
    )
    if existing is not None:
        existing.platform = data.platform
    else:
        db.add(DeviceToken(user_id=user.id, push_token=data.push_token, platform=data.platform))
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
    return Response(status_code=204)


@router.get("/me/settings", response_model=SettingsOut)
def get_settings(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return build_settings_out(get_settings_row(db, user))


@router.patch("/me/settings", response_model=SettingsOut)
def update_settings(
    data: SettingsUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    row = get_settings_row(db, user)
    changes = data.model_dump(exclude_unset=True)
    for field, value in changes.items():
        if value is None:
            continue
        if field == "reminder_time":
            hour, minute = value.split(":")
            value = time(int(hour), int(minute))
        setattr(row, field, value)
    db.commit()
    db.refresh(row)
    return build_settings_out(row)