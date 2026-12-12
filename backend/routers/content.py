from datetime import datetime, timezone
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from database import get_db
from dependencies import get_current_user
from errors import AppError
from models import PlantFact, PlantSpecies, User, UserSettings
from schemas import FactOut, SpeciesListOut, SpeciesOut

router = APIRouter(prefix="/api/v1", tags=["Bilgi ve Tür"])


def local_today(timezone_name: str):
    try:
        return datetime.now(ZoneInfo(timezone_name)).date()
    except Exception:
        return datetime.now(timezone.utc).date()


@router.get("/facts/today", response_model=FactOut)
def today_fact(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    facts = db.scalars(
        select(PlantFact).where(PlantFact.language == user.language).order_by(PlantFact.id)
    ).all()
    if not facts:
        facts = db.scalars(select(PlantFact).order_by(PlantFact.id)).all()
    if not facts:
        raise AppError(404, "NOT_FOUND", "Bugün için bilgi bulunamadı.")
    settings_row = db.get(UserSettings, user.id)
    timezone_name = settings_row.timezone if settings_row is not None else "Europe/Istanbul"
    index = (local_today(timezone_name).toordinal() + user.id) % len(facts)
    return facts[index]


@router.get("/facts/{fact_id}", response_model=FactOut)
def get_fact(
    fact_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    fact = db.get(PlantFact, fact_id)
    if fact is None:
        raise AppError(404, "NOT_FOUND", "Bilgi bulunamadı.")
    return fact


@router.get("/species", response_model=SpeciesListOut)
def list_species(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    rows = db.scalars(select(PlantSpecies).order_by(PlantSpecies.name_tr)).all()
    items = [
        SpeciesOut(
            id=row.id,
            code=row.species_code,
            name_tr=row.name_tr,
            name_en=row.name_en,
            scientific_name=row.scientific_name,
        )
        for row in rows
    ]
    return SpeciesListOut(items=items)