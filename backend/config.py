from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    database_url: str
    jwt_secret: str
    jwt_algoritma: str = "HS256"
    access_token_minute: int = 30
    refresh_token_days: int = 30
    model_config = SettingsConfigDict(env_file=".env")


settings = Settings()