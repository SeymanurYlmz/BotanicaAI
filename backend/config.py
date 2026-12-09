from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    database_url: str
    jwt_secret: str
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 30
    refresh_token_days: int = 30
    password_reset_minutes: int = 30
    upload_dir: str = "uploads"
    max_upload_bytes: int = 10 * 1024 * 1024
    species_confidence_threshold: float = 0.60
    daily_analysis_limit: int = 20
    ai_service_url: str | None = None
    ai_timeout_seconds: int = 25
    model_config = SettingsConfigDict(env_file=".env")
    default_watering_interval_days: int = 7
    
settings = Settings()