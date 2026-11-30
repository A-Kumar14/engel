# Dependencies

v2 is Apple-native. No third-party Swift packages. See `/docs/specs/v2/build-spec.md`.

## App (iOS 27+)
- `SwiftUI`: UI and navigation.
- `SwiftData`: main store synced through CloudKit's private database, plus a local-only store for embeddings and context.
- `AVFoundation`: audio capture for voice fragments.
- `Speech` (`SpeechAnalyzer`): on-device transcription. Replaces Groq Whisper in Phase 1.
- `NaturalLanguage` (`NLContextualEmbedding`): on-device fragment embeddings for detection. Phase 1.
- `CoreSpotlight`: fragment index for search and Ask your ledger. Phase 1.
- `FoundationModels`: on-device and Private Cloud Compute models. Phase 2.
- `AppIntents`, `WidgetKit`: capture surfaces. Phase 3 and 6.
- `HealthKit`, `JournalingSuggestions`: opt-in context. Phase 5.

## Waitlist service (`/waitlist`, Python 3.11+)
Source of truth is `waitlist/pyproject.toml`; `requirements.txt` mirrors runtime deps for Railway's Nixpacks build. `uv.lock` pins exact versions.
- `fastapi`, `uvicorn[standard]`: HTTP service.
- `sqlalchemy`, `psycopg2-binary`: shares the v1 Postgres table.
- `pydantic-settings`, `email-validator`: config and email validation.
- `httpx`: Resend API calls.
- Dev: `pytest`, `ruff`.

Setup: `cd waitlist && uv sync`, or `python -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt pytest ruff`.

## Removed in v2
- OpenAI, Anthropic, OpenRouter and Groq APIs, and the FastAPI journal backend (`/backend`, Phase 1).
- Twilio Verify. Auth stays out; CloudKit uses the user's iCloud account.

## Notes
- Prefer Apple-native frameworks before third-party packages.
- Add dependencies only after a spec exists in `docs/specs/v2/`.
- Record chosen versions and the reason for them when packages are introduced.
