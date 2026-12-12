import mimetypes
import random
from pathlib import Path

import httpx

from config import settings

SPECIES_CODES = ["aloe", "cactus", "money_plant", "snake_plant", "spider_plant"]


class AIError(Exception):
    def __init__(self, code: str):
        super().__init__(code)
        self.code = code


def analyze_photo(photo_path: str, known_species_code: str | None = None) -> dict:
    if settings.ai_service_url:
        return call_service(photo_path, known_species_code)
    return mock_result(known_species_code)


def mock_result(known_species_code: str | None) -> dict:
    if known_species_code in SPECIES_CODES:
        index = SPECIES_CODES.index(known_species_code)
    else:
        index = random.randrange(len(SPECIES_CODES))
    confidence = round(random.uniform(0.5, 0.98), 2)
    rest = (1 - confidence) / (len(SPECIES_CODES) - 1)
    probabilities = {code: round(rest, 4) for code in SPECIES_CODES}
    probabilities[SPECIES_CODES[index]] = confidence
    return {
        "species_code": SPECIES_CODES[index],
        "ai_class_index": index,
        "species_confidence": confidence,
        "health_percent": random.randint(40, 95),
        "model_version": "mock-v0.1",
        "probabilities": probabilities,
    }


def call_service(photo_path: str, known_species_code: str | None) -> dict:
    path = Path(photo_path)
    content_type = mimetypes.guess_type(path.name)[0] or "application/octet-stream"
    data = {}
    if known_species_code in SPECIES_CODES:
        data["known_species_id"] = SPECIES_CODES.index(known_species_code)
    try:
        with path.open("rb") as photo:
            response = httpx.post(
                settings.ai_service_url.rstrip("/") + "/analyze",
                files={"file": (path.name, photo, content_type)},
                data=data,
                timeout=settings.ai_timeout_seconds,
            )
    except httpx.TimeoutException:
        raise AIError("AI_TIMEOUT")
    except httpx.RequestError:
        raise AIError("AI_UNAVAILABLE")
    return parse_response(response, species_required="known_species_id" not in data)


def parse_response(response: httpx.Response, species_required: bool = True) -> dict:
    if response.status_code == 400:
        raise AIError("INVALID_IMAGE")
    if response.status_code == 422:
        low_confidence = low_confidence_result(response)
        if low_confidence is not None:
            return low_confidence
        raise AIError("AI_INVALID_OUTPUT")
    if response.status_code >= 500:
        raise AIError("AI_UNAVAILABLE")
    if response.status_code != 200:
        raise AIError("AI_INVALID_OUTPUT")
    try:
        data = response.json()
    except ValueError:
        raise AIError("AI_INVALID_OUTPUT")
    validate_output(data, species_required)
    return data


def low_confidence_result(response: httpx.Response) -> dict | None:
    try:
        detail = response.json()["detail"]
        if detail["error_code"] != "LOW_SPECIES_CONFIDENCE":
            return None
        confidence = float(detail["species_confidence"])
    except (ValueError, KeyError, TypeError):
        return None
    return {
        "species_code": None,
        "ai_class_index": None,
        "species_confidence": confidence,
        "health_percent": None,
        "model_version": None,
        "probabilities": {},
        "service_error": detail,
    }


def validate_output(data: dict, species_required: bool = True) -> None:
    try:
        valid = (
            0 <= int(data["health_percent"]) <= 100
            and isinstance(data["model_version"], str)
            and isinstance(data["probabilities"], dict)
        )
        if species_required:
            valid = (
                valid
                and isinstance(data["species_code"], str)
                and isinstance(data["ai_class_index"], int)
                and 0 <= float(data["species_confidence"]) <= 1
            )
    except (KeyError, TypeError, ValueError):
        valid = False
    if not valid:
        raise AIError("AI_INVALID_OUTPUT")