---
topic: python-tooling
checked: 2026-12-26
stability: volatile
sources:
  - https://docs.astral.sh/ruff/default-rules/
  - https://mypy.readthedocs.io/en/stable/error_code_list.html
  - https://docs.astral.sh/uv/reference/cli/ (first 100k of 729k characters; uv audit / tree / lock not reached)
  - https://docs.astral.sh/uv/concepts/projects/sync/
---

"(search result)" marks a fact read in a search summary, page not opened.

## What does ruff RUF006 check, is it on by default? Is a never-awaited coroutine reported by ruff or mypy?

- RUF006 `asyncio-dangling-task`: `asyncio.create_task` / `ensure_future` whose
  result is not stored (search result: the rule page).
- **Not** in the default rule list (ruff default-rules page, version not shown).
  Select it explicitly.
- mypy 2.5.0 docs: `unused-coroutine` is **enabled by default**; it reports an
  ignored return value of an `async def` call.
- The ruff default list shows no rule described as "coroutine never awaited"
  (`ASYNC105` is `trio-call-not-awaited`).

## `uv audit --no-dev` and optional dependencies; listing outdated; upgrading one package

- `uv audit` audits all extras and dependency groups by default; `--no-dev` is an
  alias of `--no-group dev`; extras are excluded with `--no-extra` (search result:
  CLI reference). So `[project.optional-dependencies]` stay audited under
  `--no-dev` (follows from those three statements, not executed).
- List outdated packages: `uv tree --outdated` ("Show the latest available version of each package in the tree", `uv tree --help`,
  uv 0.12.23, run 2026-12-26). `uv audit --help` there: `--no-dev` drops only the development group, `--no-extra <name>` one extra.
- Upgrade one package: `uv lock --upgrade-package <pkg>` (or `<pkg>==<version>`);
  all: `uv lock --upgrade`; both stay within the project constraints.
- `uv sync` does not install extras by default (`--extra`, `--all-extras`).

## Not found

- mypy `unused-awaitable`: not in the portion of the page returned.
