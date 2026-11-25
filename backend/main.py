from fastapi import FastAPI

from errors import register_error_handlers
from routers.auth import router as auth_router
from routers.users import router as users_router
from routers.environments import router as environments_router

app = FastAPI(title="BotanicaAI API", version="1.2.0")

register_error_handlers(app)
app.include_router(auth_router)
app.include_router(users_router)
app.include_router(environments_router)


@app.get("/api/v1/health")
def health():
    return {"status": "ok"}