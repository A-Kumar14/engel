from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    app_name: str = "Engel Waitlist"
    api_prefix: str = "/api"
    # Point at the same database the v1 backend used so existing subscribers carry over.
    database_url: str = "sqlite:///./waitlist.db"

    resend_api_key: str = ""
    waitlist_from_email: str = "Engel <onboarding@resend.dev>"
    waitlist_reply_to: str = ""
    public_api_base_url: str = "http://127.0.0.1:8000"
    waitlist_success_url: str = "https://a-kumar14.github.io/engel/confirmed.html"
    cors_origins: str = "https://a-kumar14.github.io,http://127.0.0.1:8080,http://localhost:8080"

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )


settings = Settings()
