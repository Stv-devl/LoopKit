# Plan: python-hook-input-robustness   (entry: docs/specs/python-hook-input-robustness.md · research: docs/work/python-hook-input-robustness/research.md · design: n/a)
Token profile: economy
Base: a578dfc

## Skips
- DB : SKIP — no data.
- Backend / Front / Wiring : SKIP — kit hooks only (spec `Custom backend: NONE`, `Front surface: none`).
- Test-first layers : SKIP — no `utils`/`mapper`/`repository`/`services` file; the kit's hooks are proved by
  `.claude/hooks/test-hooks.sh` (bash, test-after in the kit's sense). The pass corrects defects (R24/R25 of
  auto-asks-leak), so each case below is written first and observed failing on a578dfc before the fix it proves.
- Interface : SKIP — no user surface.

## Write chain (sequential)
1. Reproduction cases — `test-hooks.sh`: DG25-DG42 in a new helper `input_robustness_cases "$tmp"` called at the
   end of `degraded_auto_more_cases` (never named `run_*`: KS1 lists every `run_*` as a unit). Run
   `bash .claude/hooks/test-hooks.sh --drift-only`, record the failing ids (expected red list under each case).
2. Core hooks — `enforce-architecture.py` then `english-comments.py`: crash handler, UTF-8 stdin, surrogate-safe open.
3. Fastapi addon — `tdd_py_lib.py` `read_payload`, then `enforce-backend-layers.py`, `no-any-type-py.py`.
4. Tests — rerun `--drift-only` (all DG green), then the units the diff touches: `--aj-only`, `--guard-only`
   unchanged; `bash .claude/hooks/test-install.sh` (tdd_py_lib byte-identical after install); the full set at ship.
5. Refactor — none planned beyond keeping each hook's handler block identical in shape to the fastapi
   `_ask_on_crash` (no dedup: spec OUT).

## Parallel lots (inside this track, same tree)
none — fully sequential (every case lives in one file, `test-hooks.sh`).

## Track isolation
- Worktree: none, single track (main tree on `feat/python-hook-input-robustness`).
- Shared foundations touched: none of the app list; kit hooks shared by every installed project (core
  `.claude/hooks`, fastapi addon) — no other kit pass on these files runs beside this one.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/hooks/test-hooks.sh` | Edit | `input_robustness_cases` (DG25-DG42), a raw-stdin runner if needed, called from `degraded_auto_more_cases` |
| `.claude/hooks/enforce-architecture.py` | Edit | crash handler installed before `project_config` import; stdin read as UTF-8 bytes; `resulting_text` catches `ValueError` |
| `.claude/hooks/english-comments.py` | Edit | crash handler + `_auto_blocked` copy; stdin read as UTF-8 bytes |
| `addons/fastapi/hooks/tdd_py_lib.py` | Edit | `read_payload`: UTF-8 bytes; empty → `{}`; invalid JSON raises (crash envelope asks) |
| `addons/fastapi/hooks/enforce-backend-layers.py` | Edit | stdin read as UTF-8 bytes (handler already there) |
| `addons/fastapi/hooks/no-any-type-py.py` | Edit | crash handler + `_auto_blocked` copy; stdin read as UTF-8 bytes |

Permission widening: none

## Contracts
- **Payload read** (each in-scope hook's `main()`, and `tdd_py_lib.read_payload`):
  `raw = sys.stdin.buffer.read()`; `raw.strip()` empty → today's silent `sys.exit(0)` (`read_payload` → `{}`);
  otherwise `data = json.loads(raw.decode("utf-8", "replace"))` with **no** `except` around it: a parse failure
  reaches the crash handler. A non-object payload is not special-cased: its `AttributeError` reaches the handler.
  The locale (`PYTHONIOENCODING`, `LANG`) never changes what is decoded.
- **Crash handler** (enforce-architecture, english-comments, no-any-type-py — the three without one):
  the shape of `addons/fastapi/hooks/enforce-backend-layers.py:29-65`, copied: `_auto_blocked()` (root absolute,
  `hook-guarded.sh` beside the hook else `$CLAUDE_PROJECT_DIR/.claude/hooks`, `bash -c 'source "$1"; cwk_auto_mode "$2"'`,
  timeout 2, any failure → False) and `_ask_on_crash(kind, value, tb)`: note
  `"<basename(sys.argv[0])> failed (<Kind>: <value>); the hooks in .claude/hooks come …"` (same text as the fastapi
  copy), decision `ask`, or `deny` with reason `"auto mode — blocked stop: " + note` when `_auto_blocked()`;
  written as UTF-8 bytes `errors="replace"` to `sys.stdout.buffer`; `os._exit(0)`; any exception inside it
  prints the raw ask envelope (fixed ASCII text) and `os._exit(0)`. `sys.excepthook = _ask_on_crash` set right
  after the stdlib imports, before `project_config` (enforce-architecture `:179-181`) is imported.
  enforce-architecture reuses its existing `_auto_blocked` (`:222`) — moved above the handler if needed, body unchanged.
- **Surrogate-safe open**: `enforce-architecture.resulting_text` catches `(OSError, ValueError)` (UnicodeEncodeError
  and UnicodeDecodeError are ValueErrors; an embedded NUL raises ValueError) → returns `new_string`, as for an
  unreadable file today.
- No decision text changes on valid input; `deny()`/`decide()`/`_emit` untouched.

## Test plan (gate — validated before EXECUTE)

### Test-first
none (no test-first layer in this repo's kit hooks — see Skips).

### Test-after — `.claude/hooks/test-hooks.sh`, `input_robustness_cases` (DG25-DG42)
Every case is written and run on a578dfc first; "red today" is the observed failure that proves the defect.
Fixtures: `nx_project` (Next marker), `pv_project`, `am_tree <d> auto|none`, `dg_addon <d> auto|none`.
Expected values are literals from the contract and the existing deny texts, never computed by the hooks.

**Reproduction (R24 — lone surrogate path, AC1)**
- [ ] DG25 enforce-architecture, Next project, raw Edit whose `file_path` ends `a\ud800.tsx` (escape sent raw, not
  through jq) with `new_string` `"use client"\nimport "server-only"` → `deny` holding `Client Component imports the server side`, exit 0
  (red today: `crash`, exit 1 from the uncaught UnicodeEncodeError in `resulting_text`).

**Reproduction (R25 — non-UTF-8 locale, AC2)** — each under `PYTHONIOENCODING=ascii:strict` (the explicit
`:strict` pins the decode error whatever `LC_CTYPE` is: without it a C/C.UTF-8 locale picks surrogateescape and
today's hooks already decide), content holding `é`, run through `aj_run` (jq keeps `é`):
- [ ] DG26 enforce-architecture, `src/components/x.tsx` importing `@/features/foo/hooks` with `// é` → `deny`
  (red today: `pass`, the stdin decode fails silently).
- [ ] DG27 english-comments, `src/a.ts` with `// Ceci est le commentaire de la fonction, très utile` → `deny`
  (red today: `pass`).
- [ ] DG28 no-any-type-py, `app/services/a.py` with `def f(x: Any) -> None:  # é` → `deny` (red today: `pass`).
- [ ] DG29 enforce-backend-layers in the `dg_addon auto` tree (degraded config), `app/api/x.py` with `x = "é"` →
  `deny` opening `auto mode — blocked stop:` (red today: `pass`).
- [ ] DG30 tdd-freeze-tests-py in the same tree (`tests/services/test_a.py` already holds the approved `$py` on
  disk, as DG22/DG23 use it), a Write that changes the approved case: `$py` plus a line `# é` → `deny` holding
  `is frozen`, no `blocked stop` (red today: `pass`, `read_payload` returns `{}`).
- [ ] DG31 tdd-require-red-py in the same tree, `app/services/a.py` with `x = "é"` (its test exists, no RED marker)
  → `deny` holding `no RED was recorded for`, no `blocked stop` (red today: `pass`).
- [ ] DG32 control: DG26's payload without the variable → `deny` (green today; proves DG26 judges the same input).

**Core behaviour (unforeseen exception, AC3)** — payload `{"tool_name":"Write","tool_input":"x"}` (a string
`tool_input`: `.get` raises AttributeError outside any try):
- [ ] DG33 enforce-architecture, `am_tree none` → `ask` holding `enforce-architecture.py failed (AttributeError`,
  no `blocked stop` (red today: `crash`).
- [ ] DG34 enforce-architecture, `am_tree auto` → `deny` opening `auto mode — blocked stop:` and holding
  `enforce-architecture.py failed (AttributeError` (red today: `crash`).
- [ ] DG35 english-comments, `am_tree none` → `ask` holding `english-comments.py failed (AttributeError`, no
  `blocked stop` (red today: `crash`).
- [ ] DG36 english-comments, `am_tree auto` → `deny` opening `auto mode — blocked stop:` (red today: `crash`).
- [ ] DG37 no-any-type-py (copy in a `dg_addon none` tree) → `ask` holding `no-any-type-py.py failed (AttributeError`,
  no `blocked stop` (red today: `crash`).
- [ ] DG38 no-any-type-py (copy in a `dg_addon auto` tree) → `deny` opening `auto mode — blocked stop:` (red today: `crash`).

**Edge cases (payload shape)** — DG39-DG42 bypass `aj_run` (its jq step turns `not json` into an empty stdin and
rewrites a Latin-1 byte to U+FFFD): core hooks through `project_hook_probe`, the addon hook (DG41) and DG42's bytes
through a new raw runner `raw_hook_probe <hook path> <project> <input file>` (stdin from a file, `semantic_verdict`
as `project_hook_probe` does; not named `run_*`).
- [ ] DG39 enforce-architecture, empty stdin → `pass` (green today; the "no input" pass is kept).
- [ ] DG40 enforce-architecture, stdin `not json` in `am_tree none` → `ask` holding `JSONDecodeError`
  (red today: `pass`).
- [ ] DG41 tdd-require-red-py, stdin `not json` in the `dg_addon none` tree → `ask` (red today: `pass`).
- [ ] DG42 english-comments, stdin bytes `{"tool_name":"Write","tool_input":{"file_path":"src/a.ts","content":"// Ceci est le commentaire de la fonction, tr\xe9s utile"}}`
  (Latin-1 `é`, invalid UTF-8), under `PYTHONIOENCODING=utf-8:strict` (pins today's strict decode whatever the
  locale) → `deny` (the replaced byte never aborts the hook; the comment is still prose) (red today: `pass`).

Existing cases (PV*, AJ*, DG1-DG24, NX*, english-comments install checks) unchanged and green (AC4).

## Vigilance (carried from research)
- T1: each in-scope hook decodes stdin from `sys.stdin.buffer` as UTF-8, never through the locale (DG26-DG31, DG42).
- T2: only empty stdin stays a silent pass; invalid JSON and non-object payloads reach the crash handler (DG33-DG41)
  — check no `except Exception: sys.exit(0)` is left around the read in the 5 sites.
- T3: the handler is installed before `project_config` is imported in enforce-architecture; a failure inside the
  handler still prints the raw ask; `os._exit(0)` ends it.
- T4: no deny/ask text changes on valid input (existing PV/AJ/DG/NX green).
- T5: `_auto_blocked` reads auto from `CLAUDE_PROJECT_DIR` only; it never raises (wrapped).
- T6: tdd-freeze `isfile` False on a surrogate path is the new-file pass, correct — not changed.
- T7: `tdd_py_lib.py` edited only in `addons/fastapi/hooks/`; test-install's byte-identity check stays green.
- T8: the crash path adds one `_auto_blocked` probe (≤ 2 s) inside the 5 s hook timeout.
- T9: `tdd-prove-red-py.py` (OUT) also calls `read_payload` (`addons/fastapi/hooks/tdd-prove-red-py.py:125`): on invalid
  JSON it now reaches the lib's crash envelope (a PostToolUse systemMessage, never a gate) instead of exiting
  silently; on a non-UTF-8 locale it now reads the payload. No change to the prover itself.
- T10 (critic F3): DG39-DG42 never go through `aj_run`; a DG40/DG41 that passes today and after the fix is a
  case run through jq.
- T11 (critic F4): the R25 reds are observed under the pinned `:strict` encodings; a DG26-DG31/DG42 green on a578dfc
  means the pin is missing.
- T12 (critic F6): no case forces a failure inside a crash envelope; review reads the three new handlers' fallback
  (fixed ASCII envelope, `os._exit(0)`, nothing in it that can raise).

## Acceptance criteria (carried from the entry artifact)
- [ ] enforce-architecture: a Write/Edit whose `file_path` holds a lone surrogate (`\ud800`, sent raw in the JSON) and
      that breaks a rule (shared leaf → feature import; Next `"use client"` + `server-only` on Edit) gets `deny` with
      exit 0, never exit 1.
- [ ] Under `PYTHONIOENCODING=ascii`, each in-scope hook given a payload with non-ASCII content returns the same
      decision it returns without the variable (enforce-architecture deny, english-comments deny, no-any-type-py deny,
      enforce-backend-layers deny, tdd-freeze-tests-py on an approved case edit deny) — never an empty exit 0.
- [ ] An unforeseen exception inside enforce-architecture, english-comments or no-any-type-py (forced by a fixture)
      prints an `ask` naming the hook and the error, exit 0; under an auto record on CLAUDE_PROJECT_DIR it prints
      `deny` with a reason opening `auto mode — blocked stop:`.
- [ ] Every existing case of `test-hooks.sh` and the kit suites stays green; no decision text changes on valid input.

## Plan critic
- completeness: 92 (pass 1: 80)
- quality: 88 (pass 1: 68)
- surviving blockers: none (pass 1 F1/F2 fixed by rewrite; F3-F6 → Vigilance T10-T12, F5 closed in DG25)

## Gate
- 2026-12-19 arbiter go (auto; test-plan gate, kind: decision)
- Contract: as written (Contract gate, user go 2026-12-19; Kit release: go)
- Q1 crash-handler placement → one local copy per hook, fastapi `_ask_on_crash` shape, no shared module
- Q2 unforeseen-exception fixture → string `tool_input` payload (DG33-DG38), no stub module
- Q3 empty stdin → silent pass kept (DG39); invalid JSON → crash handler asks (DG40, DG41)
- Q4 health log of the crash envelope → no, out of scope
- Frozen cases to amend: none · Permission widening: none
- 2026-12-19 EXECUTE deviation: the three new crash notes keep the prefix `<hook>.py failed (<Kind>: <value>)`
  but end "this hook could not judge the call. If it repeats, rerun install.sh on this project, or /kit:init." —
  not the fastapi tail ("two kit versions"): english-comments and no-any-type-py import no kit module, and in
  enforce-architecture a crash is mostly a malformed payload (it does import project_config, whose drift the
  same install.sh / kit:init advice covers). Corrected after review round 1 (Minor M6). Each handler writes
  with `os.write(1, …)` and falls back to a fixed ASCII ask (`RAW_ASK`) when building the note fails (T3/T12).
- 2026-12-19 V8 release used on the first kit write (test-hooks.sh); the record is a released moi record from
  there: later kit writes asked one click.
