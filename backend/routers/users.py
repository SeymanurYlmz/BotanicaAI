from fastapi import APIRouter, Depends

from dependencies import get_current_user
from models import User
from schemas import UserOut

router = APIRouter(prefix="/api/v1", tags=["Profil"])


@router.get("/me")
def me(user: User = Depends(get_current_user)):
    return UserOut.model_validate(user)