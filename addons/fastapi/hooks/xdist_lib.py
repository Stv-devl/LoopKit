"""pytest-xdist helpers shipped by the kit's FastAPI addon: one test database per worker.

The kit owns this file and every install refreshes it in `.claude/hooks/`. A project loads it
by path from `tests/conftest.py` (`patterns/pytest-backend.md`, "Parallel runs"). Stdlib only:
a database driver is handed in by the caller. `worker_database_url` and `timing_split` keep
the names and results of EcoCrew's first version, so moving to this module is an import change.
"""

import re
from collections.abc import Callable, Collection, Iterable

_IDENTIFIER = re.compile(r"[A-Za-z_][A-Za-z0-9_]{0,62}")


def worker_database_url(base_url: str, worker: str | None) -> str:
    """`base_url` with `_<worker>` added to its database name; unchanged without a worker.

    Server URLs: `<db>` becomes `<db>_<worker>`, the rest kept as written; a password holding
    `/` or `@` must be percent-encoded. A server URL with no database raises ValueError.
    SQLite: in-memory (`:memory:` or no path) is unchanged, one per process already; a file
    `name.ext` becomes `name_<worker>.ext`, a file with no extension `name_<worker>`.
    """
    if not worker:
        return base_url
    scheme, sep, rest = base_url.partition("://")
    if not sep:
        raise ValueError(f"not a database URL: {base_url!r}")
    rest, qmark, query = rest.partition("?")
    if scheme.split("+", 1)[0] == "sqlite":
        path = rest[1:] if rest.startswith("/") else rest
        if path in ("", ":memory:"):
            return base_url
        head, slash, name = path.rpartition("/")
        stem, dot, ext = name.rpartition(".")
        renamed = f"{stem}_{worker}.{ext}" if dot and stem else f"{name}_{worker}"
        return f"{scheme}:///{head}{slash}{renamed}{qmark}{query}"
    at = rest.rfind("@")
    cut = rest.find("/", at + 1)
    if cut < 0 or not rest[cut + 1:]:
        raise ValueError(f"no database name in {base_url!r}")
    return f"{scheme}://{rest[:cut + 1]}{rest[cut + 1:]}_{worker}{qmark}{query}"


def create_database_sql(name: str) -> str:
    """The `CREATE DATABASE` statement for `name`, a plain identifier of at most 63 characters.

    An identifier cannot be a bound parameter, so any other name raises ValueError.
    """
    if not _IDENTIFIER.fullmatch(name):
        raise ValueError(f"not a plain database name: {name!r}")
    return f'CREATE DATABASE "{name}"'


def ensure_postgres_database(
    execute: Callable[[str], object],
    exists: Callable[[str], bool],
    name: str,
) -> bool:
    """Create the database `name` when `exists(name)` is false; return whether it did.

    `execute` runs one statement on an AUTOCOMMIT connection to the admin database; `exists`
    looks the name up in `pg_database`. Nothing is ever dropped.
    """
    if exists(name):
        return False
    execute(create_database_sql(name))
    return True


def timing_split(
    nodeids: Iterable[str],
    timing: Collection[str],
    worker: str | None,
    markexpr: str,
    explicit_paths: bool = False,
) -> tuple[list[str], list[str]]:
    """The node ids to mark `timing`, and those to deselect.

    An id matches on its part before `[`. Deselected only inside an xdist worker, with no `-m`
    expression and no named file, directory or node id; otherwise every test is kept.
    """
    marked = [nodeid for nodeid in nodeids if nodeid.split("[", 1)[0] in timing]
    deselected = list(marked) if worker and not markexpr and not explicit_paths else []
    return marked, deselected
