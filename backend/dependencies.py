import jwt
from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from config import settings
from database import get_db
from errors import AppError
from models import User

bearer = HTTPBearer(auto_error=False)


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer),
    db: Session = Depends(get_db),
) -> User:
    if credentials is None:
        raise AppError(401, "TOKEN_EXPIRED", "Oturum bulunamadı, lütfen giriş yapın.")
    try:
        payload = jwt.decode(
            credentials.credentials,
            settings.jwt_secret,
            algorithms=[settings.jwt_algorithm],
        )
        user_id = int(payload["sub"])
    except (jwt.PyJWTError, KeyError, ValueError):
        raise AppError(401, "TOKEN_EXPIRED", "Oturum süresi doldu, lütfen tekrar giriş yapın.")
    user = db.get(User, user_id)
    if user is None or user.deleted_at is not None:
        raise AppError(401, "TOKEN_EXPIRED", "Oturum süresi doldu, lütfen tekrar giriş yapın.")
    return user