---
topic: python-auth-config
checked: 2026-12-22
stability: volatile
sources:
  - https://raw.githubusercontent.com/theskumar/python-dotenv/main/CHANGELOG.md
  - https://raw.githubusercontent.com/theskumar/python-dotenv/main/src/dotenv/parser.py
  - https://raw.githubusercontent.com/pydantic/pydantic-settings/main/pyproject.toml
  - https://raw.githubusercontent.com/pydantic/pydantic-settings/main/pydantic_settings/sources/providers/dotenv.py
  - https://raw.githubusercontent.com/pydantic/pydantic-settings/main/pydantic_settings/main.py
  - https://pydantic.dev/docs/validation/latest/concepts/validators/
  - https://raw.githubusercontent.com/pyca/bcrypt/main/README.rst
  - https://raw.githubusercontent.com/pyca/bcrypt/main/src/_bcrypt/src/lib.rs
  - https://raw.githubusercontent.com/jpadilla/pyjwt/master/CHANGELOG.rst
  - https://raw.githubusercontent.com/jpadilla/pyjwt/master/jwt/api_jwt.py
  - https://raw.githubusercontent.com/fastapi/fastapi/master/fastapi/security/http.py
  - https://raw.githubusercontent.com/laurentS/slowapi/master/docs/index.md
---

Volatile because none of these libraries is pinned in `01-stack.md`; each fact
carries its version. Sources on `main`/`master` may be ahead of the release.
"(search snippet)" marks a fact read in a search result, page not opened.

## python-dotenv: `JWT_SECRET_KEY=          # 32+ chars: openssl rand -hex 32`

- Before 1.2.4: the comment is parsed **as the value**
  (`# 32+ chars: openssl rand -hex 32`). The changelog states the defect; the
  exact string follows from the parser regexes (`=` consumes the trailing
  spaces, and the comment strip needs whitespace before `#`).
- 1.2.4 (2026-10-01) and later: the value is `""`. Changelog: "An unquoted empty
  value followed by an inline comment (e.g. `KEY= # comment`)" is now an empty
  string. 1.2.4 is the latest release; an "Unreleased" section sits above it.
- pydantic-settings (main) declares `python-dotenv>=1.2.2`, so it does **not**
  exclude the defect. Require `python-dotenv>=1.2.4` explicitly.
- pydantic-settings reads env files through `dotenv_values`, then
  `parse_env_vars(..., ignore_empty=env_ignore_empty)`.
- `env_ignore_empty` defaults to `False` (`main.py`), so `""` from an env_file is
  passed on as a provided value: a required `str` field does not raise "missing".
  (Read from source, not executed. For `SecretStr` the same holds at the source
  level.) Reject empty with a length constraint or a validator.
- `BaseSettings.model_config` sets `validate_default=True`.

## Validators, `match=`, and hidden input

- A `ValueError` raised in a validator renders as
  `Value error, <msg> [type=value_error, input_value=..., input_type=...]`, so
  `pytest.raises(ValidationError, match="<msg>")` matches on the message
  (`match` is a regex search: escape metacharacters).
- `input_value` is shown by default. `hide_input_in_errors=True` (model config)
  removes `input_value=` from the text and `input` from structured errors
  (search snippet, pydantic-core docs). Needed to keep a plain `str` secret out
  of the error text.

## bcrypt: more than 72 bytes

- 5.0.0 and later: `hashpw` raises `ValueError`, message "password cannot be
  longer than 72 bytes, truncate manually if necessary (e.g.
  my_password[:72])". `checkpw` calls `hashpw` and propagates the same
  `ValueError` (`lib.rs`).
- 4.x: silent truncation to 72 bytes (README; version 5.0.0 from the changelog,
  search snippet).
- The limit is in bytes: check `len(password.encode("utf-8"))`.

## PyJWT

- Catch `jwt.InvalidTokenError`: base of `DecodeError`, `ExpiredSignatureError`,
  `ImmatureSignatureError`, `MissingRequiredClaimError` and other token errors.
  Root of all is `jwt.PyJWTError` (key/JWK errors branch from it directly).
- `JWTError` is a python-jose name (`jose.JWTError`, under `JOSEError`); the
  two hierarchies are unrelated (search snippet).
- `options={"require": [...]}`: raises `MissingRequiredClaimError(claim)` when
  `payload.get(claim) is None` (absent or null; `""`, `0` pass). Runs before the
  other claim checks, after signature verification.
- Key length, since 2.11.0: short HMAC (RFC 7518 3.2) and RSA keys emit
  `InsecureKeyLengthWarning`; `enforce_minimum_key_length=True` in options
  raises `InvalidKeyError` instead. Default `False`. 2.13.0 fixed per-call
  option forwarding. Latest in changelog: 2.15.1.

## FastAPI HTTPBearer: missing or malformed Authorization

- Since 0.122.0: **401**, detail `"Not authenticated"`,
  `WWW-Authenticate: Bearer`, for a missing header, a non-Bearer scheme, or an
  empty token. Before 0.122.0: 403. (Version: search snippet; behaviour:
  `http.py` on master.)
- `auto_error=False` returns `None` instead.
- Old behaviour can be restored by overriding `make_not_authenticated_error`.

## slowapi

- Latest 0.1.10, released 2026-06-13; previous 0.1.9 2024-02-05 (search
  snippet). Slow maintenance. Its docs still say "alpha quality code".
- The route must declare `request: Request`, and `@app.get(...)` must sit
  **above** `@limiter.limit("5/minute")`.
- In-memory storage is offered as a backend/fallback.

## Not found

- No statement of the FastAPI/Starlette versions slowapi 0.1.10 is tested with.
- No slowapi docs warning about reverse proxies.
- No source checked for `OAuth2PasswordBearer` status codes.
- No source opened stating that a field_validator on a `SecretStr` field receives
  a `SecretStr`.
