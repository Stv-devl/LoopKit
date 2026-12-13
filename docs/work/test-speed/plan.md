# Plan: test-speed — pass B   (entry: docs/specs/test-speed.md · research: docs/work/test-speed/research.md · design: n/a)
Token profile: critical
Base: 989855b

Pass A's plan: `git show 989855b:docs/work/test-speed/plan.md`.

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Dès le début de la review, la suite complète du kit (~12 min) tourne en fond sur l'arbre
relu, avec une empreinte de cet arbre. Au ship, si rien n'a bougé depuis et que c'était vert,
on réutilise le résultat au lieu de relancer 12 min ; sinon on relance comme aujourd'hui.

### Ce que ça touche
~~~
LoopKit/
├── .claude/
│   ├── hooks/
│   │   ├── kit-fullset.py              (+) empreinte de l'arbre, lancement en fond, décision « réutilisé ou relancé »
│   │   ├── test-fullset.sh             (+) prouve chaque cas de relance (modif, fichier nouveau, rouge, en cours…)
│   │   ├── kit-doctor.py               (~) connaît le nouveau script et son fichier de résultat
│   │   └── test-workflow-contracts.sh  (~) épingle les nouvelles règles review / ship
│   ├── scripts/
│   │   └── kit-track.py                (~) ne recopie pas le fichier de résultat d'un worktree
│   ├── commands/loop/
│   │   ├── review.md                   (~) lance la suite complète en fond au début de la review
│   │   ├── orchestrate.md              (~) la relance après chaque lot de corrections
│   │   └── ship.md                     (~) réutilise ou relance, et le dit
│   ├── overlays/commands/loop/
│   │   └── ship.md                     (~) déclare kit-suites.sh comme suite complète en fond
│   └── settings.json                   (~) autorise le script et sa suite sans demande
├── templates/overlays/commands/loop/
│   └── ship.md                         (~) la case « suite complète en fond », vide par défaut pour un projet installé
├── .gitignore                          (~) le fichier de résultat n'est jamais versionné
├── install.sh                          (~) ces autorisations restent propres au kit
└── .github/workflows/kit-ci.yml        (~) la CI joue la nouvelle suite
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
| Table | Colonne | Statut |
| --- | --- | --- |
Aucune modification, aucune table lue (outillage du kit seulement).

### Pourquoi chaque ajout
- `kit-fullset.py` : critères « réutilise seulement si vert et même empreinte » et « le résumé dit reused ou ran ».
- `test-fullset.sh` : critère « un cas prouve une relance pour chaque situation » + « un fichier ignoré ne change pas l'empreinte ».
- empreinte sans `docs/work/` : la review écrit elle-même dans `docs/work/<slug>/` (routes, follow-ups, attempts) ; sans cette exclusion, la réutilisation n'arriverait jamais. Aucune suite ne lit `docs/work/` (vérifié).
- relance après un lot de corrections : sinon aucun gain sur une passe qui a eu des corrections (la passe A en a eu 2).
- Alternative écartée : brancher aussi les projets installés (vitest) — le gain y est faible et la suite en fond se battrait avec l'e2e lancé au même moment ; ici seul le kit déclare une suite en fond, un projet peut l'activer plus tard par la même case d'overlay.

### Comment tu testes
1. Sur une passe du kit : à la review, une commande `kit-fullset.py run -- .claude/scripts/kit-suites.sh` part en fond.
2. Au ship sans rien changer → la ligne `kit-fullset: reused (<empreinte>)` en moins d'une seconde.
3. Modifier un fichier du kit puis ship → `kit-fullset: ran (fingerprint changed)` et les 12 min habituelles.

## Skips
- DB : SKIP — no data model (spec `Data model: none`).
- Backend : SKIP — kit tooling only (spec `Custom backend: NONE`).
- Front / UI : SKIP — no app UI; Impeccable n/a.
- Installed projects : not wired — no target overlay declares `background-full-set`; the slot is generic, opt-in (open question 1).
- Splitting `run_shell_guard_cases` / CI twice per push / pass A follow-ups : out of this pass (follow-ups.md).

## Write chain (sequential)
No `utils`/`mapper`/`repository`/`services` layer: the test-first matcher does not apply. Kit
convention (as pass A): the suite is written first and observed red, then the script.

1. **RED** — write `.claude/hooks/test-fullset.sh` (FS1-FS24, mode 100755) per `## Test plan`;
   run it: every case red with `kit-fullset.py missing` (a guard, no crash, in seconds). Paste the
   red output into the handoff.
2. **GREEN** — write `.claude/hooks/kit-fullset.py` per `## Contracts` (Python 3, stdlib only,
   `python3 -I`, mode 100755). FS1-FS24 green. `ruff check --select E4,E7,E9,F` clean (kit-lint).
3. **Registration** — `.gitignore` (record + lock, beside `:68-69`); `kit-doctor.py` `NON_HOOKS`
   (`kit-fullset.py`, `test-fullset.sh`) and `RUNTIME_PATHS` (`:964-968`, record + lock);
   `kit-track.py` `SKIP_NAMES` (`:37`, record + lock, as `.loop-record.json`/`.lock`).
   `test-install.sh`, `test-kit-doctor.sh`, `test-kit-track.sh` green.
4. **CI** — `kit-ci.yml` `suites` job: one `run: .claude/hooks/test-fullset.sh` step, before any
   pin is run (TS5, at the end of `test-workflow-contracts.sh`, is red without it and the file stops
   at its first failure). `kit-lint.sh` clean.
5. **Prompts** — the slot line, in the PK16 form, goes in `ship.md` only, beside `extra-gates`
   (`ship.md:74`): `**Project slot `background-full-set`** — `## background-full-set` in
   `.claude/overlays/commands/loop/ship.md`; absent → none.` + the ship rule (gate form, `Gates:`
   line, attempts pass). `templates/overlays/commands/loop/ship.md` gets `## background-full-set`
   (an opt-in note: absent or empty → none), so PK16 holds both ways. `review.md` (before stage 1)
   and `orchestrate.md` (Phase 5, once a fix batch landed) name ship's slot by name, with no slot
   line of their own. Kit overlay: new `## background-full-set` section, `extra-gates` note
   rewritten (the line `.claude/scripts/kit-suites.sh` stays, TS2). Then TS6; PK16 green.
6. **Settings + install** — 5 allow entries in `.claude/settings.json` (guarded: asks), the same 5
   in `install.sh` `RETIRED_ALLOWS`. TS7. `test-workflow-contracts.sh` green.
7. **Suites touched** — `test-fullset.sh`, `test-workflow-contracts.sh`, `test-kit-doctor.sh`,
   `test-install.sh`, `test-kit-track.sh`, `kit-lint.sh`, through `kit-suites.sh --only …`. The full
   set runs once, at ship.
8. **Refactor** — under green `test-fullset.sh`, no case edited.

## Parallel lots (inside this track, same tree)
none — fully sequential (steps 5-6 both touch `test-workflow-contracts.sh`; step 2 needs step 1).

## Track isolation
- Worktree: none, single track — branch `feat/test-speed` off `main` (989855b) at EXECUTE.
- Shared foundations touched: `.claude/settings.json`, `install.sh`, `.gitignore`,
  `.github/workflows/kit-ci.yml`, `.claude/hooks/test-workflow-contracts.sh` — no other kit pass
  beside this one until merged.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/test-fullset.sh | Create | FS1-FS24 on scratch git repos with a stub command |
| .claude/hooks/kit-fullset.py | Create | `fingerprint`, `run`, `gate` (Contracts) |
| .claude/hooks/kit-doctor.py | Edit | `NON_HOOKS` += script + suite; `RUNTIME_PATHS` += record + lock |
| .claude/scripts/kit-track.py | Edit | `SKIP_NAMES` += record + lock |
| .gitignore | Edit | `.claude/.fullset-record.json`, `.claude/.fullset-record.lock` |
| .claude/commands/loop/review.md | Edit | names ship's slot `background-full-set`: start at review start, background, never waited on (no slot line) |
| .claude/commands/loop/orchestrate.md | Edit | Phase 5: restart it once a fix batch has landed (names ship's slot, no slot line) |
| .claude/commands/loop/ship.md | Edit | the slot line `background-full-set` (PK16 form) + gate rule; `Gates:` line |
| .claude/overlays/commands/loop/ship.md | Edit | `## background-full-set` = `.claude/scripts/kit-suites.sh`; extra-gates note |
| templates/overlays/commands/loop/ship.md | Edit | `## background-full-set` opt-in note (PK16 both ways) |
| .claude/hooks/test-workflow-contracts.sh | Edit | TS6, TS7 |
| .claude/settings.json | Edit | 5 allow entries (below) |
| install.sh | Edit | the same 3 in `RETIRED_ALLOWS` |
| .github/workflows/kit-ci.yml | Edit | `suites` job step for `test-fullset.sh` |

Permission widening:
Bash(python3 .claude/hooks/kit-fullset.py fingerprint)
Bash(python3 .claude/hooks/kit-fullset.py run -- .claude/scripts/kit-suites.sh)
Bash(python3 .claude/hooks/kit-fullset.py gate -- .claude/scripts/kit-suites.sh)
Bash(bash .claude/hooks/test-fullset.sh)
Bash(bash .claude/hooks/test-fullset.sh *)

## Contracts

**`python3 .claude/hooks/kit-fullset.py <subcommand>`** — root: `git rev-parse --show-toplevel`
from the cwd (a worktree fingerprints itself); not in a git tree → stderr usage line, exit 2.
Record: `<root>/.claude/.fullset-record.json`, written mkstemp-in-dir + `os.replace` under an
`flock` on `<root>/.claude/.fullset-record.lock` (`loop-record.py:154-165`, `:285-300` pattern).

- `fingerprint` → prints one lowercase sha256 hex line, exit 0. Input, in this order, each part a
  `git ls-files --stage -z` listing with every entry under `docs/work/` and the two record paths
  dropped:
  1. `index:` the real index, read through git (`git ls-files --stage`, so a linked worktree's
     index is found by git, never by opening `.git/index`; no write);
  2. `worktree:` a temp index (`GIT_INDEX_FILE` in a TemporaryDirectory) built by `read-tree HEAD`
     (`--empty` with no commit) then `git add -A` — never a copy of the real index, so no
     assume-unchanged / skip-worktree bit hides an edit (`snapshot_tree` pattern). Honours
     `.gitignore`; writes loose objects only, never the real index or a ref.
  Identical trees → identical hex; a tracked edit, a staged-only change, or a new untracked
  non-ignored file → different hex; an ignored file, a change under `docs/work/`, or the record →
  same hex.
- **Ownership of a run.** Each `run` draws a `run_id` (uuid4). The command starts in its own
  session (`start_new_session=True`), so its pid is its process-group id; the record holds that
  `pid` and its `pid_start` (field 22 of `/proc/<pid>/stat`). A record's run is **live and ours**
  only if `/proc/<pid>/stat` exists and its start time equals `pid_start`; any other pid (dead, or
  reused by an unrelated process) is never signalled. Field 22 is read after the last `)` of the
  stat line (a command name may hold spaces). No `/proc` (a non-Linux host) → no run is ever ours,
  nothing is stopped (reuse stays safe through `run_id`); the kit and its CI run on Linux.
  **Stopping a live run**: TERM to its group, up to 20 s (longer than `kit-suites.sh`'s own 12 s
  reaping), then KILL. The lock is held only to read or replace the record, never across a stop
  wait or a command run, so an old `run` can always write its end.
- **Fields per state** (all states: `version`, `run_id` str, `cmd` list of str, `state`, `pid` int,
  `pid_start` int — `0` when there is no `/proc`, never matching a live run —, `start` 64-hex, `started` str): `running` needs nothing more; `stopped` needs
  `exit` int; `done` needs `exit` int, `end` 64-hex, `ended` str. Any other `state` value →
  `partial record`.
- `run -- <cmd> [args…]` → first stops a live run of the current record (read under the lock, the
  stop wait outside it) (one full
  set at a time on one tree). Writes `{"version": 1, "run_id", "cmd": [...], "state": "running",
  "pid", "pid_start", "start": <fp>, "started": <iso>}`; runs the command with cwd = root, its
  stdout/stderr passed through unchanged. On the command's end, under the lock, and **only if the
  record still holds its own `run_id`** (a later run's record is never overwritten): computes `end`
  and writes `state: "done"`, `exit`, `end`, `ended` — or `state: "stopped"` when the command died
  by signal N or `run` itself got SIGTERM/SIGINT/SIGHUP (then it stops the command as above).
  Exit: the command's exit code; 128+N on a signal death or a stop. No `--` or no command →
  usage, exit 2, nothing run, no record.
- `gate -- <cmd> [args…]` → reads the record under the lock. **Reuse iff** it parses, `version`
  is 1, every field its `state` needs is present and typed, `cmd` equals this argv, `state` is
  `done`, `exit` is 0, `start` == `end` == the current fingerprint → prints
  `kit-fullset: reused (<first 12 hex>)`, exit 0, the command NOT run. Otherwise the reason, first
  match in this order: `no record` · `unreadable record` (not JSON, or not an object) · `partial
  record` (parses, but `version` ≠ 1 or a field its `state` needs is missing or mistyped) · `other
  command` · `still running` · `stopped` · `red (exit <n>)` · `tree moved during the run` ·
  `fingerprint changed`. Then behaves exactly as `run` (stops a live run of ours, writes its own
  record) and ends with `kit-fullset: ran (<reason>) — exit <n>`, exiting with the command's
  exit code.
- Unknown subcommand → usage, exit 2. Never retries a command. Never deletes the record except by
  replacing it.

**Slot `background-full-set`** — declared once, in `ship.md`, beside `extra-gates`, in the PK16
form: `**Project slot `background-full-set`** — `## background-full-set` in
`.claude/overlays/commands/loop/ship.md`; absent → none.` followed by the rule **the section holds
exactly one command** (one line in a ```bash fence) — one record per tree, and `run`/`gate` stop
any live run of ours: a second command would stop the first. `templates/overlays/commands/loop/ship.md`
carries `## background-full-set` with an opt-in note written as an HTML comment (`<!-- Optional:
exactly one command … -->`, never a FILL marker, so kit-doctor's fill check stays quiet in targets),
so PK16 holds both ways and an installed project can opt in later. Installed projects today: none,
nothing below applies.
- `review.md`, before the stage 1 launch, names ship's slot by name (no slot line of its own): for
  each command, `python3 .claude/hooks/kit-fullset.py run -- <command>` with `run_in_background`,
  alone in its own Bash call; never waited on, never polled; its notification is ignored (the
  record is what ship reads).
- `orchestrate.md` Phase 5, same reference by name: once a fix batch has landed (implementer or
  Codex returned), start it again the same way, before the round + 1 reviewers (`run` stops the
  previous live run first).
- `ship.md` step 1: a command listed in both `extra-gates` and `background-full-set` runs as
  `python3 .claude/hooks/kit-fullset.py gate -- <command>` (in the batch, background as the
  overlay says); its exit is the gate's. `Gates:` line: `<command>: reused (<fp>) | ran (<reason>)`.
  A reused green records `pass` on that gate's attempts key, as a green run does.

## Test plan (gate — validated by the user before EXECUTE)

Test-first (front/backend layers): **none** — no `utils`/`mapper`/`repository`/`services` file.
Kit convention: `test-fullset.sh` written first and observed red (write chain step 1). The plan
corrects nothing: no reproduction case.

### Test-first by kit convention — `.claude/hooks/test-fullset.sh` (new)
Fixtures: a git-initialised scratch repo per case (`mkrepo` pattern, `test-pr-assets.sh:67-78`),
whose first commit holds `.gitignore` (`node_modules/`, `ran.log`), `a.txt` and the stub command
`./stub.sh` (all three committed, so a clone has them). The stub appends one line to `ran.log`
(ignored, outside the fingerprint), sleeps `$STUB_SLEEP` seconds (default 0) with a unique marker
in its argv, and exits with `$STUB_EXIT` (default 0). The script under test is called as
`python3 -I <kit>/.claude/hooks/kit-fullset.py` with cwd = the scratch repo. A record is
hand-written into the fixture's `.claude/.fullset-record.json` only where a case says so, with every field its state needs
(`## Contracts`, "Fields per state") unless the case is about a missing one. Every
wait on a background process is a bounded poll (≤15 s), never an open `wait`.

**Core behaviour — the fingerprint**
- [ ] FS1 two `fingerprint` calls on an untouched repo print the same 64-hex line, and a clone of it prints the same line
- [ ] FS2 an unstaged edit to `a.txt` changes the fingerprint, also when `a.txt` is marked `--assume-unchanged` in the real index
- [ ] FS3 a staged-only change (edit `a.txt`, `git add`, restore the worktree file from HEAD) changes the fingerprint
- [ ] FS4 a new untracked non-ignored file `b.txt` changes the fingerprint
- [ ] FS5 a new file under `node_modules/` (ignored) leaves the fingerprint unchanged
- [ ] FS6 a new or edited file under `docs/work/x/` leaves the fingerprint unchanged
- [ ] FS7 `fingerprint` leaves the real index byte-identical (sha256 of `git rev-parse --git-path index` before = after) and creates no ref; it also prints a 64-hex line in a repo with no commit and in a linked worktree (`git worktree add`)

**Core behaviour — reuse**
- [ ] FS8 `run -- ./stub.sh` then `gate -- ./stub.sh` on the same tree → gate prints `kit-fullset: reused (<12 hex>)`, exit 0, and `ran.log` holds exactly one line (the stub ran once)
- [ ] FS9 after a green `run`, each of a tracked unstaged edit, a staged-only change and a new untracked file (three repos) → `gate` prints `kit-fullset: ran (fingerprint changed) — exit 0` and `ran.log` has two lines
- [ ] FS10 a gate's own run records a reusable result: a second `gate` right after FS9's prints `reused`

**Business rules — the exit code is the command's**
- [ ] FS11 `gate -- ./stub.sh` with `STUB_EXIT=1` and no record exits 1, prints `kit-fullset: ran (no record) — exit 1`, and leaves a record with `"exit": 1`; a second `gate` (stub still red) prints `ran (red (exit 1))` and exits 1
- [ ] FS12 a red `run` (`STUB_EXIT=1`) exits 1; then `gate` with the stub green prints `ran (red (exit 1))` and exits 0

**Business rules — every other record state runs**
- [ ] FS13 no record → `ran (no record)`; a record holding `{` → `ran (unreadable record)`; each runs the stub once
- [ ] FS14 a record that parses but is partial — `"state": "done"` with no `end` and no `exit`, and separately one with `"version": 2` — → `ran (partial record)`, the stub runs once each time
- [ ] FS15 a `run` of a sleeping stub sent TERM leaves a record with `"state": "stopped"` and exits 143; then `gate` prints `ran (stopped)` and runs the stub once
- [ ] FS16 a run still in progress (`run` of a sleeping stub started in the background) → `gate` prints `ran (still running)`; afterwards no process of the first stub remains, the first `run` exited 143, and the record is the gate's own (`done`, its exit), not the first run's
- [ ] FS17 a hand-written `running` record whose pid is dead → `ran (still running)`, the stub runs once
- [ ] FS18 a hand-written `running` record naming a live unrelated process (a `sleep 300` started by the test, with a wrong `pid_start`) → `ran (still running)`, the stub runs once, and that `sleep` is still alive afterwards (then the test stops it)
- [ ] FS19 a stub that edits `a.txt` while it runs → the record's `start` ≠ `end` → `gate` prints `ran (tree moved during the run)`
- [ ] FS20 a record for `./stub.sh` then `gate -- ./stub.sh --other` → `ran (other command)`
- [ ] FS21 the record file itself is untracked and NOT ignored in the fixture, yet `fingerprint` before and after a `run` is equal (the record never invalidates itself)
- [ ] FS22 a second `run` started while a first `run` of a sleeping stub is live stops the first (first `run` exits 143, its stub gone) before its own stub starts

**Edge cases — the interface**
- [ ] FS23 `run` and `gate` with no `--` or no command, an unknown subcommand, and a cwd outside any git repo each exit 2 with a usage line on stderr, run nothing and write no record
- [ ] FS24 a `run` of a sleeping stub whose record is overwritten by a hand-written `done` record (run_id `hand-written-1`) while it runs ends exit 0 and leaves that record untouched (the end write is guarded by `run_id`)

### Test-after — `.claude/hooks/test-workflow-contracts.sh` (pins, outside the freeze)
- TS6 `ship.md` says the slot `background-full-set` holds exactly one command, and `templates/overlays/commands/loop/ship.md` `## background-full-set` holds the `exactly one command` note; `review.md` names the slot `background-full-set` and the form `python3 .claude/hooks/kit-fullset.py run --` with `run_in_background` before its stage 1 launch; `orchestrate.md` Phase 5 restarts it after a fix batch; `ship.md` holds the slot line, names `python3 .claude/hooks/kit-fullset.py gate --`, the `reused (` / `ran (` wording on its `Gates:` line, and the sentence that a reused green records `pass` on the gate's attempts key; the kit overlay has `## background-full-set` holding the line `.claude/scripts/kit-suites.sh`
- TS7 `.claude/settings.json` allows the 5 widening entries; `install.sh` `RETIRED_ALLOWS` holds them; neither holds a `kit-fullset.py …*)` wildcard (review S1); the target prompt allows (`HP_KIT`) hold none; `.gitignore` ignores `.claude/.fullset-record.json` and `.claude/.fullset-record.lock`
- Untouched and expected green: TS1-TS5 (TS5 needs the CI step of write-chain step 4), PK16 (slot line in ship.md + template section), K4c, NC4/NC6, PK21, AMC11/11.2/20.4/23.5, T8, T13, AMC13.

### Measured, not a case (handoff)
- One real kit pass through review → ship on this branch's own ship: the `Gates:` line shows `reused` or `ran (<reason>)` — whichever happened, reported as is.

## Vigilance (carried from research)
- Review writes tracked `docs/work/<slug>/` files: the fingerprint drops all of `docs/work/` (FS6) — a deliberate narrowing of the spec's "exact tree", taken at the plan gate; check no kit suite reads the real `docs/work/` (grep at plan time: none) — review re-checks for the diff. A future suite that reads it would reuse stale greens.
- Staged vs worktree: both the real index and the worktree are hashed (FS3); the worktree part never copies the real index, so assume-unchanged hides nothing (FS2); the index is read through git, so a linked worktree works (FS7).
- The record never dirties the tree and never invalidates itself (FS21), lives in an ignored `.claude/` file, atomic write under a lock.
- Runs write into the real tree (`.claude/.tdd-red/`, `.kit-health.jsonl`): ignored → no effect; any non-ignored write during the run → `tree moved during the run` (FS19), never a reuse. Known limit: a tree that changes and returns to the same content during one run (A → B → A) is not caught by start == end.
- One full set at a time on one tree: `run` and `gate` stop a live run of ours first (FS16, FS22); kit-suites.sh's TERM trap (pass A) reaps its jobs within the 20 s grace.
- The slot holds exactly one command (TS6): two would stop each other through the one record.
- The template's opt-in note is an HTML comment, never a FILL marker; its edit gives targets with an edited ship overlay a `ship.md.new` on the next install (expected, `seed_overlays`).
- `/proc` ownership is Linux-only: elsewhere nothing is ever stopped; the lock never spans a wait (FS16, FS22 within their 15 s poll).
- Only our own process is ever signalled: pid + `/proc` start time (FS18); a late end write never overwrites a newer record (`run_id`, FS24 — FS16 does not prove it, review T1).
- Restart: a session restarted mid-review finds a `running` record with a dead pid (FS17) or a live run of ours (FS16) — both run.
- e2e contention: no slot in installed projects → no background vitest beside Playwright.
- Attempts: a reused green records `pass` on the gate key (pinned in TS6).
- The gate's exit is the command's: a red full set never yields exit 0 (FS11).
- Fence parsers: the ship gate fence stays the first bash block after `### 1. Gates`; no new `pnpm` line (kit-doctor `:494`, `:630`).
- Ship step 4 edits `.tdd-unfrozen` after the gates: the gate decision is taken at step 1, as today.
- Runner ROOT = script location: the slot command is relative to the tree's root (`run`/`gate` use cwd = root).
- `kit-fullset.py` writes only its record and lock (both ignored) and loose git objects; review checks no real-index write (FS7).
- The command's output passes through unchanged so `kit-suites.sh` lines stay readable in the ship log.

- Plan-critic pass 3 Minors, applied in the plan, review checks them: M1 the stop wait is outside the lock in `run` too; M2 `pid_start` is `0` without `/proc`; M3 TS6 pins the template note.

## Acceptance criteria (carried from the entry artifact)
Pass B
- [ ] Ship reuses a background result only when green and fingerprint-equal; a
      case each proves a rerun for: a tracked edit, a staged-only edit, a new
      untracked file, a red result, a missing / partial / malformed record, a run
      still in progress.
- [ ] An ignored file (e.g. under `node_modules/`) does not change the
      fingerprint; a non-ignored untracked file does.
- [ ] The ship summary says which it did: `reused (<fingerprint>)` or `ran`.

## Plan critic
- completeness: 94
- quality: 88
- surviving blockers: none
- passes: 1 rewrite (F1 F2 F3 Q1 Q2) · 2 rewrite (N1) · 3 clear (M1-M3 vigilance)

## Gate
- 2026-12-13 go (test plan FS1-FS23, frozen cases to amend: none)
- Contract: as written
- widening Bash(python3 .claude/hooks/kit-fullset.py *) → go
- widening Bash(bash .claude/hooks/test-fullset.sh) → go
- widening Bash(bash .claude/hooks/test-fullset.sh *) → go
- Q1 kit or installed → kit only; generic slot, empty by default, opt-in later
- Q2 fingerprint exclusion → all of `docs/work/` (FS6)
- Q3 start time → before the stage 1 reviewers (no e2e in the kit)
- Q4 after a fix batch → restart on the fixed tree (orchestrate.md Phase 5)
- Q5 run still in progress at ship → stop it, then run (FS16)
- Q6 attempts → a reused green records `pass` on the gate key
- amended 2026-12-13 FS18: setup line `[[ "$(<"/proc/$SP/comm")" == sleep ]] || fail …` → bounded poll until `/proc/$SP/comm` is `sleep` (race with setsid's exec; assertions unchanged; user yes)
- widening Bash(python3 .claude/hooks/kit-fullset.py *) → replaced 2026-12-13 (review S1: it ran any command unguarded) by: widening Bash(python3 .claude/hooks/kit-fullset.py fingerprint) → go; widening Bash(python3 .claude/hooks/kit-fullset.py run -- .claude/scripts/kit-suites.sh) → go; widening Bash(python3 .claude/hooks/kit-fullset.py gate -- .claude/scripts/kit-suites.sh) → go
- amended 2026-12-13 FS14: setup `mkrec done …` → `mkrec "done" …` twice (shellcheck SC1010; same argv, no behaviour change)
- amended 2026-12-13 FS24 added (review T1, run_id guard), floor 23 → 24 — a pure insertion (review fix reproduction case), no existing case edited
