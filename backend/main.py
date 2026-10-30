from fastapi import FastAPI

app = FastAPI(title="BotanicaAI API", version="1.2.0")

@app.get("/api/v1/health")
def health():
    return{"status" : "ok"}