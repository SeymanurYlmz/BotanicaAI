from datetime import timedelta

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from database import get_db
from dependencies import get_current_user
from errors import AppError
from models import CareLog, CareReminder, Plant, User
from schemas import ReminderOut, ReminderUpdate

router = APIRouter(prefix="/api/v1/reminders", tags=["Bakım"])


@router.patch("/{reminder_id}", response_model=ReminderOut)
def update_reminder(
    reminder_id: int,
    payload: ReminderUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    reminder = db.get(CareReminder, reminder_id)
    plant = db.get(Plant, reminder.plant_id) if reminder is not None else None
    if plant is None or plant.user_id != user.id or plant.deleted_at is not None:
        raise AppError(404, "NOT_FOUND", "Hatırlatıcı bulunamadı.")

    data = payload.model_dump(exclude_unset=True)
    if data.get("is_active") is not None:
        reminder.is_active = data["is_active"]
    if data.get("interval_days") is not None:
        reminder.interval_days = data["interval_days"]
        last_log = db.scalar(
            select(CareLog)
            .where(CareLog.plant_id == plant.id, CareLog.care_type == reminder.care_type)
            .order_by(CareLog.performed_at.desc())
        )
        base = last_log.performed_at.date() if last_log is not None else plant.added_at.date()
        reminder.next_due_date = base + timedelta(days=reminder.interval_days)

    db.commit()
    db.refresh(reminder)
    return ReminderOut.model_validate(reminder)