from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from database import get_db
from dependencies import get_current_user
from errors import AppError
from models import EnvironmentCondition, User
from schemas import EnvironmentInput, EnvironmentOut

router = APIRouter(prefix="/api/v1/environments", tags=["Ortam"])


@router.post("", status_code=201)
def create_environment(
    data: EnvironmentInput,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    env = EnvironmentCondition(
        user_id=user.id,
        temperature_c=data.temperature_c,
        humidity_pct=data.humidity_pct,
    )
    db.add(env)
    db.commit()
    db.refresh(env)
    return EnvironmentOut.model_validate(env)


@router.get("/latest")
def latest_environment(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    env = db.scalar(
        select(EnvironmentCondition)
        .where(EnvironmentCondition.user_id == user.id)
        .order_by(EnvironmentCondition.recorded_at.desc())
        .limit(1)
    )
    if not env:
        raise AppError(404, "NOT_FOUND", "Henüz ortam bilgisi girilmemiş.")
    return EnvironmentOut.model_validate(env)