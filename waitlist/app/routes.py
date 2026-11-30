from __future__ import annotations

import logging
import secrets
import time
from collections import defaultdict
from datetime import timedelta

from fastapi import APIRouter, Depends, HTTPException, Request, status
from fastapi.responses import RedirectResponse
from pydantic import BaseModel, EmailStr
from sqlalchemy.orm import Session

from app.config import settings
from app.db import WaitlistSubscriber, get_db, utcnow
from app.mailer import send_confirmation_email, send_welcome_email

logger = logging.getLogger(__name__)

router = APIRouter(prefix=settings.api_prefix)

# Simple in-memory rate limit: IP -> request timestamps. Resets on restart, fine for one instance.
_RATE: dict[str, list[float]] = defaultdict(list)
RATE_WINDOW_SEC = 3600
RATE_MAX = 8
CONFIRM_LINK_TTL = timedelta(hours=48)


class SubscribeRequest(BaseModel):
    email: EmailStr


class SubscribeResponse(BaseModel):
    status: str
    message: str


def _client_ip(request: Request) -> str:
    # The platform proxy appends the real client address last; earlier entries are client-supplied.
    forwarded = request.headers.get("x-forwarded-for")
    if forwarded:
        return forwarded.split(",")[-1].strip()
    if request.client:
        return request.client.host
    return "unknown"


def _check_rate_limit(request: Request) -> None:
    ip = _client_ip(request)
    now = time.time()
    _RATE[ip] = [t for t in _RATE[ip] if t > now - RATE_WINDOW_SEC]
    if len(_RATE[ip]) >= RATE_MAX:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Too many requests. Try again later.",
        )
    _RATE[ip].append(now)


def _confirm_url(token: str) -> str:
    base = settings.public_api_base_url.rstrip("/")
    return f"{base}{settings.api_prefix}/waitlist/confirm/{token}"


def _redirect(query: str) -> RedirectResponse:
    return RedirectResponse(url=f"{settings.waitlist_success_url}?{query}", status_code=status.HTTP_302_FOUND)


@router.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok", "app": settings.app_name}


@router.post("/waitlist/subscribe", response_model=SubscribeResponse)
def subscribe(payload: SubscribeRequest, request: Request, db: Session = Depends(get_db)) -> SubscribeResponse:
    if not settings.resend_api_key:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Waitlist email is not configured yet.",
        )

    _check_rate_limit(request)
    email = payload.email.strip().lower()
    existing = db.query(WaitlistSubscriber).filter(WaitlistSubscriber.email == email).first()

    if existing and existing.confirmed_at is not None:
        return SubscribeResponse(status="already_confirmed", message="You're already on the list.")

    token = secrets.token_urlsafe(32)
    now = utcnow()
    if existing:
        existing.confirm_token = token
        existing.confirmation_sent_at = now
    else:
        db.add(WaitlistSubscriber(email=email, confirm_token=token, confirmation_sent_at=now))

    try:
        send_confirmation_email(email, _confirm_url(token))
    except Exception:
        logger.exception("Failed to send confirmation email")
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_502_BAD_GATEWAY,
            detail="Could not send confirmation email. Try again in a few minutes.",
        ) from None

    db.commit()
    return SubscribeResponse(status="confirmation_sent", message="Check your inbox to confirm your email.")


@router.get("/waitlist/confirm/{token}")
def confirm(token: str, db: Session = Depends(get_db)) -> RedirectResponse:
    subscriber = db.query(WaitlistSubscriber).filter(WaitlistSubscriber.confirm_token == token).first()
    if subscriber is None:
        return _redirect("error=invalid")

    if subscriber.confirmation_sent_at is not None and utcnow() - subscriber.confirmation_sent_at > CONFIRM_LINK_TTL:
        return _redirect("error=expired")

    if subscriber.confirmed_at is not None:
        return _redirect("confirmed=1")

    subscriber.confirmed_at = utcnow()
    subscriber.confirm_token = None
    db.commit()

    try:
        send_welcome_email(subscriber.email)
    except Exception:
        # Confirmation still counts; the user is on the list.
        logger.exception("Failed to send welcome email")
        return _redirect("confirmed=1&welcome=pending")

    return _redirect("confirmed=1")
