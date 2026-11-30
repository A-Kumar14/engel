from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.db import Base, engine
from app.routes import router

# No-op when the table already exists (shared v1 database).
Base.metadata.create_all(bind=engine)

app = FastAPI(title=settings.app_name, version="0.1.0", summary="Waitlist signup for the Engel landing page.")

app.add_middleware(
    CORSMiddleware,
    allow_origins=[o.strip() for o in settings.cors_origins.split(",") if o.strip()],
    allow_credentials=False,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Content-Type"],
)

app.include_router(router)
