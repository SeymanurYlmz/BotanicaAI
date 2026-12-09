from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, Response
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from config import settings
from database import get_db
from dependencies import get_current_user
from errors import AppError
from models import AuthSession, PasswordResetToken, User, UserSettings
from schemas import (
    ForgotPasswordRequest,
    LoginRequest,
    LogoutRequest,
    RefreshRequest,
    RegisterRequest,
    ResetPasswordRequest,
    UserOut,
)
from security import (
    create_access_token,
    create_refresh_token,
    create_reset_token,
    hash_password,
    hash_token,
    verify_password,
)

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
    tokens = issue_tokens(db, user)
    return {"user": UserOut.model_validate(user), **tokens}


@router.post("/login")
def login(data: LoginRequest, db: Session = Depends(get_db)):
    email = data.email.lower()
    user = db.scalar(select(User).where(func.lower(User.email) == email, User.deleted_at.is_(None)))
    if not user or not verify_password(data.password, user.password_hash):
        raise AppError(401, "INVALID_CREDENTIALS", "Geçersiz kimlik bilgileri.", {"email": "E-posta veya şifre hatalı."})
    tokens = issue_tokens(db, user)
    return {"user": UserOut.model_validate(user), **tokens}

@router.post("/refresh")
def refresh(data: RefreshRequest, db: Session = Depends(get_db)):
    token_hash = hash_token(data.refresh_token)
    session = db.scalar(
        select(AuthSession).where(
            AuthSession.token_hash == token_hash,
            AuthSession.revoked_at.is_(None),
            AuthSession.expires_at > datetime.now(timezone.utc),
        )
    )
    if not session:
        raise AppError(401, "TOKEN_EXPIRED", "Oturum süresi doldu, lütfen tekrar giriş yapın.")
    user = db.get(User, session.user_id)
    if not user or user.deleted_at is not None:
        raise AppError(401, "TOKEN_EXPIRED", "Oturum süresi doldu, lütfen tekrar giriş yapın.")
    session.revoked_at = datetime.now(timezone.utc)
    return issue_tokens(db, user)

@router.post("/logout", status_code=204)
def logout(
    data: LogoutRequest | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    query = select(AuthSession).where(
        AuthSession.user_id == user.id,
        AuthSession.revoked_at.is_(None),
    )
    if data is not None and data.refresh_token:
        query = query.where(AuthSession.token_hash == hash_token(data.refresh_token))
    now = datetime.now(timezone.utc)
    for session in db.scalars(query).all():
        session.revoked_at = now
    db.commit()
    return Response(status_code=204)

@router.post("/forgot-password", status_code=204)
def forgot_password(data: ForgotPasswordRequest, db: Session = Depends(get_db)):
    email = data.email.lower()
    user = db.scalar(
        select(User).where(func.lower(User.email) == email, User.deleted_at.is_(None))
    )
    if user is not None:
        token = create_reset_token()
        db.add(
            PasswordResetToken(
                user_id=user.id,
                token_hash=hash_token(token),
                expires_at=datetime.now(timezone.utc) + timedelta(minutes=settings.password_reset_minutes),
            )
        )
        db.commit()
        print(f"SIFIRLAMA TOKEN ({email}): {token}", flush=True)
    return Response(status_code=204)


@router.post("/reset-password", status_code=204)
def reset_password(data: ResetPasswordRequest, db: Session = Depends(get_db)):
    now = datetime.now(timezone.utc)
    row = db.scalar(
        select(PasswordResetToken).where(
            PasswordResetToken.token_hash == hash_token(data.token),
            PasswordResetToken.used_at.is_(None),
            PasswordResetToken.expires_at > now,
        )
    )
    user = db.get(User, row.user_id) if row is not None else None
    if row is None or user is None or user.deleted_at is not None:
        raise AppError(
            400,
            "VALIDATION_ERROR",
            "Bağlantı geçersiz veya süresi dolmuş.",
            {"token": "Geçersiz veya süresi dolmuş."},
        )
    user.password_hash = hash_password(data.new_password)
    row.used_at = now
    sessions = db.scalars(
        select(AuthSession).where(AuthSession.user_id == user.id, AuthSession.revoked_at.is_(None))
    ).all()
    for session in sessions:
        session.revoked_at = now
    db.commit()
    return Response(status_code=204)