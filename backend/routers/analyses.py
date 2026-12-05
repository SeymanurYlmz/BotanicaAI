import uuid
from datetime import datetime, timezone
from pathlib import Path

from fastapi import APIRouter, BackgroundTasks, Depends, File, Form, Query, UploadFile
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from analysis_service import process_analysis
from config import settings
from database import get_db
from dependencies import get_current_user
from errors import AppError
from models import CareRecommendation, EnvironmentCondition, PlantAnalysis, User
from plant_service import get_own_plant
from schemas import AnalysisErrorOut, AnalysisListOut, AnalysisOut, CareOut

router = APIRouter(prefix="/api/v1/analyses", tags=["Analiz"])

ALLOWED_TYPES = {"image/jpeg": ".jpg", "image/png": ".png", "image/webp": ".webp"}

ERROR_MESSAGES = {
    "INVALID_IMAGE": "Fotoğraf işlenemedi.",
    "AI_TIMEOUT": "Yapay zekâ servisi zamanında yanıt vermedi.",
    "AI_INVALID_OUTPUT": "Yapay zekâ geçerli bir sonuç üretemedi.",
    "AI_UNAVAILABLE": "Yapay zekâ servisine ulaşılamadı.",
}


@router.post("", status_code=202)
async def create_analysis(
    background_tasks: BackgroundTasks,
    photo: UploadFile = File(...),
    environment_id: int | None = Form(None),
    plant_id: int | None = Form(None),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    today_start = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
    used_today = db.scalar(
        select(func.count())
        .select_from(PlantAnalysis)
        .where(PlantAnalysis.user_id == user.id, PlantAnalysis.created_at >= today_start)
    )
    if used_today >= settings.daily_analysis_limit:
        raise AppError(429, "ANALYSIS_LIMIT_REACHED", "Günlük analiz hakkınız doldu.")

    extension = ALLOWED_TYPES.get(photo.content_type)
    if extension is None:
        raise AppError(422, "UNSUPPORTED_FILE_TYPE", "Yalnızca JPEG, PNG veya WebP yüklenebilir.")

    content = await photo.read()
    if len(content) > settings.max_upload_bytes:
        raise AppError(413, "FILE_TOO_LARGE", "Fotoğraf en fazla 10 MB olabilir.")

    if environment_id is not None:
        environment = db.get(EnvironmentCondition, environment_id)
        if environment is None or environment.user_id != user.id:
            raise AppError(404, "NOT_FOUND", "Ortam bilgisi bulunamadı.")

    if plant_id is not None:
        get_own_plant(db, plant_id, user.id)

    upload_dir = Path(settings.upload_dir)
    upload_dir.mkdir(parents=True, exist_ok=True)
    file_name = uuid.uuid4().hex + extension
    (upload_dir / file_name).write_bytes(content)

    analysis = PlantAnalysis(
        user_id=user.id,
        environment_id=environment_id,
        plant_id=plant_id,
        photo_url=f"/uploads/{file_name}",
    )
    db.add(analysis)
    db.commit()
    db.refresh(analysis)

    background_tasks.add_task(process_analysis, analysis.id)
    return {"id": analysis.id, "status": analysis.status}


def build_analysis_out(analysis: PlantAnalysis, care: CareRecommendation | None) -> AnalysisOut:
    result = AnalysisOut.model_validate(analysis)
    if care is not None:
        result.care = CareOut.model_validate(care)
    if analysis.status == "failed":
        result.error = AnalysisErrorOut(
            code=analysis.error_code,
            message=ERROR_MESSAGES.get(analysis.error_code, "Analiz başarısız oldu."),
        )
    return result


@router.get("", response_model=AnalysisListOut)
def list_analyses(
    page: int = Query(1, ge=1),
    limit: int = Query(20, ge=1, le=50),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    total = db.scalar(
        select(func.count()).select_from(PlantAnalysis).where(PlantAnalysis.user_id == user.id)
    )
    rows = db.scalars(
        select(PlantAnalysis)
        .where(PlantAnalysis.user_id == user.id)
        .order_by(PlantAnalysis.created_at.desc(), PlantAnalysis.id.desc())
        .offset((page - 1) * limit)
        .limit(limit)
    ).all()

    care_by_analysis = {}
    if rows:
        care_rows = db.scalars(
            select(CareRecommendation).where(CareRecommendation.analysis_id.in_([row.id for row in rows]))
        ).all()
        care_by_analysis = {care.analysis_id: care for care in care_rows}

    items = [build_analysis_out(row, care_by_analysis.get(row.id)) for row in rows]
    return AnalysisListOut(page=page, limit=limit, total=total, items=items)


@router.get("/{analysis_id}", response_model=AnalysisOut)
def get_analysis(
    analysis_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    analysis = db.get(PlantAnalysis, analysis_id)
    if analysis is None or analysis.user_id != user.id:
        raise AppError(404, "NOT_FOUND", "Analiz bulunamadı.")
    care = db.scalar(select(CareRecommendation).where(CareRecommendation.analysis_id == analysis.id))
    return build_analysis_out(analysis, care)