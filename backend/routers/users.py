from datetime import time

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from database import get_db
from dependencies import get_current_user
from models import User, UserSettings
from schemas import SettingsOut, SettingsUpdate, UserOut, UserUpdate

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