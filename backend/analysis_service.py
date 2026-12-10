from datetime import datetime, timezone
from pathlib import Path

from sqlalchemy import select

import ai_client
from config import settings
from database import SessionLocal
from models import (
    CareRecommendation,
    EnvironmentCondition,
    Plant,
    PlantAnalysis,
    PlantSpecies,
    SpeciesCareTemplate,
)
from rules import build_summary, calculate_care_score, decide_recognition


def mark_failed(db, analysis_id: int, error_code: str) -> None:
    db.rollback()
    analysis = db.get(PlantAnalysis, analysis_id)
    if analysis is not None:
        analysis.status = "failed"
        analysis.error_code = error_code
        analysis.analyzed_at = datetime.now(timezone.utc)
        db.commit()


def copy_care(analysis_id: int, template: SpeciesCareTemplate) -> CareRecommendation:
    return CareRecommendation(
        analysis_id=analysis_id,
        watering_interval_days=template.watering_interval_days,
        light_requirement=template.light_requirement,
        temp_min_c=template.temp_min_c,
        temp_max_c=template.temp_max_c,
        humidity_min_pct=template.humidity_min_pct,
        humidity_max_pct=template.humidity_max_pct,
        pot_type=template.pot_type,
        soil_type=template.soil_type,
        fertilizer_interval_days=template.fertilizer_interval_days,
        extra_notes=template.extra_notes,
    )


def process_analysis(analysis_id: int) -> None:
    db = SessionLocal()
    try:
        analysis = db.get(PlantAnalysis, analysis_id)
        if analysis is None:
            return

        known_species = None
        if analysis.plant_id is not None:
            plant = db.get(Plant, analysis.plant_id)
            if plant is not None and plant.species_id is not None:
                known_species = db.get(PlantSpecies, plant.species_id)

        photo_path = str(Path(settings.upload_dir) / Path(analysis.photo_url).name)
        known_species_code = known_species.species_code if known_species is not None else None
        try:
            result = ai_client.analyze_photo(photo_path, known_species_code)
        except ai_client.AIError as error:
            mark_failed(db, analysis_id, error.code)
            return
        except Exception:
            mark_failed(db, analysis_id, "AI_UNAVAILABLE")
            return

        if known_species is not None:
            species = known_species
            status = "recognized"
        else:
            species = None
            if result["species_code"] is not None:
                species = db.scalar(
                    select(PlantSpecies).where(PlantSpecies.species_code == result["species_code"])
                )
            status = decide_recognition(result["species_code"], result["species_confidence"], species)

        analysis.recognition_status = status
        analysis.species_confidence = result.get("species_confidence")
        analysis.health_percent = result["health_percent"]
        analysis.model_version = result["model_version"]
        analysis.raw_ai_response = result

        species_name = None
        care_score = None
        if status == "recognized":
            species_name = species.name_tr
            analysis.species_id = species.id
            analysis.detected_species = species_name
            template = db.scalar(
                select(SpeciesCareTemplate).where(SpeciesCareTemplate.species_id == species.id)
            )
            if template is not None:
                environment = None
                if analysis.environment_id is not None:
                    environment = db.get(EnvironmentCondition, analysis.environment_id)
                care_score = calculate_care_score(template, environment)
                analysis.care_score = care_score
                db.add(copy_care(analysis.id, template))

        analysis.summary_text = build_summary(status, species_name, analysis.health_percent, care_score)
        analysis.status = "completed"
        analysis.analyzed_at = datetime.now(timezone.utc)
        db.commit()
    except Exception:
        mark_failed(db, analysis_id, "AI_INVALID_OUTPUT")
    finally:
        db.close()