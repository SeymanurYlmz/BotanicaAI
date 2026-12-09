from pwdlib import PasswordHash
import hashlib
import secrets
from datetime import datetime, timedelta, timezone

import jwt

from config import settings

hasher = PasswordHash.recommended()


def hash_password(password: str) -> str:
    return hasher.hash(password)

def verify_password(password: str, hashed: str) -> bool:
    return hasher.verify(password, hashed)

def hash_token(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()

def create_refresh_token() -> str:
    return secrets.token_urlsafe(32)

def create_access_token(user_id: int) -> str:
    expire = datetime.now(timezone.utc) + timedelta(minutes=settings.access_token_minutes)
    payload = {"sub": str(user_id), "exp": expire}
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)

def create_reset_token() -> str:
    return secrets.token_urlsafe(32)