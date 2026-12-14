#!/usr/bin/env python3
"""Cases for `xdist_lib.py`, the addon's pytest-xdist helpers, run by test-hooks.sh.

Stdlib only: the kit runs no pytest. Every expected value is written by hand; X1 is
EcoCrew's own literal (ecocrew 35f5b21, tests/test_xdist_support.py).
"""

import importlib.util
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FAILURES: list[str] = []


def load():
    """The module under test, loaded by path as a project conftest loads it."""
    spec = importlib.util.spec_from_file_location("xdist_lib", os.path.join(HERE, "xdist_lib.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def eq(case: str, actual: object, expected: object) -> None:
    """Record a failure when `actual` differs from `expected`."""
    if actual != expected:
        FAILURES.append(f"FAIL xdist_lib / {case}: expected {expected!r}, got {actual!r}")


def raises(case: str, call) -> None:
    """Record a failure unless `call()` raises ValueError."""
    try:
        got = call()
    except ValueError:
        return
    FAILURES.append(f"FAIL xdist_lib / {case}: expected ValueError, got {got!r}")


def run(lib) -> None:
    """Every case, in plan order."""
    url = lib.worker_database_url
    pg = "postgresql+psycopg://ecocrew:ecocrew@localhost:5433/"
    eq("X1 a Postgres URL gets the worker suffix", url(pg + "ecocrew_test_ship25b", "gw3"), pg + "ecocrew_test_ship25b_gw3")
    eq("X2 outside xdist (None) unchanged", url(pg + "app_test", None), pg + "app_test")
    eq("X2 outside xdist (empty) unchanged", url(pg + "app_test", ""), pg + "app_test")
    eq("X3 gw0", url(pg + "app_test", "gw0"), pg + "app_test_gw0")
    eq("X3 gw1", url(pg + "app_test", "gw1"), pg + "app_test_gw1")
    eq(
        "X4 credentials and query kept",
        url("postgresql://u:p%40ss@db.local/app_test?sslmode=disable", "gw1"),
        "postgresql://u:p%40ss@db.local/app_test_gw1?sslmode=disable",
    )
    eq("X5 :memory: unchanged", url("sqlite+aiosqlite:///:memory:", "gw0"), "sqlite+aiosqlite:///:memory:")
    eq("X5 sqlite:// unchanged", url("sqlite://", "gw0"), "sqlite://")
    eq("X5 sqlite+aiosqlite:// unchanged", url("sqlite+aiosqlite://", "gw0"), "sqlite+aiosqlite://")
    eq("X6 relative file", url("sqlite+aiosqlite:///./test.db", "gw2"), "sqlite+aiosqlite:///./test_gw2.db")
    eq("X6 absolute file", url("sqlite:////tmp/t.db", "gw0"), "sqlite:////tmp/t_gw0.db")
    eq("X6 no extension under a dotted folder", url("sqlite:///./data/app", "gw1"), "sqlite:///./data/app_gw1")
    eq("X6 query kept after the file", url("sqlite:///./t.db?mode=rwc", "gw0"), "sqlite:///./t_gw0.db?mode=rwc")
    eq("X6b SQLite outside xdist unchanged", url("sqlite:///./test.db", None), "sqlite:///./test.db")
    eq("X6b SQLite gw0", url("sqlite:///./test.db", "gw0"), "sqlite:///./test_gw0.db")
    eq("X6b SQLite gw1", url("sqlite:///./test.db", "gw1"), "sqlite:///./test_gw1.db")
    raises("X7 a server URL with no database", lambda: url("postgresql://u@h/", "gw0"))

    eq("X8 CREATE DATABASE statement", lib.create_database_sql("ecocrew_test_gw0"), 'CREATE DATABASE "ecocrew_test_gw0"')
    raises("X8 a quote in the name", lambda: lib.create_database_sql('a"b'))
    raises("X8 a statement in the name", lambda: lib.create_database_sql("x; DROP"))
    raises("X8 a leading digit", lambda: lib.create_database_sql("1abc"))
    raises("X8 a 64-character name", lambda: lib.create_database_sql("a" * 64))
    eq("X8 a 63-character name", lib.create_database_sql("a" * 63), 'CREATE DATABASE "' + "a" * 63 + '"')

    sent: list[str] = []
    created = lib.ensure_postgres_database(sent.append, lambda name: False, "app_test_gw0")
    eq("X9 absent: one CREATE sent", sent, ['CREATE DATABASE "app_test_gw0"'])
    eq("X9 absent: returns True", created, True)
    sent = []
    created = lib.ensure_postgres_database(sent.append, lambda name: True, "app_test_gw0")
    eq("X9 present: nothing sent", sent, [])
    eq("X9 present: returns False", created, False)

    timing = frozenset({"tests/t.py::slow", "tests/u.py::clock"})
    ids = ["tests/t.py::slow[1]", "tests/t.py::fast", "tests/u.py::clock", "tests/v.py::other"]
    marked = ["tests/t.py::slow[1]", "tests/u.py::clock"]
    eq("X10 in a worker: marked and deselected", lib.timing_split(ids, timing, "gw0", ""), (marked, marked))
    eq("X11 with -m timing: none deselected", lib.timing_split(ids, timing, "gw0", "timing"), (marked, []))
    eq("X12 with explicit paths: none deselected", lib.timing_split(ids, timing, "gw0", "", True), (marked, []))
    eq("X13 outside xdist: none deselected", lib.timing_split(ids, timing, None, ""), (marked, []))


def main() -> int:
    """Run every case; print each failure and return its count."""
    try:
        lib = load()
    except (OSError, ImportError) as exc:
        print(f"FAIL xdist_lib / load: {exc}")
        return 1
    run(lib)
    for line in FAILURES:
        print(line)
    if not FAILURES:
        print("xdist_lib: all cases green.")
    return len(FAILURES)


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
