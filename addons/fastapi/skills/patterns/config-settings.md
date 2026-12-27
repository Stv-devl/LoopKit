# Configuration & settings — Patterns

One `Settings` class, loaded once, validated at import. The rule that carries
the whole file: **a secret has no default, and a dangerous flag defaults to
safe.** Everything below is that sentence applied.

## The shape (`core/config.py`)

```python
# app/core/config.py
from pathlib import Path
from typing import Literal

from pydantic import SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",              # dev convenience; real envs use real env vars
        env_file_encoding="utf-8",
        env_ignore_empty=True,        # a blank variable is a missing one
        hide_input_in_errors=True,    # a refused secret is not printed at startup
        extra="forbid",               # a typo'd variable fails loudly instead of being ignored
    )

    # ── Environment ──────────────────────────────────────────────
    environment: Literal["local", "staging", "production"] = "production"

    # ── Required: no default, the app refuses to boot without them ──
    database_url: SecretStr
    jwt_secret_key: SecretStr
    llm_api_key: SecretStr

    # ── Optional: a default is fine because a wrong value is visible ──
    jwt_algorithm: str = "HS256"
    jwt_access_token_expire_minutes: int = 30
    jwt_refresh_token_expire_days: int = 7
    vector_url: str = "http://localhost:6333"
    upload_dir: Path = Path("uploads")
    cors_origins: list[str] = []

    @field_validator("jwt_secret_key")
    @classmethod
    def secret_must_be_real(cls, v: SecretStr) -> SecretStr:
        value = v.get_secret_value()
        if (
            len(value) < 32
            or "change" in value.lower()
            or "#" in value                       # a comment read as the value
            or any(c.isspace() for c in value)
        ):
            raise ValueError(
                "jwt_secret_key must be a real secret: 32+ characters, no space, no '#'"
            )
        return v

    @model_validator(mode="after")
    def production_is_locked_down(self) -> "Settings":
        open_cors = not self.cors_origins or "*" in self.cors_origins
        if self.environment == "production" and open_cors:
            raise ValueError("cors_origins must be an explicit list in production")
        return self


settings = Settings()   # import-time: a bad config kills the process here
```

For mypy, `Settings()` with no argument needs the pydantic plugin:

```toml
# pyproject.toml
[tool.mypy]
plugins = ["pydantic.mypy"]
```

## Why "no default" is the point

```python
jwt_secret_key: str = "change-me-in-production-min-32-chars"   # ❌
```

That line does not protect anything — it guarantees the app **starts** with a
secret that is published in the repository. Every token it signs is forgeable by
anyone who has read the source. And because it boots, nothing tells you.

A required field turns the same mistake into a `ValidationError` at startup,
with the variable name in the message. Loud, immediate, and impossible to ship
past a health check.

Same class of bug, more expensive version:

```python
dev_mode: bool = True                                          # ❌
```

Anything gated on that flag — an auth bypass, a seeded admin account, verbose
errors, a mock provider — is **on by default**. One missing environment variable
in one deploy and the API is open, silently. If a flag disables a safety, its
default is the safe value and the dev environment opts in. Better still: derive
it, never store it — `settings.environment == "local"`, no boolean of its own.

And a bypass that lives inside `get_current_user` should not exist at all,
whatever gates it (see `fastapi-auth.md`).

## Secrets never leak by accident

- `SecretStr` — its `repr` is `**********`, so a settings dump, an exception
  context or a Sentry breadcrumb does not print it. `.get_secret_value()` at the
  point of use, nowhere else
- Never `logger.info(settings)`, never a `/debug/config` route, never a settings
  object in an error response
- `.env` stays git-ignored; `.env.example` lists **names only** and is committed
- Agents do not read `.env` — the kit's `protect-files.sh` blocks it, and the
  answer to "what is in the env" is `.env.example`

## Access

```python
from app.core.config import settings
```

A module-level singleton is enough, and it makes the failure happen at import.
If you need to swap it in tests, wrap it instead:

```python
@lru_cache
def get_settings() -> Settings:
    return Settings()
```

and depend on `Annotated[Settings, Depends(get_settings)]` in routes. Pick one
of the two and keep it — half the codebase importing the singleton while the
other half injects it is how a test overrides nothing.

Never read `os.environ` outside this file. One place knows what the environment
contains; everywhere else reads a typed attribute.

## Startup checks

`lifespan` is where configuration meets reality:

```python
# app/main.py
from collections.abc import AsyncGenerator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from sqlalchemy import text

from app.core.database import engine
from app.core.vector import ensure_collection
from app.services.ingestion.parse_pool import shutdown_parse_pool


@asynccontextmanager
async def lifespan(_app: FastAPI) -> AsyncGenerator[None, None]:
    async with engine.connect() as conn:
        await conn.execute(text("SELECT 1"))       # DB reachable
    await ensure_collection()                       # vector store reachable
    yield
    shutdown_parse_pool()                           # only for projects that ingest files
    await engine.dispose()


app = FastAPI(lifespan=lifespan, max_body_size=1024 * 1024)   # 1 MB per request body
```

`max_body_size` answers 413 past the limit. Keep it small: a route that takes files raises its
own (`patterns/file-upload.md`).

Without a vector store or file ingestion, drop those imports and calls. Fail here rather than on the first user request. A container that will not start
is an obvious incident; a container that starts and 500s on one endpoint is a
three-hour investigation.

Do **not** seed data in `lifespan` conditionally on an environment flag. Seeding
belongs in a script you run on purpose (`scripts/seed_dev.py`), so the code path
cannot fire in an environment you did not intend.

## `.env.example`

Every variable, no values, grouped like the class, with the required ones marked:

```bash
# Required — the app will not start without these
DATABASE_URL=
# 32+ characters: openssl rand -hex 32
JWT_SECRET_KEY=
LLM_API_KEY=

# Optional — defaults in core/config.py
ENVIRONMENT=local
CORS_ORIGINS=["http://localhost:5173"]
UPLOAD_DIR=uploads
```

It is the only configuration documentation anyone reads. A variable added to
`Settings` and not added here is a variable the next deploy forgets.

**A comment goes on its own line, never after a key.** python-dotenv before
1.2.4 reads `KEY=   # comment` with the comment as the value; 1.2.4 reads an
empty string, and pydantic-settings still allows the older ones.

## Testing

Test the class, `Settings(_env_file=None)`, never the imported instance:
`settings = Settings()` runs at import, so a `monkeypatch.setenv` arrives after
that object was built. `_env_file=None` keeps your own `.env` out of the test.

```python
# tests/core/test_config.py
import pytest
from pydantic import ValidationError

from app.core.config import Settings


@pytest.fixture(autouse=True)
def valid_env(monkeypatch: pytest.MonkeyPatch) -> None:
    """A valid configuration; each test breaks one thing."""
    monkeypatch.setenv("DATABASE_URL", "postgresql+asyncpg://app:app@localhost/app")
    monkeypatch.setenv("JWT_SECRET_KEY", "k" * 40)
    monkeypatch.setenv("LLM_API_KEY", "test-key")
    monkeypatch.setenv("ENVIRONMENT", "local")
    monkeypatch.delenv("CORS_ORIGINS", raising=False)


def test_valid_configuration_is_accepted() -> None:
    assert Settings(_env_file=None).environment == "local"


@pytest.mark.parametrize(
    "secret",
    [
        "k" * 31,                        # too short
        "change-me-" + "k" * 30,         # placeholder
        "#" + "k" * 40,                  # a comment read as the value
        "k" * 20 + " " + "k" * 20,       # whitespace
    ],
)
def test_weak_secret_is_rejected(monkeypatch: pytest.MonkeyPatch, secret: str) -> None:
    monkeypatch.setenv("JWT_SECRET_KEY", secret)
    with pytest.raises(ValidationError, match="jwt_secret_key must be a real secret"):
        Settings(_env_file=None)


def test_refused_secret_is_not_printed(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("JWT_SECRET_KEY", "hunter2")
    with pytest.raises(ValidationError, match="jwt_secret_key must be a real secret") as error:
        Settings(_env_file=None)
    assert "hunter2" not in str(error.value)


def test_blank_required_variable_is_missing(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("LLM_API_KEY", "")
    with pytest.raises(ValidationError, match="Field required"):
        Settings(_env_file=None)


def test_production_requires_explicit_cors(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("ENVIRONMENT", "production")
    monkeypatch.setenv("CORS_ORIGINS", '["*"]')
    with pytest.raises(ValidationError, match="cors_origins must be an explicit list"):
        Settings(_env_file=None)
```

These tests are the ones that keep the file honest: each breaks one thing and
matches its guard's message, so it cannot pass because something else failed.
