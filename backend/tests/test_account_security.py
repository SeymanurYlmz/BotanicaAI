import io
import re
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path

from PIL import Image

from config import settings
from database import SessionLocal
from models import PasswordResetToken
from security import hash_token


def make_image():
    buffer = io.BytesIO()
    Image.new("RGB", (32, 32), "green").save(buffer, format="PNG")
    return buffer.getvalue()


def login(client, email, password):
    return client.post("/api/v1/auth/login", json={"email": email, "password": password})


def test_change_password_success(client, new_user):
    response = client.post(
        "/api/v1/me/change-password",
        json={"current_password": new_user["password"], "new_password": "YeniSifre123"},
        headers=new_user["headers"],
    )
    assert response.status_code == 204
    assert login(client, new_user["email"], "YeniSifre123").status_code == 200
    assert login(client, new_user["email"], new_user["password"]).status_code == 401


def test_change_password_wrong_current_returns_400(client, new_user):
    response = client.post(
        "/api/v1/me/change-password",
        json={"current_password": "Yanlis12345", "new_password": "YeniSifre123"},
        headers=new_user["headers"],
    )
    assert response.status_code == 400
    assert response.json()["error"]["code"] == "VALIDATION_ERROR"


def test_change_password_short_new_password_returns_400(client, new_user):
    response = client.post(
        "/api/v1/me/change-password",
        json={"current_password": new_user["password"], "new_password": "kisa"},
        headers=new_user["headers"],
    )
    assert response.status_code == 400


def test_device_token_saved_twice_and_invalid_platform(client, new_user):
    first = client.post(
        "/api/v1/me/device-tokens",
        json={"push_token": "pytest-token-1", "platform": "android"},
        headers=new_user["headers"],
    )
    second = client.post(
        "/api/v1/me/device-tokens",
        json={"push_token": "pytest-token-1", "platform": "ios"},
        headers=new_user["headers"],
    )
    invalid = client.post(
        "/api/v1/me/device-tokens",
        json={"push_token": "pytest-token-2", "platform": "windows"},
        headers=new_user["headers"],
    )
    assert first.status_code == 204
    assert second.status_code == 204
    assert invalid.status_code == 400


def test_delete_account_removes_user_and_photos(client, new_user):
    created = client.post(
        "/api/v1/analyses",
        files={"photo": ("test.png", make_image(), "image/png")},
        headers=new_user["headers"],
    )
    assert created.status_code == 202
    detail = client.get(f"/api/v1/analyses/{created.json()['id']}", headers=new_user["headers"]).json()
    photo_path = Path(settings.upload_dir) / Path(detail["photo_url"]).name
    assert photo_path.exists()
    deleted = client.delete("/api/v1/me", headers=new_user["headers"])
    assert deleted.status_code == 204
    assert not photo_path.exists()
    assert client.get("/api/v1/me", headers=new_user["headers"]).status_code == 401
    assert login(client, new_user["email"], new_user["password"]).status_code == 401


def test_forgot_password_always_returns_204(client, new_user):
    known = client.post("/api/v1/auth/forgot-password", json={"email": new_user["email"]})
    unknown = client.post("/api/v1/auth/forgot-password", json={"email": "yok_olan@example.com"})
    assert known.status_code == 204
    assert unknown.status_code == 204


def test_reset_password_flow(client, new_user, capsys):
    client.post("/api/v1/auth/forgot-password", json={"email": new_user["email"]})
    output = capsys.readouterr().out
    token = re.search(r"SIFIRLAMA TOKEN \(.*\): (\S+)", output).group(1)
    response = client.post(
        "/api/v1/auth/reset-password",
        json={"token": token, "new_password": "YeniSifre123"},
    )
    assert response.status_code == 204
    assert login(client, new_user["email"], "YeniSifre123").status_code == 200
    reused = client.post(
        "/api/v1/auth/reset-password",
        json={"token": token, "new_password": "BaskaSifre123"},
    )
    assert reused.status_code == 400
    refreshed = client.post("/api/v1/auth/refresh", json={"refresh_token": new_user["refresh_token"]})
    assert refreshed.status_code == 401


def test_reset_with_invalid_token_returns_400(client):
    response = client.post(
        "/api/v1/auth/reset-password",
        json={"token": "yok-boyle-bir-token", "new_password": "YeniSifre123"},
    )
    assert response.status_code == 400
    assert response.json()["error"]["code"] == "VALIDATION_ERROR"


def test_reset_with_expired_token_returns_400(client, new_user):
    user_id = client.get("/api/v1/me", headers=new_user["headers"]).json()["id"]
    token = f"expired-{uuid.uuid4().hex}"
    db = SessionLocal()
    db.add(
        PasswordResetToken(
            user_id=user_id,
            token_hash=hash_token(token),
            expires_at=datetime.now(timezone.utc) - timedelta(minutes=1),
        )
    )
    db.commit()
    db.close()
    response = client.post(
        "/api/v1/auth/reset-password",
        json={"token": token, "new_password": "YeniSifre123"},
    )
    assert response.status_code == 400