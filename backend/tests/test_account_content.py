import uuid

import pytest

from database import SessionLocal
from models import PlantFact


def register(client):
    email = f"pytest_{uuid.uuid4().hex[:10]}@example.com"
    response = client.post(
        "/api/v1/auth/register",
        json={"full_name": "Test Kullanici", "email": email, "password": "Test12345"},
    )
    assert response.status_code == 201
    body = response.json()
    headers = {"Authorization": f"Bearer {body['access_token']}"}
    return headers, body


@pytest.fixture
def fact_id():
    db = SessionLocal()
    row = PlantFact(title="Pytest bilgisi", content="Test içeriği", category="test", language="tr")
    db.add(row)
    db.commit()
    db.refresh(row)
    created_id = row.id
    db.close()
    yield created_id
    db = SessionLocal()
    row = db.get(PlantFact, created_id)
    if row is not None:
        db.delete(row)
        db.commit()
    db.close()


def test_species_lists_supported_species(client):
    headers, _ = register(client)
    response = client.get("/api/v1/species", headers=headers)
    assert response.status_code == 200
    items = response.json()["items"]
    assert len(items) >= 1
    assert "code" in items[0]
    assert "name_tr" in items[0]


def test_species_requires_token(client):
    response = client.get("/api/v1/species")
    assert response.status_code == 401


def test_fact_by_id(client, fact_id):
    headers, _ = register(client)
    response = client.get(f"/api/v1/facts/{fact_id}", headers=headers)
    assert response.status_code == 200
    assert response.json()["title"] == "Pytest bilgisi"


def test_unknown_fact_returns_404(client):
    headers, _ = register(client)
    response = client.get("/api/v1/facts/999999999", headers=headers)
    assert response.status_code == 404
    assert response.json()["error"]["code"] == "NOT_FOUND"


def test_today_fact_is_stable(client, fact_id):
    headers, _ = register(client)
    first = client.get("/api/v1/facts/today", headers=headers)
    second = client.get("/api/v1/facts/today", headers=headers)
    assert first.status_code == 200
    assert "title" in first.json()
    assert first.json() == second.json()


def test_settings_defaults(client):
    headers, _ = register(client)
    response = client.get("/api/v1/me/settings", headers=headers)
    assert response.status_code == 200
    body = response.json()
    assert body["watering_notif_enabled"] is True
    assert body["daily_fact_enabled"] is True
    assert body["reminder_time"] == "09:00"
    assert body["timezone"] == "Europe/Istanbul"


def test_settings_update_persists(client):
    headers, _ = register(client)
    response = client.patch(
        "/api/v1/me/settings",
        json={"reminder_time": "18:30", "daily_fact_enabled": False},
        headers=headers,
    )
    assert response.status_code == 200
    assert response.json()["reminder_time"] == "18:30"
    saved = client.get("/api/v1/me/settings", headers=headers).json()
    assert saved["reminder_time"] == "18:30"
    assert saved["daily_fact_enabled"] is False
    assert saved["watering_notif_enabled"] is True


def test_settings_invalid_time_returns_400(client):
    headers, _ = register(client)
    response = client.patch("/api/v1/me/settings", json={"reminder_time": "25:99"}, headers=headers)
    assert response.status_code == 400
    assert response.json()["error"]["code"] == "VALIDATION_ERROR"


def test_update_profile(client):
    headers, _ = register(client)
    response = client.patch("/api/v1/me", json={"full_name": "Yeni Ad"}, headers=headers)
    assert response.status_code == 200
    assert response.json()["full_name"] == "Yeni Ad"
    assert client.get("/api/v1/me", headers=headers).json()["full_name"] == "Yeni Ad"


def test_empty_full_name_returns_400(client):
    headers, _ = register(client)
    response = client.patch("/api/v1/me", json={"full_name": ""}, headers=headers)
    assert response.status_code == 400
    assert response.json()["error"]["code"] == "VALIDATION_ERROR"


def test_logout_revokes_given_refresh_token(client):
    headers, body = register(client)
    refresh_token = body["refresh_token"]
    response = client.post("/api/v1/auth/logout", json={"refresh_token": refresh_token}, headers=headers)
    assert response.status_code == 204
    refreshed = client.post("/api/v1/auth/refresh", json={"refresh_token": refresh_token})
    assert refreshed.status_code == 401
    assert refreshed.json()["error"]["code"] == "TOKEN_EXPIRED"


def test_logout_without_body_revokes_all_sessions(client):
    headers, body = register(client)
    response = client.post("/api/v1/auth/logout", headers=headers)
    assert response.status_code == 204
    refreshed = client.post("/api/v1/auth/refresh", json={"refresh_token": body["refresh_token"]})
    assert refreshed.status_code == 401