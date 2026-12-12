import httpx
import pytest

import ai_client
from config import settings

SERVICE_URL = "http://ai.test"

GOOD_PAYLOAD = {
    "species_code": "aloe",
    "ai_class_index": 0,
    "species_confidence": 0.94,
    "health_percent": 82,
    "health_status": "healthy",
    "model_version": "1.3.2-clip-direct",
    "probabilities": {"species": {"aloe": 0.94}},
}


@pytest.fixture
def photo(tmp_path):
    path = tmp_path / "plant.jpg"
    path.write_bytes(b"fake-image-bytes")
    return str(path)


def fake_response(status_code, payload=None, content=b""):
    request = httpx.Request("POST", SERVICE_URL + "/analyze")
    if payload is not None:
        return httpx.Response(status_code, json=payload, request=request)
    return httpx.Response(status_code, content=content, request=request)


def patch_post(monkeypatch, response=None, error=None):
    monkeypatch.setattr(settings, "ai_service_url", SERVICE_URL)
    calls = []

    def fake_post(url, **kwargs):
        calls.append((url, kwargs))
        if error is not None:
            raise error
        return response

    monkeypatch.setattr(ai_client.httpx, "post", fake_post)
    return calls


def error_code(photo, known_species_code=None):
    with pytest.raises(ai_client.AIError) as info:
        ai_client.analyze_photo(photo, known_species_code)
    return info.value.code


def test_success_returns_service_data(monkeypatch, photo):
    calls = patch_post(monkeypatch, response=fake_response(200, GOOD_PAYLOAD))
    result = ai_client.analyze_photo(photo)
    assert result["species_code"] == "aloe"
    assert result["model_version"] == "1.3.2-clip-direct"
    assert calls[0][0] == "http://ai.test/analyze"
    assert "known_species_id" not in calls[0][1]["data"]


def test_known_species_sends_service_index(monkeypatch, photo):
    calls = patch_post(monkeypatch, response=fake_response(200, GOOD_PAYLOAD))
    ai_client.analyze_photo(photo, "snake_plant")
    assert calls[0][1]["data"]["known_species_id"] == 3


def test_timeout_maps_to_ai_timeout(monkeypatch, photo):
    patch_post(monkeypatch, error=httpx.ReadTimeout("slow"))
    assert error_code(photo) == "AI_TIMEOUT"


def test_connection_error_maps_to_ai_unavailable(monkeypatch, photo):
    patch_post(monkeypatch, error=httpx.ConnectError("down"))
    assert error_code(photo) == "AI_UNAVAILABLE"


def test_server_error_maps_to_ai_unavailable(monkeypatch, photo):
    patch_post(monkeypatch, response=fake_response(500, {"detail": "boom"}))
    assert error_code(photo) == "AI_UNAVAILABLE"


def test_bad_image_maps_to_invalid_image(monkeypatch, photo):
    patch_post(monkeypatch, response=fake_response(400, {"detail": "Geçersiz görüntü dosyası"}))
    assert error_code(photo) == "INVALID_IMAGE"


def test_low_confidence_returns_unrecognized_result(monkeypatch, photo):
    payload = {
        "detail": {
            "error_code": "LOW_SPECIES_CONFIDENCE",
            "detected_species": "aloe",
            "species_confidence": 0.4812,
            "threshold": 0.6,
        }
    }
    patch_post(monkeypatch, response=fake_response(422, payload))
    result = ai_client.analyze_photo(photo)
    assert result["species_code"] is None
    assert result["species_confidence"] == 0.4812


def test_other_422_maps_to_invalid_output(monkeypatch, photo):
    patch_post(monkeypatch, response=fake_response(422, {"detail": [{"type": "missing"}]}))
    assert error_code(photo) == "AI_INVALID_OUTPUT"


def test_missing_field_maps_to_invalid_output(monkeypatch, photo):
    payload = {key: value for key, value in GOOD_PAYLOAD.items() if key != "health_percent"}
    patch_post(monkeypatch, response=fake_response(200, payload))
    assert error_code(photo) == "AI_INVALID_OUTPUT"


def test_not_json_maps_to_invalid_output(monkeypatch, photo):
    patch_post(monkeypatch, response=fake_response(200, content=b"not json"))
    assert error_code(photo) == "AI_INVALID_OUTPUT"


def test_mock_is_used_without_service_url(monkeypatch, photo):
    monkeypatch.setattr(settings, "ai_service_url", None)
    result = ai_client.analyze_photo(photo, "cactus")
    assert result["model_version"] == "mock-v0.1"
    assert result["species_code"] == "cactus"

def test_known_species_does_not_require_species_fields(monkeypatch, photo):
    payload = {
        "health_percent": 80,
        "model_version": "1.3.3-clip-direct",
        "probabilities": {},
    }
    patch_post(monkeypatch, response=fake_response(200, payload))
    result = ai_client.analyze_photo(photo, "aloe")
    assert result["health_percent"] == 80


def test_species_fields_required_without_known_species(monkeypatch, photo):
    payload = {
        "health_percent": 80,
        "model_version": "1.3.3-clip-direct",
        "probabilities": {},
    }
    patch_post(monkeypatch, response=fake_response(200, payload))
    assert error_code(photo) == "AI_INVALID_OUTPUT"