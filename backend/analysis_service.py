from datetime import datetime, timezone
from pathlib import Path

from sqlalchemy import select

import ai_client
from config import settings
from database import SessionLocal
from models import PlantAnalysis, PlantSpecies
from rules import decide_recognition


def mark_failed(db, analysis_id: int, error_code: str) -> None:
    db.rollback()
    analysis = db.get(PlantAnalysis, analysis_id)
    if analysis is not None:
        analysis.status = "failed"
        analysis.error_code = error_code
        analysis.analyzed_at = datetime.now(timezone.utc)
        db.commit()


def process_analysis(analysis_id: int) -> None:
    db = SessionLocal()
    try:
        analysis = db.get(PlantAnalysis, analysis_id)
        if analysis is None:
            return

        photo_path = str(Path(settings.upload_dir) / Path(analysis.photo_url).name)
        try:
            result = ai_client.analyze_photo(photo_path)
        except Exception:
            mark_failed(db, analysis_id, "AI_UNAVAILABLE")
            return

        species = None
        if result["species_code"] is not None:
            species = db.scalar(
                select(PlantSpecies).where(PlantSpecies.species_code == result["species_code"])
            )

        status = decide_recognition(result["species_code"], result["species_confidence"], species)

        analysis.recognition_status = status
        analysis.species_confidence = result["species_confidence"]
        analysis.health_percent = result["health_percent"]
        analysis.model_version = result["model_version"]
        analysis.raw_ai_response = result
        if status == "recognized":
            analysis.species_id = species.id
            analysis.detected_species = species.name_tr
        analysis.status = "completed"
        analysis.analyzed_at = datetime.now(timezone.utc)
        db.commit()
    except Exception:
        mark_failed(db, analysis_id, "AI_INVALID_OUTPUT")
    finally:
        db.close()