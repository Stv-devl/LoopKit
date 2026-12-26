# FastAPI Auth — Patterns

Native auth: password hashing, JWT access + refresh, the dependency that turns a
token into an identity, and the flows around it. No external provider.

Everything downstream depends on this file being right: the isolation key that
every service filters on comes out of `get_current_user`. A bug here is not a
login bug, it is a cross-tenant read.

## Hashing and tokens (`core/auth.py`)

```python
# app/core/auth.py
import secrets
from datetime import UTC, datetime, timedelta
from typing import Literal

import bcrypt
import jwt
from pydantic import BaseModel, ValidationError

from app.core.config import settings
from app.core.exceptions import InvalidInputError, UnauthorizedError

MAX_PASSWORD_BYTES = 72

TokenType = Literal["access", "refresh"]


class TokenClaims(BaseModel):
    user_id: str
    tenant_id: str
    type: TokenType
    exp: datetime


def _is_encodable(plain: str) -> bool:
    """False for a lone surrogate: JSON can carry one, UTF-8 cannot."""
    try:
        plain.encode("utf-8")
    except UnicodeEncodeError:
        return False
    return True


def hash_password(plain: str) -> str:
    """Hash a plain-text password with bcrypt."""
    if not _is_encodable(plain):
        raise InvalidInputError("Password holds characters that cannot be encoded")
    encoded = plain.encode("utf-8")
    if len(encoded) > MAX_PASSWORD_BYTES:
        raise InvalidInputError(f"Password too long (max {MAX_PASSWORD_BYTES} bytes)")
    return bcrypt.hashpw(encoded, bcrypt.gensalt()).decode()


def verify_password(plain: str, hashed: str) -> bool:
    """Verify a plain-text password against its bcrypt hash. Never raises on the password."""
    encoded = plain.encode("utf-8", errors="replace")
    acceptable = _is_encodable(plain) and len(encoded) <= MAX_PASSWORD_BYTES
    # One real check on every path: a refused password takes as long as a wrong one
    matches = bcrypt.checkpw(encoded[:MAX_PASSWORD_BYTES], hashed.encode())
    return acceptable and matches


# What login checks against when the email is unknown
DUMMY_HASH = hash_password(secrets.token_urlsafe(32))


def _create_token(
    user_id: str, tenant_id: str, token_type: TokenType, lifetime: timedelta,
) -> str:
    payload = {
        "user_id": user_id,
        "tenant_id": tenant_id,
        "type": token_type,        # ← so a refresh token cannot be used as an access token
        "exp": datetime.now(UTC) + lifetime,
    }
    return jwt.encode(
        payload, settings.jwt_secret_key.get_secret_value(), algorithm=settings.jwt_algorithm,
    )


def create_access_token(user_id: str, tenant_id: str) -> str:
    lifetime = timedelta(minutes=settings.jwt_access_token_expire_minutes)
    return _create_token(user_id, tenant_id, "access", lifetime)


def create_refresh_token(user_id: str, tenant_id: str) -> str:
    lifetime = timedelta(days=settings.jwt_refresh_token_expire_days)
    return _create_token(user_id, tenant_id, "refresh", lifetime)


def decode_token(token: str, expected_type: TokenType = "access") -> TokenClaims:
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret_key.get_secret_value(),
            algorithms=[settings.jwt_algorithm],   # ← a list, always
            options={"require": ["exp", "type", "user_id", "tenant_id"]},
        )
        claims = TokenClaims.model_validate(payload)
    except (jwt.InvalidTokenError, ValidationError) as exc:
        raise UnauthorizedError("Invalid or expired token") from exc

    if claims.type != expected_type:
        raise UnauthorizedError("Wrong token type")
    return claims
```

`bcrypt` directly, not `passlib` (maintenance stalled). `argon2-cffi` is the
other defensible choice. Never a bare `sha256`: it is fast, which is the whole
problem.

bcrypt reads **72 bytes** and no more: bytes, not characters. Version 4 drops
the rest without saying so, version 5 raises. `hash_password` refuses a longer
password (422) and `verify_password` returns False; same thing for text that UTF-8
cannot carry, which would otherwise answer 500. A user whose old hash was
built from a truncated password can no longer log in with the long one: send
them through the reset flow.

The refresh route calls `decode_token(token, expected_type="refresh")`.

Three things that are not style:

- **`algorithms=[...]` is mandatory.** Decoding without pinning the algorithm
  accepts whatever the token's own header claims — including `none` on some
  libraries. The attacker picks the algorithm; you verify nothing.
- **A `type` claim, checked.** Without it a long-lived refresh token is a valid
  access token, and your 30-minute expiry is a 7-day expiry.
- **Short access (15–30 min), long refresh (7–30 days).** The access token
  cannot be revoked — that is what its expiry is for.

Refresh tokens *can* be revoked, if you store them (hash, `user_id`,
`expires_at`, `revoked_at`) and check on use. If you do not store them, say so
out loud: logout is then client-side only, and a stolen refresh token is valid
until it expires.

## The identity dependency (`api/deps.py`)

```python
# app/api/deps.py
from collections.abc import AsyncGenerator
from typing import Annotated

from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.auth import decode_token
from app.core.database import async_session
from app.core.exceptions import ForbiddenError, UnauthorizedError
from app.models.user import User

bearer_scheme = HTTPBearer()


async def get_db() -> AsyncGenerator[AsyncSession, None]:
    async with async_session() as session:
        yield session


DbSession = Annotated[AsyncSession, Depends(get_db)]


async def get_current_user(
    credentials: Annotated[HTTPAuthorizationCredentials, Depends(bearer_scheme)],
    db: DbSession,
) -> User:
    """Decode the bearer token, then load the caller's row."""
    claims = decode_token(credentials.credentials)
    user = await db.get(User, claims.user_id)
    if user is None or not user.is_active:
        raise UnauthorizedError("Invalid or expired token")
    return user


CurrentUser = Annotated[User, Depends(get_current_user)]


async def get_admin_user(current_user: CurrentUser) -> User:
    """Same identity, plus a role check read from the database row."""
    if current_user.role != "admin":
        raise ForbiddenError()
    return current_user


AdminUser = Annotated[User, Depends(get_admin_user)]
```

Routes type the aliases: `db: DbSession, user: CurrentUser`. A missing header
is a 401 from FastAPI 0.122, a 403 before.

**`get_current_user` returns the `User` ORM row — one type, everywhere.** Routes
read `user.tenant_id`, services take `tenant_id: str`, and the test conftest
overrides the dependency with a real `User` fixture
(`patterns/pytest-backend.md`). A variant returning a dict of claims saves one
query per request and costs a second identity shape in the codebase; if you take
it, take it in every file at once — half the routes reading `user.tenant_id`
while the other half reads `user["tenant_id"]` is a `TypeError` waiting for the
first shared helper.

The role is read from the row, not from a claim: a `role` inside the token is a
role frozen at login, so demoting someone leaves their powers until it expires.
Same for `is_active` — a disabled account keeps working otherwise.

Nothing forces a route to ask for the user: `DbSession` alone gives it the
database. A test does: each route, websocket and mount of `app.routes` depends on
`get_current_user`, or is listed as public with its methods. On older FastAPI
(seen on 0.128) `HTTPBearer` fails on a websocket: it needs its own dependency.

```python
# tests/api/test_auth_coverage.py
from fastapi.dependencies.models import Dependant
from fastapi.routing import iter_route_contexts

from app.api.deps import get_current_user
from app.main import app

# Public on purpose, method by method: every new entry is a decision made in review
PUBLIC_ROUTES: dict[str, set[str]] = {
    "/api/auth/login": {"POST"},
    "/openapi.json": {"GET", "HEAD"},
    "/docs": {"GET", "HEAD"},
    "/docs/oauth2-redirect": {"GET", "HEAD"},
    "/redoc": {"GET", "HEAD"},
}


def test_every_route_requires_a_user() -> None:
    # `app.routes` holds an included router as one entry: this walks into it
    routes = list(iter_route_contexts(app.routes))
    # A walk that misses routes proves nothing
    assert set(app.openapi()["paths"]) <= {route.path_format for route in routes}

    # A websocket, a mounted app or a static folder has no method: list it as ANY
    unprotected = [
        route.path for route in routes
        if not (route.methods or {"ANY"}) <= PUBLIC_ROUTES.get(route.path or "", set())
        and not _requires_user(getattr(route, "dependant", None))
    ]
    assert unprotected == [], "routes without get_current_user"


def _requires_user(dependant: Dependant | None) -> bool:
    """Looks through nested dependencies: an admin-only route passes."""
    return dependant is not None and any(
        d.call is get_current_user or _requires_user(d) for d in dependant.dependencies
    )
```

Older FastAPI versions have no `iter_route_contexts`: there `app.routes` is
already flat, walk it directly, and read `getattr(route, "methods", None)`: a
websocket or a mount has no such attribute.

Two things this test does not judge:

- **`app.frontend()`** (static build served by the app) appears nowhere in the walk:
  what it serves is public, and no line of the test says so. Serve nothing private there.
- **a websocket's own dependency**: one that authenticates without `get_current_user`
  reads as unprotected. List the path in `PUBLIC_ROUTES` as `{"ANY"}`, with a comment
  naming that dependency, and give it its own refusal test.

### Never put a bypass in this function

```python
# ❌ the single most expensive four lines you can write
if credentials is None and settings.dev_mode:
    return await db.get(User, _DEV_ADMIN_ID)
```

The moment `dev_mode` defaults to `True`, or an env file is missing in a deploy,
the whole API serves unauthenticated requests — usually on a seeded **admin**
account. There is no error, no log, nothing to notice. If a dev environment
needs a shortcut, seed a real user and log in as them with a real token: the
code path stays the same one production runs.

Same reasoning for `HTTPBearer(auto_error=False)`: it turns a missing token into
`None` instead of a 401, and every route becomes responsible for a check that
the dependency was supposed to own.

## Flows

### Signup / login

```python
# app/services/auth.py
import asyncio

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.auth import (
    DUMMY_HASH,
    create_access_token,
    create_refresh_token,
    verify_password,
)
from app.core.exceptions import UnauthorizedError
from app.models.user import User


async def get_user_by_email(db: AsyncSession, email: str) -> User | None:
    stmt = select(User).where(User.email == email)
    return (await db.execute(stmt)).scalar_one_or_none()


async def login(db: AsyncSession, email: str, password: str) -> tuple[str, str]:
    user = await get_user_by_email(db, email)
    # One hash check on every path, or the response time says which emails exist
    hashed = user.hashed_password if user else DUMMY_HASH
    valid = await asyncio.to_thread(verify_password, password, hashed)  # slow: off the loop
    if user is None or not valid or not user.is_active:
        raise UnauthorizedError("Invalid credentials")   # ← same message every way
    return (
        create_access_token(user.id, user.tenant_id),
        create_refresh_token(user.id, user.tenant_id),
    )
```

One message for "unknown email" and "wrong password", or the endpoint becomes an
account enumerator. The email lookup is legitimately cross-tenant — it is the
one query that runs before an identity exists.

```python
# app/api/auth.py
from typing import Annotated

from fastapi import APIRouter, Request
from pydantic import BaseModel, BeforeValidator, Field

from app.api.deps import DbSession
from app.core.exceptions import InvalidInputError
from app.core.rate_limit import address_key, login_limiter
from app.services import auth as auth_service

router = APIRouter(prefix="/auth", tags=["auth"])


def _storable(value: object) -> object:
    """JSON can carry a lone surrogate, which UTF-8 cannot, and a NUL, which PostgreSQL refuses."""
    if isinstance(value, str):
        if "\x00" in value:
            raise InvalidInputError("Email holds characters that cannot be stored")
        try:
            value.encode("utf-8")
        except UnicodeEncodeError as exc:
            # Raised before pydantic's own check, and not a ValueError: FastAPI's 422
            # repeats the input, fails to encode it and answers 500
            raise InvalidInputError("Email holds characters that cannot be stored") from exc
    return value


Email = Annotated[str, Field(max_length=254), BeforeValidator(_storable)]


class LoginRequest(BaseModel):
    email: Email
    password: str                        # no max_length: `verify_password` decides


class TokenPair(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


@router.post("/login", response_model=TokenPair)
async def login(data: LoginRequest, request: Request, db: DbSession) -> TokenPair:
    client_ip = request.client.host if request.client else "unknown"
    login_limiter.check(f"ip:{address_key(client_ip)}")
    login_limiter.check(f"email:{data.email.lower()}")
    access, refresh = await auth_service.login(db, data.email, data.password)
    return TokenPair(access_token=access, refresh_token=refresh)
```

### Password reset

The two blocks below extend the login files: their imports go to the top of each file.
`create_reset_token` and `send_reset_email` are yours to write, the kit shows no mailer.

```python
# app/services/auth.py, with the login above
from fastapi import BackgroundTasks

from app.core.mail import create_reset_token, send_reset_email


async def request_reset(db: AsyncSession, background: BackgroundTasks, email: str) -> None:
    """Returns the same way, and as fast, whether the account exists or not."""
    user = await get_user_by_email(db, email)
    if user is not None and user.is_active:
        token = create_reset_token(user.id)       # short-lived, type="reset"
        background.add_task(send_reset_email, user.email, token)
```

```python
# app/api/auth.py, with the login above
# These two lines replace their counterparts at the top of the file
from fastapi import APIRouter, BackgroundTasks, Request
from app.core.rate_limit import address_key, login_limiter, reset_limiter


class ForgotPasswordRequest(BaseModel):
    email: Email


@router.post("/forgot-password", status_code=202)
async def forgot_password(
    data: ForgotPasswordRequest, request: Request, background: BackgroundTasks, db: DbSession,
) -> None:
    client_ip = request.client.host if request.client else "unknown"
    reset_limiter.check(f"ip:{address_key(client_ip)}")
    reset_limiter.check(f"email:{data.email.lower()}")
    await auth_service.request_reset(db, background, data.email)
```

- Same response whether the account exists or not, **and the same delay**: the mail
  leaves in a background task. Awaited in the request, it makes an existing account
  answer hundreds of milliseconds later
- The route is public: add it to `PUBLIC_ROUTES` in the route walk above
- A reset token carries no `tenant_id`, so `decode_token` refuses it. Give it its
  own decoder: the same `jwt.decode` call, requiring `exp`, `type` and `user_id`,
  then checking `type == "reset"`
- Reset token: 15–30 minutes, `type="reset"`, and **single use** — bind it to
  the current password hash or store a `used_at`, otherwise the mail stays a
  valid key for its whole lifetime
- Changing the password invalidates the refresh tokens
- `change-password` (authenticated) asks for the current password too: a stolen
  session should not be enough to lock the owner out

## Rate limiting

`login`, `signup`, `forgot-password` and `refresh` are the endpoints worth
attacking. Rate-limit them per IP **and** per email, in the route: no identity
exists yet for a middleware to key on. Without it, bcrypt's cost becomes your
own denial of service: each attempt burns CPU on purpose.

```python
# app/core/rate_limit.py
import ipaddress
import time

from app.core.exceptions import RateLimitedError


def address_key(host: str) -> str:
    """One key per IPv4 address and per IPv6 /64: one machine holds a whole /64."""
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        return host
    if isinstance(address, ipaddress.IPv4Address):
        return host
    if address.ipv4_mapped:
        return str(address.ipv4_mapped)
    return str(ipaddress.IPv6Network((int(address), 64), strict=False))


class SlidingWindowLimiter:
    """At most `limit` hits per key in any window, for at most `max_keys` keys."""

    def __init__(self, limit: int, window_seconds: float, max_keys: int) -> None:
        self.limit = limit
        self.window_seconds = window_seconds
        self.max_keys = max_keys
        self._hits: dict[str, list[float]] = {}

    def check(self, key: str) -> None:
        now = time.monotonic()
        if key not in self._hits and len(self._hits) >= self.max_keys:
            self._purge(now)
            if len(self._hits) >= self.max_keys:
                raise RateLimitedError()   # full: refuse, never forget a live counter
        hits = [t for t in self._hits.get(key, []) if now - t < self.window_seconds]
        self._hits[key] = hits
        if len(hits) >= self.limit:
            raise RateLimitedError()
        hits.append(now)

    def reset(self) -> None:
        self._hits.clear()

    def _purge(self, now: float) -> None:
        expired = [k for k, hits in self._hits.items() if now - hits[-1] >= self.window_seconds]
        for key in expired:
            del self._hits[key]


login_limiter = SlidingWindowLimiter(limit=5, window_seconds=60, max_keys=10_000)
reset_limiter = SlidingWindowLimiter(limit=3, window_seconds=3600, max_keys=10_000)
```

`reset_limiter` is apart and slower because each accepted call can send a mail: at login's rate,
anyone could send one address thousands of mails a day.

Its limits, stated:

- **Per process.** Behind several workers or instances it needs a shared store.
- **The client address is the proxy's** unless the server is told to trust the
  forwarded headers: otherwise every user shares one counter.
- **Successful logins count too**, and an office behind one address shares the
  per-address limit.
- **Anyone can lock an email out** by failing on it, and renew the lock window
  after window. For a reset, three calls an hour are enough, and behind a proxy that is not
  trusted those three calls block it for everybody.
- **A full table refuses new keys.** Someone holding many addresses or many /64
  can fill it, and blocks new logins for as long as they continue; dropping old
  counters instead would let the attacker reset their own.

Tests share the process: the conftest calls `reset()` before each one.

## Configuration

The JWT secret comes from the environment with **no default** — see
`.claude/skills/patterns/config-settings.md`. A secret with a fallback value is
a secret published in the repository.

## Testing

```python
async def test_login_wrong_password_is_indistinguishable(
    client_no_auth: AsyncClient, user: User,
) -> None:
    unknown = await client_no_auth.post(
        "/api/auth/login", json={"email": "nope@x.com", "password": "x"},
    )
    wrong = await client_no_auth.post(
        "/api/auth/login", json={"email": user.email, "password": "x"},
    )

    assert unknown.status_code == wrong.status_code == 401
    assert unknown.json() == wrong.json()


async def test_login_refuses_an_inactive_user(
    client_no_auth: AsyncClient, db: AsyncSession, user: User,
) -> None:
    user.is_active = False
    await db.commit()

    response = await client_no_auth.post(
        "/api/auth/login", json={"email": user.email, "password": PASSWORD},
    )

    assert response.status_code == 401


async def test_login_attempts_are_limited(client_no_auth: AsyncClient, user: User) -> None:
    attempt = {"email": user.email, "password": "x"}

    statuses = [
        (await client_no_auth.post("/api/auth/login", json=attempt)).status_code
        for _ in range(6)
    ]

    assert statuses == [401, 401, 401, 401, 401, 429]


async def test_login_checks_one_hash_for_an_unknown_email(
    client_no_auth: AsyncClient, monkeypatch: pytest.MonkeyPatch,
) -> None:
    checked: list[str] = []

    def spy(plain: str, hashed: str) -> bool:
        checked.append(hashed)
        return verify_password(plain, hashed)

    monkeypatch.setattr("app.services.auth.verify_password", spy)

    await client_no_auth.post(
        "/api/auth/login", json={"email": "nope@x.com", "password": "x"},
    )

    assert checked == [DUMMY_HASH]      # no hash check at all would say "unknown email"


async def test_login_refuses_a_password_utf8_cannot_carry(
    client_no_auth: AsyncClient, user: User,
) -> None:
    body = json.dumps({"email": user.email, "password": "\ud800"})   # ASCII: "\\ud800"

    response = await client_no_auth.post(
        "/api/auth/login", content=body, headers={"Content-Type": "application/json"},
    )

    assert response.status_code == 401


@pytest.mark.parametrize("email", ["\ud800@x.com", "a\x00@x.com"])
async def test_login_refuses_an_email_utf8_cannot_carry(
    client_no_auth: AsyncClient, email: str,
) -> None:
    body = json.dumps({"email": email, "password": "x"})   # ASCII: "\\ud800", "\\u0000"

    for path in ("/api/auth/login", "/api/auth/forgot-password"):
        response = await client_no_auth.post(
            path, content=body, headers={"Content-Type": "application/json"},
        )
        assert response.status_code == 422


async def test_refresh_token_rejected_as_access_token(client_no_auth: AsyncClient) -> None:
    _, refresh = await login(...)

    response = await client_no_auth.get(
        "/api/projects", headers={"Authorization": f"Bearer {refresh}"},
    )

    assert response.status_code == 401


async def test_route_without_token_is_401(client_no_auth: AsyncClient) -> None:
    assert (await client_no_auth.get("/api/projects")).status_code == 401
```

`PASSWORD` is the conftest's, `DUMMY_HASH` and `verify_password` come from
`app.core.auth`. The last two need a client fixture that does **not** override
`get_current_user`. The usual `client` fixture overrides it, so it can never
prove a route is protected or a token refused — and a route that lost its
dependency stays green forever. Keep both fixtures.

And keep the route walk above: it fails on a route added in a hurry, without a
user. It says nothing about which rows a route then reads.
