import mimetypes
import os
from pathlib import Path
import httpx

AI_SERVICE_URL = os.getenv("AI_SERVICE_URL", "http://localhost:8001").rstrip("/")


def analyze_photo(photo_path: str, known_species_id: int | None = None) -> dict:
    path = Path(photo_path)
    url = f"{AI_SERVICE_URL}/analyze"

    mime_type, _ = mimetypes.guess_type(path.name)
    if not mime_type:
        mime_type = "image/jpeg"

    data: dict[str, str] = {}
    if known_species_id is not None:
        data["known_species_id"] = str(known_species_id)

    with path.open("rb") as f:
        files = {"file": (path.name, f, mime_type)}
        with httpx.Client(timeout=25.0) as client:
            response = client.post(url, files=files, data=data)
            response.raise_for_status()
            return response.json()