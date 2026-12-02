import io
import uuid

from PIL import Image

from config import settings


def make_image():
    buffer = io.BytesIO()
    Image.new("RGB", (32, 32), "green").save(buffer, format="PNG")
    return buffer.getvalue()


def upload(client, headers):
    return client.post(
        "/api/v1/analyses",
        files={"photo": ("test.png", make_image(), "image/png")},
        headers=headers,
    )


def test_create_analysis_returns_202_and_completes(client, new_user):
    response = upload(client, new_user["headers"])
    assert response.status_code == 202
    assert response.json()["status"] == "pending"
    detail = client.get(f"/api/v1/analyses/{response.json()['id']}", headers=new_user["headers"])
    assert detail.status_code == 200
    assert detail.json()["status"] == "completed"


def test_unsupported_file_type_returns_422(client, new_user):
    response = client.post(
        "/api/v1/analyses",
        files={"photo": ("a.txt", b"merhaba", "text/plain")},
        headers=new_user["headers"],
    )
    assert response.status_code == 422
    assert response.json()["error"]["code"] == "UNSUPPORTED_FILE_TYPE"


def test_unknown_environment_returns_404(client, new_user):
    response = client.post(
        "/api/v1/analyses",
        files={"photo": ("test.png", make_image(), "image/png")},
        data={"environment_id": "999999999"},
        headers=new_user["headers"],
    )
    assert response.status_code == 404


def test_other_users_analysis_returns_404(client, new_user):
    created = upload(client, new_user["headers"])
    other = client.post(
        "/api/v1/auth/register",
        json={
            "full_name": "Diğer",
            "email": f"pytest_{uuid.uuid4().hex[:8]}@example.com",
            "password": "Test12345",
        },
    ).json()
    other_headers = {"Authorization": f"Bearer {other['access_token']}"}
    response = client.get(f"/api/v1/analyses/{created.json()['id']}", headers=other_headers)
    assert response.status_code == 404


def test_list_returns_own_analyses(client, new_user):
    upload(client, new_user["headers"])
    response = client.get("/api/v1/analyses", headers=new_user["headers"])
    assert response.status_code == 200
    assert response.json()["total"] == 1
    assert len(response.json()["items"]) == 1


def test_daily_limit_returns_429(client, new_user, monkeypatch):
    monkeypatch.setattr(settings, "daily_analysis_limit", 1)
    assert upload(client, new_user["headers"]).status_code == 202
    second = upload(client, new_user["headers"])
    assert second.status_code == 429
    assert second.json()["error"]["code"] == "ANALYSIS_LIMIT_REACHED"