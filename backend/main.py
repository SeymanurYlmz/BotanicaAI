from pathlib import Path

from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles

from config import settings
from errors import register_error_handlers
from routers.analyses import router as analyses_router
from routers.auth import router as auth_router
from routers.environments import router as environments_router
from routers.plants import router as plants_router
from routers.reminders import router as reminders_router
from routers.users import router as users_router
from routers.content import router as content_router

app = FastAPI(title="BotanicaAI API", version="1.2.0")

register_error_handlers(app)

Path(settings.upload_dir).mkdir(exist_ok=True)
app.mount("/uploads", StaticFiles(directory=settings.upload_dir), name="uploads")

app.include_router(auth_router)
app.include_router(users_router)
app.include_router(environments_router)
app.include_router(analyses_router)
app.include_router(plants_router)
app.include_router(reminders_router)
app.include_router(content_router)


@app.get("/api/v1/health")
def health():
    return {"status": "ok"}