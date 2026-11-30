import io
import uuid
from datetime import datetime, timedelta, timezone

from PIL import Image


def make_image():
    buffer = io.BytesIO()
    Image.new("RGB", (32, 32), "green").save(buffer, format="PNG")
    return buffer.getvalue()


def new_analysis(client, headers):
    response = client.post(
        "/api/v1/analyses",
        files={"photo": ("test.png", make_image(), "image/png")},
        headers=headers,
    )
    return response.json()["id"]


def create_plant(client, headers, nickname="Deneme Bitkisi"):
    analysis_id = new_analysis(client, headers)
    return client.post(
        "/api/v1/plants",
        json={"analysis_id": analysis_id, "nickname": nickname},
        headers=headers,
    )


def other_headers(client):
    data = client.post(
        "/api/v1/auth/register",
        json={
            "full_name": "Diğer",
            "email": f"pytest_{uuid.uuid4().hex[:8]}@example.com",
            "password": "Test12345",
        },
    ).json()
    return {"Authorization": f"Bearer {data['access_token']}"}


def test_create_plant_returns_201_with_watering_date(client, new_user):
    response = create_plant(client, new_user["headers"])
    assert response.status_code == 201
    body = response.json()
    assert body["nickname"] == "Deneme Bitkisi"
    assert body["next_watering_date"] is not None
    assert body["days_until_watering"] >= 1


def test_same_analysis_cannot_be_added_twice(client, new_user):
    analysis_id = new_analysis(client, new_user["headers"])
    first = client.post("/api/v1/plants", json={"analysis_id": analysis_id}, headers=new_user["headers"])
    second = client.post("/api/v1/plants", json={"analysis_id": analysis_id}, headers=new_user["headers"])
    assert first.status_code == 201
    assert second.status_code == 400


def test_unknown_analysis_returns_404(client, new_user):
    response = client.post("/api/v1/plants", json={"analysis_id": 999999999}, headers=new_user["headers"])
    assert response.status_code == 404


def test_other_users_plant_returns_404(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    response = client.get(f"/api/v1/plants/{plant_id}", headers=other_headers(client))
    assert response.status_code == 404


def test_list_and_search(client, new_user):
    create_plant(client, new_user["headers"], nickname="Salon Dostu")
    found = client.get("/api/v1/plants?search=salon", headers=new_user["headers"])
    assert found.status_code == 200
    assert found.json()["total"] == 1
    missing = client.get("/api/v1/plants?search=xyzxyz", headers=new_user["headers"])
    assert missing.json()["total"] == 0


def test_detail_has_reminders_and_history(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    response = client.get(f"/api/v1/plants/{plant_id}", headers=new_user["headers"])
    assert response.status_code == 200
    body = response.json()
    assert len(body["reminders"]) == 1
    assert len(body["analysis_history"]) == 1
    assert body["latest_analysis"]["status"] == "completed"


def test_patch_nickname_and_notes(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    response = client.patch(
        f"/api/v1/plants/{plant_id}",
        json={"nickname": "Yeni Ad", "notes": "Pencere kenarında"},
        headers=new_user["headers"],
    )
    assert response.status_code == 200
    assert response.json()["nickname"] == "Yeni Ad"


def test_patch_unknown_species_returns_404(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    response = client.patch(
        f"/api/v1/plants/{plant_id}",
        json={"species_id": 999999999},
        headers=new_user["headers"],
    )
    assert response.status_code == 404


def test_delete_plant_hides_it(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    deleted = client.delete(f"/api/v1/plants/{plant_id}", headers=new_user["headers"])
    assert deleted.status_code == 204
    assert client.get(f"/api/v1/plants/{plant_id}", headers=new_user["headers"]).status_code == 404
    assert client.get("/api/v1/plants", headers=new_user["headers"]).json()["total"] == 0


def test_care_log_sets_next_due_date(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    detail = client.get(f"/api/v1/plants/{plant_id}", headers=new_user["headers"]).json()
    interval = detail["reminders"][0]["interval_days"]
    response = client.post(
        f"/api/v1/plants/{plant_id}/care-logs",
        json={"care_type": "watering"},
        headers=new_user["headers"],
    )
    assert response.status_code == 201
    expected = datetime.now(timezone.utc).date() + timedelta(days=interval)
    assert response.json()["next_due_date"] == expected.isoformat()


def test_calendar_returns_logs(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    client.post(
        f"/api/v1/plants/{plant_id}/care-logs",
        json={"care_type": "watering", "note": "Çok susamış"},
        headers=new_user["headers"],
    )
    month = datetime.now(timezone.utc).strftime("%Y-%m")
    response = client.get(f"/api/v1/plants/{plant_id}/calendar?month={month}", headers=new_user["headers"])
    assert response.status_code == 200
    assert len(response.json()["logs"]) == 1
    assert "upcoming" in response.json()


def test_calendar_invalid_month_returns_400(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    response = client.get(f"/api/v1/plants/{plant_id}/calendar?month=abc", headers=new_user["headers"])
    assert response.status_code == 400


def test_reminder_update(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    detail = client.get(f"/api/v1/plants/{plant_id}", headers=new_user["headers"]).json()
    reminder_id = detail["reminders"][0]["id"]
    changed = client.patch(
        f"/api/v1/reminders/{reminder_id}",
        json={"interval_days": 3},
        headers=new_user["headers"],
    )
    assert changed.status_code == 200
    assert changed.json()["interval_days"] == 3
    off = client.patch(
        f"/api/v1/reminders/{reminder_id}",
        json={"is_active": False},
        headers=new_user["headers"],
    )
    assert off.json()["is_active"] is False
    assert client.patch(
        f"/api/v1/reminders/{reminder_id}",
        json={"is_active": True},
        headers=other_headers(client),
    ).status_code == 404
    assert client.patch(
        "/api/v1/reminders/999999999",
        json={"is_active": True},
        headers=new_user["headers"],
    ).status_code == 404

def test_reanalysis_with_plant_id_adds_history(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    response = client.post(
        "/api/v1/analyses",
        files={"photo": ("test.png", make_image(), "image/png")},
        data={"plant_id": str(plant_id)},
        headers=new_user["headers"],
    )
    assert response.status_code == 202
    detail = client.get(f"/api/v1/plants/{plant_id}", headers=new_user["headers"]).json()
    assert len(detail["analysis_history"]) == 2
    if detail["species_id"] is not None:
        assert detail["latest_analysis"]["species_id"] == detail["species_id"]


def test_analysis_with_other_users_plant_returns_404(client, new_user):
    plant_id = create_plant(client, new_user["headers"]).json()["id"]
    response = client.post(
        "/api/v1/analyses",
        files={"photo": ("test.png", make_image(), "image/png")},
        data={"plant_id": str(plant_id)},
        headers=other_headers(client),
    )
    assert response.status_code == 404