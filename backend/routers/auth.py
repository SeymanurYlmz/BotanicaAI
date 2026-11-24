from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError
from models import User, UserSettings

from database import get_db
from errors import AppError
from models import User
from schemas import RegisterRequest, UserOut
from security import hash_password

router = APIRouter(prefix="/api/v1/auth", tags=["Auth"])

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

