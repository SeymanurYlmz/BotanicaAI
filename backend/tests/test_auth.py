def test_register_returns_token(new_user):
    assert new_user["headers"]["Authorization"].startswith("Bearer ")


def test_duplicate_email_returns_409(client, new_user):
    response = client.post(
        "/api/v1/auth/register",
        json={"full_name": "Test", "email": new_user["email"], "password": "Test12345"},
    )
    assert response.status_code == 409
    assert response.json()["error"]["code"] == "EMAIL_ALREADY_EXISTS"


def test_login_with_wrong_password_returns_401(client, new_user):
    response = client.post(
        "/api/v1/auth/login",
        json={"email": new_user["email"], "password": "YanlisSifre1"},
    )
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "INVALID_CREDENTIALS"


def test_me_returns_current_user(client, new_user):
    response = client.get("/api/v1/me", headers=new_user["headers"])
    assert response.status_code == 200
    assert response.json()["email"] == new_user["email"]

def test_refresh_rotates_token(client, new_user):
    first = client.post("/api/v1/auth/refresh", json={"refresh_token": new_user["refresh_token"]})
    assert first.status_code == 200
    assert first.json()["refresh_token"] != new_user["refresh_token"]
    reused = client.post("/api/v1/auth/refresh", json={"refresh_token": new_user["refresh_token"]})
    assert reused.status_code == 401
    assert reused.json()["error"]["code"] == "TOKEN_EXPIRED"


def test_me_without_token_returns_401(client):
    response = client.get("/api/v1/me")
    assert response.status_code == 401


def test_register_missing_field_returns_400(client):
    response = client.post("/api/v1/auth/register", json={"full_name": "Test", "email": "eksik@example.com"})
    assert response.status_code == 400
    assert response.json()["error"]["code"] == "VALIDATION_ERROR"