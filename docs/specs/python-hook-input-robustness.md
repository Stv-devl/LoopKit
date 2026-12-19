# Spec: python-hook-input-robustness
Token profile: economy
Validation: auto

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Un hook Python qui garde les écritures de l'agent ne doit jamais finir sans décision : ni sur un chemin
bizarre (surrogate isolé), ni sur un terminal qui n'est pas en UTF-8, ni sur une erreur imprévue. Dans
ces cas il demande (ou bloque en auto), il ne laisse plus passer l'écriture.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/
│   ├── enforce-architecture.py   (~) stdin lu en octets UTF-8, open() du chemin protégé, gestionnaire de crash qui demande — vérifié (.claude/hooks/enforce-architecture.py:125, :282 ; pas de sys.excepthook)
│   ├── english-comments.py       (~) même traitement (PreToolUse Write|Edit, stdin :414, pas de gestionnaire de crash) — vérifié (.claude/hooks/english-comments.py:4, :414)
│   └── test-hooks.sh             (~) cas : surrogate dans le chemin, PYTHONIOENCODING=ascii avec contenu accentué, crash forcé — hypothèse
└── addons/fastapi/hooks/
    ├── enforce-backend-layers.py (~) stdin en octets UTF-8 (déjà un gestionnaire de crash) — vérifié (addons/fastapi/hooks/enforce-backend-layers.py:65, :143)
    ├── no-any-type-py.py         (~) stdin en octets UTF-8, gestionnaire de crash qui demande — vérifié (addons/fastapi/hooks/no-any-type-py.py:134, pas de sys.excepthook)
    └── tdd_py_lib.py             (~) read_payload en octets UTF-8 (sert tdd-freeze-tests-py, tdd-require-red-py) — hypothèse
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- Gestionnaire de crash dans enforce-architecture, english-comments, no-any-type-py : critère « une exception imprévue demande, jamais exit 1 ».
- Alternative écartée : corriger seulement les deux sites signalés (open, stdin) — une autre exception imprévue finirait encore en exit 1.

### Comment tu testes
1. Écrire `src/components/a\ud800.tsx` qui importe une feature → refus (exit 0), plus de crash.
2. Même écriture avec un `é` dans le contenu sous `PYTHONIOENCODING=ascii` → refus, plus de passage silencieux.
3. Sous un record auto, une erreur imprévue dans un de ces hooks → `auto mode — blocked stop:` ; sans record → la demande.

## Objective
Every Python PreToolUse guard hook ends with a decision on any input: odd paths, a non-UTF-8 stdin or stdout,
or an unforeseen exception ask (deny `auto mode — blocked stop:` under an auto record) instead of exit 1 or a
silent pass.

## Scope
- IN : the Python PreToolUse guard hooks — `.claude/hooks/enforce-architecture.py`, `.claude/hooks/english-comments.py`,
  `addons/fastapi/hooks/enforce-backend-layers.py`, `no-any-type-py.py`, `tdd-freeze-tests-py.py`, `tdd-require-red-py.py`
  and their `tdd_py_lib.py`: stdin read as bytes decoded UTF-8 whatever the locale; a tool-input path with a lone
  surrogate handled (no uncaught ValueError on open/stat); a crash handler (`sys.excepthook`) where none exists, that
  asks, and denies `auto mode — blocked stop:` when the auto record is proven on CLAUDE_PROJECT_DIR (as the fastapi
  `_ask_on_crash` already does); decisions keep being written as UTF-8 bytes with `errors="replace"`.
- OUT : the PostToolUse prover `tdd-prove-red-py.py` (reports, never gates); kit scripts (`kit-*.py`), `loop-record.py`,
  `next-feature-on-clear.py`, `token-statusline.py`, `project_config.py`, `shell_targets.py`; the bash hooks; the other
  auto-asks-leak follow-ups (R20-R22, Minors); deduplicating the `_auto_blocked` copies (R6) unless research shows a
  shared helper is the only clean way.

## Data model
none

## Custom backend
NONE — kit hooks only.

## Front surface
none (no user surface).

## Acceptance criteria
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

## Business logic to cover
- Payload reading: UTF-8 bytes decoded regardless of the locale; invalid bytes or lone surrogates never abort the hook.
- Path handling: a path the filesystem cannot encode is treated as unreadable (today's degraded or deny path), not a crash.
- Crash envelope: ask by default, blocked stop under a proven auto record, never exit 1; a failure inside the envelope
  itself still prints the raw ask.
