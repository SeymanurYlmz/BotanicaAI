import uuid

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import delete

from database import SessionLocal
from main import app
from models import User
import pytest

from config import settings


@pytest.fixture(scope="session")
def client():
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture
def new_user(client):
    email = f"pytest_{uuid.uuid4().hex[:8]}@example.com"
    password = "Test12345"
    response = client.post(
        "/api/v1/auth/register",
        json={"full_name": "Test Kullanıcı", "email": email, "password": password},
    )
    data = response.json()
    return {
        "email": email,
        "password": password,
        "headers": {"Authorization": f"Bearer {data['access_token']}"},
        "refresh_token": data["refresh_token"],
    }


@pytest.fixture(scope="session", autouse=True)
def cleanup_test_users():
    yield
    db = SessionLocal()
    try:
        db.execute(delete(User).where(User.email.like("pytest_%@example.com")))
        db.commit()
    finally:
        db.close()




@pytest.fixture(autouse=True)
def use_mock_ai(monkeypatch):
    monkeypatch.setattr(settings, "ai_service_url", None)