from datetime import date, timedelta

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from config import settings
from database import get_db
from dependencies import get_current_user
from errors import AppError
from models import CareRecommendation, CareReminder, Plant, PlantAnalysis, User
from plant_service import build_plant_summary
from schemas import PlantCreate, PlantSummaryOut

router = APIRouter(prefix="/api/v1/plants", tags=["Bitki"])


@router.post("", status_code=201, response_model=PlantSummaryOut)
def create_plant(
    payload: PlantCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    analysis = db.get(PlantAnalysis, payload.analysis_id)
    if analysis is None or analysis.user_id != user.id:
        raise AppError(404, "NOT_FOUND", "Analiz bulunamadı.")
    if analysis.status != "completed":
        raise AppError(400, "VALIDATION_ERROR", "Analiz henüz tamamlanmadı.")
    if analysis.plant_id is not None:
        raise AppError(400, "VALIDATION_ERROR", "Bu analiz zaten bir bitkiye eklenmiş.")

    care = db.scalar(select(CareRecommendation).where(CareRecommendation.analysis_id == analysis.id))
    interval = payload.watering_interval_days
    if interval is None and care is not None:
        interval = care.watering_interval_days
    if interval is None:
        interval = settings.default_watering_interval_days

    recognized = analysis.recognition_status == "recognized"
    plant = Plant(
        user_id=user.id,
        species_id=analysis.species_id if recognized else None,
        species_source="ai" if recognized else None,
        nickname=payload.nickname,
        cover_photo_url=analysis.photo_url,
    )
    db.add(plant)
    db.flush()

    analysis.plant_id = plant.id
    db.add(
        CareReminder(
            plant_id=plant.id,
            care_type="watering",
            interval_days=interval,
            next_due_date=date.today() + timedelta(days=interval),
        )
    )
    db.commit()
    db.refresh(plant)
    return build_plant_summary(db, plant)