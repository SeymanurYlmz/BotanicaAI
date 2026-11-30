from datetime import date, datetime, timedelta, timezone

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from config import settings
from database import get_db
from dependencies import get_current_user
from errors import AppError
from models import CareRecommendation, CareReminder, Plant, PlantAnalysis, PlantSpecies, User
from plant_service import build_plant_summary, get_own_plant
from routers.analyses import build_analysis_out
from schemas import (
    AnalysisHistoryItem,
    PlantCreate,
    PlantDetailOut,
    PlantListOut,
    PlantSummaryOut,
    PlantUpdate,
    ReminderOut,
)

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


@router.get("", response_model=PlantListOut)
def list_plants(
    page: int = Query(1, ge=1),
    limit: int = Query(20, ge=1, le=50),
    search: str | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    query = (
        select(Plant)
        .outerjoin(PlantSpecies, Plant.species_id == PlantSpecies.id)
        .where(Plant.user_id == user.id, Plant.deleted_at.is_(None))
    )
    if search:
        pattern = f"%{search.strip()}%"
        query = query.where(
            or_(
                Plant.nickname.ilike(pattern),
                PlantSpecies.name_tr.ilike(pattern),
                PlantSpecies.name_en.ilike(pattern),
            )
        )

    total = db.scalar(select(func.count()).select_from(query.subquery()))
    rows = db.scalars(
        query.order_by(Plant.added_at.desc(), Plant.id.desc()).offset((page - 1) * limit).limit(limit)
    ).all()
    items = [build_plant_summary(db, plant) for plant in rows]
    return PlantListOut(page=page, limit=limit, total=total, items=items)


@router.get("/{plant_id}", response_model=PlantDetailOut)
def get_plant(
    plant_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    plant = get_own_plant(db, plant_id, user.id)
    summary = build_plant_summary(db, plant)

    analyses = db.scalars(
        select(PlantAnalysis)
        .where(PlantAnalysis.plant_id == plant.id, PlantAnalysis.status == "completed")
        .order_by(PlantAnalysis.created_at.desc(), PlantAnalysis.id.desc())
    ).all()

    latest = None
    if analyses:
        care = db.scalar(select(CareRecommendation).where(CareRecommendation.analysis_id == analyses[0].id))
        latest = build_analysis_out(analyses[0], care)

    reminders = db.scalars(
        select(CareReminder).where(CareReminder.plant_id == plant.id).order_by(CareReminder.id)
    ).all()

    return PlantDetailOut(
        **summary.model_dump(),
        notes=plant.notes,
        latest_analysis=latest,
        reminders=[ReminderOut.model_validate(reminder) for reminder in reminders],
        analysis_history=[
            AnalysisHistoryItem(id=a.id, health_percent=a.health_percent, analyzed_at=a.analyzed_at)
            for a in analyses
        ],
    )


@router.patch("/{plant_id}", response_model=PlantSummaryOut)
def update_plant(
    plant_id: int,
    payload: PlantUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    plant = get_own_plant(db, plant_id, user.id)
    data = payload.model_dump(exclude_unset=True)

    if "nickname" in data:
        plant.nickname = data["nickname"]
    if "notes" in data:
        plant.notes = data["notes"]
    if data.get("species_id") is not None:
        if db.get(PlantSpecies, data["species_id"]) is None:
            raise AppError(404, "NOT_FOUND", "Tür bulunamadı.")
        plant.species_id = data["species_id"]
        plant.species_source = "user"

    db.commit()
    db.refresh(plant)
    return build_plant_summary(db, plant)


@router.delete("/{plant_id}", status_code=204)
def delete_plant(
    plant_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    plant = get_own_plant(db, plant_id, user.id)
    plant.deleted_at = datetime.now(timezone.utc)
    db.commit()
    return Response(status_code=204)