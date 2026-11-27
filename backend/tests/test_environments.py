def test_latest_environment_returns_404_when_empty(client, new_user):
    response = client.get("/api/v1/environments/latest", headers=new_user["headers"])
    assert response.status_code == 404
    assert response.json()["error"]["code"] == "NOT_FOUND"


def test_create_environment_and_get_latest(client, new_user):
    created = client.post(
        "/api/v1/environments",
        json={"temperature_c": 22, "humidity_pct": 40},
        headers=new_user["headers"],
    )
    assert created.status_code == 201
    latest = client.get("/api/v1/environments/latest", headers=new_user["headers"])
    assert latest.status_code == 200
    assert latest.json()["id"] == created.json()["id"]


def test_environment_out_of_range_returns_400(client, new_user):
    response = client.post(
        "/api/v1/environments",
        json={"temperature_c": 99, "humidity_pct": 40},
        headers=new_user["headers"],
    )
    assert response.status_code == 400
    assert response.json()["error"]["code"] == "VALIDATION_ERROR"