import uuid
from pathlib import Path

from fastapi import APIRouter, BackgroundTasks, Depends, File, Form, UploadFile
from sqlalchemy.orm import Session

from analysis_service import process_analysis
from config import settings
from database import get_db
from dependencies import get_current_user
from errors import AppError
from models import EnvironmentCondition, PlantAnalysis, User

router = APIRouter(prefix="/api/v1/analyses", tags=["Analiz"])

ALLOWED_TYPES = {"image/jpeg": ".jpg", "image/png": ".png", "image/webp": ".webp"}


@router.post("", status_code=202)
async def create_analysis(
    background_tasks: BackgroundTasks,
    photo: UploadFile = File(...),
    environment_id: int | None = Form(None),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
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

    upload_dir = Path(settings.upload_dir)
    upload_dir.mkdir(parents=True, exist_ok=True)
    file_name = uuid.uuid4().hex + extension
    (upload_dir / file_name).write_bytes(content)

    analysis = PlantAnalysis(
        user_id=user.id,
        environment_id=environment_id,
        photo_url=f"/uploads/{file_name}",
    )
    db.add(analysis)
    db.commit()
    db.refresh(analysis)

    background_tasks.add_task(process_analysis, analysis.id)
    return {"id": analysis.id, "status": analysis.status}