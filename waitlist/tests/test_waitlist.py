from datetime import timedelta
from unittest.mock import patch

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app import routes
from app.db import Base, WaitlistSubscriber, get_db, utcnow
from app.main import app


@pytest.fixture()
def session_factory():
    engine = create_engine("sqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(bind=engine)
    return sessionmaker(bind=engine)


@pytest.fixture()
def client(session_factory):
    def override_get_db():
        db = session_factory()
        try:
            yield db
        finally:
            db.close()

    routes._RATE.clear()
    app.dependency_overrides[get_db] = override_get_db
    with (
        patch.object(routes.settings, "resend_api_key", "re_test_key"),
        TestClient(app) as test_client,
    ):
        yield test_client
    app.dependency_overrides.clear()


def _subscriber(session_factory, email):
    db = session_factory()
    try:
        return db.query(WaitlistSubscriber).filter_by(email=email).first()
    finally:
        db.close()


def test_health(client):
    assert client.get("/api/health").json()["status"] == "ok"


@patch("app.routes.send_confirmation_email")
def test_subscribe_sends_confirmation(mock_send, client, session_factory):
    response = client.post("/api/waitlist/subscribe", json={"email": " User@Example.com "})
    assert response.status_code == 200
    assert response.json()["status"] == "confirmation_sent"
    assert mock_send.call_args[0][0] == "user@example.com"
    assert "/api/waitlist/confirm/" in mock_send.call_args[0][1]
    assert _subscriber(session_factory, "user@example.com").confirm_token


def test_subscribe_rejects_invalid_email(client):
    assert client.post("/api/waitlist/subscribe", json={"email": "not-an-email"}).status_code == 422


def test_subscribe_without_resend_key_is_unavailable(client):
    with patch.object(routes.settings, "resend_api_key", ""):
        response = client.post("/api/waitlist/subscribe", json={"email": "user@example.com"})
    assert response.status_code == 503


@patch("app.routes.send_confirmation_email", side_effect=RuntimeError("resend down"))
def test_send_failure_stores_nothing(_mock_send, client, session_factory):
    response = client.post("/api/waitlist/subscribe", json={"email": "fail@example.com"})
    assert response.status_code == 502
    assert _subscriber(session_factory, "fail@example.com") is None


@patch("app.routes.send_confirmation_email")
def test_resubscribe_rotates_token(_mock_send, client, session_factory):
    client.post("/api/waitlist/subscribe", json={"email": "again@example.com"})
    first = _subscriber(session_factory, "again@example.com").confirm_token
    client.post("/api/waitlist/subscribe", json={"email": "again@example.com"})
    assert _subscriber(session_factory, "again@example.com").confirm_token != first


@patch("app.routes.send_welcome_email")
@patch("app.routes.send_confirmation_email")
def test_confirm_redirects_and_welcomes(_mock_confirm, mock_welcome, client, session_factory):
    client.post("/api/waitlist/subscribe", json={"email": "confirm@example.com"})
    token = _subscriber(session_factory, "confirm@example.com").confirm_token

    response = client.get(f"/api/waitlist/confirm/{token}", follow_redirects=False)
    assert response.status_code == 302
    assert response.headers["location"].endswith("?confirmed=1")
    mock_welcome.assert_called_once_with("confirm@example.com")

    subscriber = _subscriber(session_factory, "confirm@example.com")
    assert subscriber.confirmed_at is not None
    assert subscriber.confirm_token is None


@patch("app.routes.send_welcome_email", side_effect=RuntimeError("resend down"))
@patch("app.routes.send_confirmation_email")
def test_confirm_survives_welcome_failure(_mock_confirm, _mock_welcome, client, session_factory):
    client.post("/api/waitlist/subscribe", json={"email": "pending@example.com"})
    token = _subscriber(session_factory, "pending@example.com").confirm_token
    response = client.get(f"/api/waitlist/confirm/{token}", follow_redirects=False)
    assert "welcome=pending" in response.headers["location"]
    assert _subscriber(session_factory, "pending@example.com").confirmed_at is not None


def test_confirm_unknown_token(client):
    response = client.get("/api/waitlist/confirm/nope", follow_redirects=False)
    assert "error=invalid" in response.headers["location"]


@patch("app.routes.send_confirmation_email")
def test_confirm_expired_link(_mock_send, client, session_factory):
    client.post("/api/waitlist/subscribe", json={"email": "old@example.com"})
    db = session_factory()
    subscriber = db.query(WaitlistSubscriber).filter_by(email="old@example.com").first()
    subscriber.confirmation_sent_at = utcnow() - timedelta(hours=49)
    token = subscriber.confirm_token
    db.commit()
    db.close()

    response = client.get(f"/api/waitlist/confirm/{token}", follow_redirects=False)
    assert "error=expired" in response.headers["location"]
    assert _subscriber(session_factory, "old@example.com").confirmed_at is None


@patch("app.routes.send_confirmation_email")
def test_already_confirmed(_mock_send, client, session_factory):
    client.post("/api/waitlist/subscribe", json={"email": "done@example.com"})
    db = session_factory()
    subscriber = db.query(WaitlistSubscriber).filter_by(email="done@example.com").first()
    subscriber.confirmed_at = utcnow()
    db.commit()
    db.close()

    response = client.post("/api/waitlist/subscribe", json={"email": "done@example.com"})
    assert response.json()["status"] == "already_confirmed"


@patch("app.routes.send_confirmation_email")
def test_rate_limit(_mock_send, client):
    for i in range(routes.RATE_MAX):
        assert client.post("/api/waitlist/subscribe", json={"email": f"r{i}@example.com"}).status_code == 200
    assert client.post("/api/waitlist/subscribe", json={"email": "over@example.com"}).status_code == 429


@patch("app.routes.send_confirmation_email")
def test_rate_limit_ignores_spoofed_forwarded_prefix(_mock_send, client):
    # A client can prepend fake addresses; only the proxy-appended last entry counts.
    for i in range(routes.RATE_MAX):
        headers = {"x-forwarded-for": f"10.0.0.{i}, 203.0.113.7"}
        client.post("/api/waitlist/subscribe", json={"email": f"s{i}@example.com"}, headers=headers)
    headers = {"x-forwarded-for": "10.9.9.9, 203.0.113.7"}
    response = client.post("/api/waitlist/subscribe", json={"email": "s-over@example.com"}, headers=headers)
    assert response.status_code == 429
