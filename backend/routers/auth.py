from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from config import settings
from database import get_db
from errors import AppError
from models import AuthSession, User, UserSettings
from schemas import LoginRequest, RegisterRequest, UserOut
from security import create_access_token, create_refresh_token, hash_password, hash_token, verify_password

router = APIRouter(prefix="/api/v1/auth", tags=["Auth"])
def issue_tokens(db: Session, user: User) -> dict:
    refresh_token = create_refresh_token()
    session = AuthSession(
        user_id=user.id,
        token_hash=hash_token(refresh_token),
        expires_at=datetime.now(timezone.utc) + timedelta(days=settings.refresh_token_days),
    )
    db.add(session)
    db.commit()
    return {
        "access_token": create_access_token(user.id),
        "refresh_token": refresh_token,
    }

@router.post("/register", status_code=201)
def register(data: RegisterRequest, db:Session = Depends(get_db)):
    email = data.email.lower()
    mevcut = db.scalar(select(User).where(func.lower(User.email) == email))
    if mevcut:
        raise AppError(409, "EMAIL_ALREADY_EXISTS", "Bu e-posta adresi zaten kayıtlı.", {"email": "Zaten kullanımda"})

    user = User(
        full_name=data.full_name,
        email=email,
        password_hash=hash_password(data.password),
    )
    db.add(user)
    try:
        db.flush()
        db.add(UserSettings(user_id=user.id))
        db.commit()
    except IntegrityError:
        db.rollback()
        raise AppError(409, "EMAIL_ALREADY_EXISTS", "Bu e-posta adresi zaten kayıtlı.", {"email": "Zaten kullanımda"})
    db.refresh(user)

    return {"user": UserOut.model_validate(user)}

@router.post("/login")
def login(data: LoginRequest, db: Session = Depends(get_db)):
    email = data.email.lower()
    user = db.scalar(select(User).where(func.lower(User.email) == email, User.deleted_at.is_(None)))
    if not user or not verify_password(data.password, user.password_hash):
        raise AppError(401, "INVALID_CREDENTIALS", "Geçersiz kimlik bilgileri.", {"email": "E-posta veya şifre hatalı."})
    tokens = issue_tokens(db, user)
    return {"user": UserOut.model_validate(user), **tokens}
