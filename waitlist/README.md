# Waitlist

The landing page's email signup, split out of the v1 `backend/` so the journal backend can be deleted in v2 Phase 1. It lives until Phase 6, when a public TestFlight link replaces it.

Routes, all under `/api`:

| Method | Path | Does |
| --- | --- | --- |
| GET | `/health` | Railway health check |
| POST | `/waitlist/subscribe` | Stores the email and sends a confirmation link through Resend |
| GET | `/waitlist/confirm/{token}` | Confirms, sends the welcome email, redirects to `WAITLIST_SUCCESS_URL` |

## Run locally

```bash
cd waitlist
uv sync
cp .env.example .env   # fill in RESEND_API_KEY
uv run uvicorn app.main:app --reload --port 8000
```

Without uv: `python -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt pytest ruff`.

## Check

```bash
uv run pytest
uv run ruff check . && uv run ruff format --check .
```

## Deploy

1. Create a Railway service with root directory `waitlist/`. `railway.toml` sets the start command and health check.
2. Set the env vars from `.env.example`. Set `DATABASE_URL` to the v1 backend's database so existing subscribers carry over; the table schema is identical.
3. Point the landing page form at `https://<service>/api/waitlist/subscribe`, and add the page's origin to `CORS_ORIGINS`.
4. Gate: a test signup from the live landing page receives its confirmation email from this service.
