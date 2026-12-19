# Research: python-hook-input-robustness   (entry: docs/specs/python-hook-input-robustness.md)
Token profile: economy

H = `.claude/hooks`, F = `addons/fastapi/hooks`. One explorer, read-only, nothing run (2026-12-19).

## Pattern to follow
- The fastapi crash handler: `F/enforce-backend-layers.py:29-45` `_auto_blocked()` (hook-guarded.sh beside the hook,
  else `$CLAUDE_PROJECT_DIR/.claude/hooks`; `bash -c 'source "$1"; cwk_auto_mode "$2"'`, timeout 2, any failure False)
  and `:48-62` `_ask_on_crash` (note "<name> failed (<Kind>: <value>); … Restore them: rerun install.sh … or /kit:init",
  ask, or deny `auto mode — blocked stop: ` under auto; UTF-8 bytes `errors="replace"`; `os._exit(0)`), installed
  unconditionally at `:65` before the lib import. Same in `F/tdd-require-red-py.py:40,57`, `F/tdd-freeze-tests-py.py:61,78`.
- `F/tdd_py_lib.py:44-75` `_crash_envelope`, installed only when `_excepthook_replaceable()`; `prove-red` names get a
  systemMessage. Neither envelope writes a health line.
- `H/enforce-architecture.py:222-237` already has `_auto_blocked` (module level, `subprocess` imported at `:31`) used by
  `done()` `:240-248`; no crash handler.

## Wiring points
- Core: `.claude/settings.json:129-136` — english-comments.py and enforce-architecture.py, PreToolUse Write|Edit, timeout 5.
- Fastapi: `install.sh:544-558` `add_py_hooks` — no-any-type-py, enforce-backend-layers, tdd-require-red-py,
  tdd-freeze-tests-py PreToolUse timeout 5 (prove-red Post 180, `:537-541`). `install.sh:971-975` copies every F/*.py
  except `test_*`, plus H/project_config.py and H/hook-guarded.sh, into the project's `.claude/hooks`.

## Reusable
- `_auto_blocked` (5 copies: H/enforce-architecture.py:222, F/enforce-backend-layers.py:29, F/tdd-require-red-py.py:21,
  F/tdd-freeze-tests-py.py:42, F/tdd_py_lib.py:26) and `_ask_on_crash` (3 copies) — reuse the shape, not a new design.
- Decision writers are already encoding-safe: enforce-architecture `decide()` `:207-213` and tdd_py_lib `_emit`
  `:184-189` / `_crash_envelope` `:61` (UTF-8 `replace`); english-comments `deny()` `:238`, no-any-type-py `deny()` `:97`,
  tdd_py_lib `deny()` `:1212-1224` print ASCII `json.dumps` — none can raise on output.
- Test helpers: `aj_run` (test-hooks.sh:8462, takes `VAR=val`), `project_hook_probe` (:1574, raw stdin — needed for a
  lone surrogate, jq would replace it), `dg_addon` (:6546, stub/old variants), `pv_addon` (:2389), `semantic_verdict` (:51).

## Blast radius
- stdin reads with a silent pass on any decode failure (R25 root cause — the stdin decode, not stdout):
  H/enforce-architecture.py:282-284, H/english-comments.py:414-416, F/enforce-backend-layers.py:143-145,
  F/no-any-type-py.py:134-136 (`except Exception: sys.exit(0)`), F/tdd_py_lib.py:237-241 `read_payload` (returns `{}`;
  callers F/tdd-require-red-py.py:66-69 and F/tdd-freeze-tests-py.py:375-379 then exit 0). Nothing reads `sys.stdin.buffer`.
- Filesystem on a tool-input path: H/enforce-architecture.py:125 `open()` catches `(OSError, UnicodeDecodeError)` only —
  a lone surrogate raises UnicodeEncodeError → exit 1 (Edit + Next marker only, `:308-309`). english-comments,
  enforce-backend-layers, no-any-type-py: string-only on the path. F/tdd_py_lib.py `_git` `:586-587` catches
  `(OSError, SubprocessError)` only → a surrogate path in subprocess args escapes to the excepthook (asks, not silent).
  F/tdd_py_lib.py:622 `os.path.realpath` (loop-record reader) does not catch ValueError.
- No excepthook and no try around `main()`: enforce-architecture (`main()` `:280`, call `:394-395`; `:196`
  `CLIENT.update(client["module"]…)` outside any try), english-comments (`:412`, `:602-603`), no-any-type-py (`:158-159`).
- Stdout consumers: test-hooks.sh `semantic_verdict`, test-install.sh:1024 (jq on `permissionDecision`). kit-doctor
  reads `.kit-health.jsonl`, not stdout. test-install.sh:725-733 pins the installed tdd_py_lib.py byte-identical to F's.
- Sizes: enforce-architecture 395, english-comments 603, enforce-backend-layers 207, no-any-type-py 159, tdd-freeze 529,
  tdd-require-red 133, tdd_py_lib 1224 lines. kit-doctor.py:975-981 lists tdd_py_lib.py, hook-guarded.sh,
  project_config.py as shared libs (NON_HOOKS).

## Live DB state
n/a

## External surface
n/a

## Écarts avec la vue
- mineur — « enforce-architecture … open() du chemin protégé » → the open() only runs on an Edit in a Next project
  (`H/enforce-architecture.py:125`, reached `:308-309`); a Write with a surrogate path already denies (DG24 green).
- mineur — « Comment tu testes 1 : Écrire src/components/a\ud800.tsx … plus de crash » → already true since auto-asks-leak
  (DG24); the remaining crash is the Edit + Next shape (AC1's second example).
- mineur — « test-hooks.sh (~) cas » → english-comments has no case in test-hooks.sh at all (grep count 0): its fixture
  is new, not an added case.
- Écarts majeurs : aucun.

## Traps (points of vigilance for the review)
- T1: the stdin read must decode the bytes as UTF-8 whatever the locale (`sys.stdin.buffer.read().decode("utf-8", …)`):
  under `PYTHONIOENCODING=ascii` today every in-scope hook passes silently on a non-ASCII payload.
- T2: a malformed payload must stay a pass where it is one today only if it is genuinely "no input" (empty stdin);
  invalid JSON or a non-object payload (list, null, `tool_input` a string) currently crashes 4 hooks outside any try
  (enforce-architecture `:286`, english-comments `:417-419`, no-any-type-py after `:134`, enforce-backend-layers after
  `:147`) — with a crash handler that becomes an ask, never exit 1.
- T3: the crash handler is installed before any import that can fail (as F does at `:65`), wrapped so a failure inside
  it still prints the raw ask; `os._exit(0)` after the envelope.
- T4: no decision text changes on valid input (existing PV/AJ/DG cases unchanged).
- T5: `_auto_blocked` reads auto from `CLAUDE_PROJECT_DIR` only (known limit, as hook-lib); never a crash in it.
- T6: tdd-freeze `isfile(abs_test)` False on a surrogate path → exit 0 is the "new test file" pass, correct (such a
  file cannot exist on disk); not a silent allow of a frozen file.
- T7: tdd_py_lib.py stays byte-identical between F and an install (test-install.sh:725-733); the fastapi hooks
  stay importable beside an older lib (the `_ask_on_crash` copies exist for that).
- T8: hook timeout 5 s: the crash path adds at most one `_auto_blocked` probe (2 s).

## Open questions
- Q1: Crash-handler placement for enforce-architecture, english-comments, no-any-type-py — one local copy per file
  (the existing pattern, spec OUT on dedup), or a new shared module copied by install.sh? Default: local copies.
- Q2: Fixture to force an unforeseen exception in those three hooks — a non-object JSON payload (no file copied,
  reaches code outside any try: enforce-architecture `:286`, english-comments `:417`, no-any-type-py after `:134`), or a
  stub module beside a copied hook (project_config.py / tokenize.py)? Default: the non-object payload.
- Q3: Empty stdin (zero bytes) — keep today's silent pass (no tool input to judge), while invalid UTF-8 or invalid JSON
  becomes an ask? Default: yes.
- Q4: Do the health logs record the crash ask/deny (no envelope writes one today)? Default: no, out of scope.
