from datetime import date

from sqlalchemy import select
from sqlalchemy.orm import Session

from models import CareReminder, Plant, PlantAnalysis, PlantSpecies
from rules import status_label
from schemas import PlantSummaryOut
from errors import AppError


def build_plant_summary(db: Session, plant: Plant) -> PlantSummaryOut:
    species_name = None
    if plant.species_id is not None:
        species = db.get(PlantSpecies, plant.species_id)
        if species is not None:
            species_name = species.name_tr

    latest = db.scalar(
        select(PlantAnalysis)
        .where(PlantAnalysis.plant_id == plant.id, PlantAnalysis.status == "completed")
        .order_by(PlantAnalysis.created_at.desc(), PlantAnalysis.id.desc())
    )
    health = latest.health_percent if latest is not None else None

    reminder = db.scalar(
        select(CareReminder).where(
            CareReminder.plant_id == plant.id,
            CareReminder.care_type == "watering",
            CareReminder.is_active.is_(True),
        )
    )
    next_date = reminder.next_due_date if reminder is not None else None
    days_left = (next_date - date.today()).days if next_date is not None else None

    return PlantSummaryOut(
        id=plant.id,
        nickname=plant.nickname,
        species=species_name,
        species_id=plant.species_id,
        species_source=plant.species_source,
        cover_photo_url=plant.cover_photo_url,
        latest_health_percent=health,
        status_label=status_label(health),
        next_watering_date=next_date,
        days_until_watering=days_left,
        added_at=plant.added_at,
    )

def get_own_plant(db: Session, plant_id: int, user_id: int) -> Plant:
    plant = db.get(Plant, plant_id)
    if plant is None or plant.user_id != user_id or plant.deleted_at is not None:
        raise AppError(404, "NOT_FOUND", "Bitki bulunamadı.")
    return plant