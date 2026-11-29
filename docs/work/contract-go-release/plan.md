# Plan: the contract go lifts a V8 stop, a widening is asked once   (entry: docs/specs/contract-go-release.md · research: docs/work/contract-go-release/research.md · design: n/a)
Token profile: critical
Base: 8b965bd

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Une passe en `auto` qui touche du code du kit ne s'arrête plus sur V8 en te laissant une commande à taper. Au Contract gate, une 2e question « Kit release » : si tu réponds `go`, le premier refus V8 lève le blocage une seule fois, et la passe continue en `moi`.
Un blocked stop sans ce go se lève dans une nouvelle session : l'agent te pose une question oui/non « Release », et c'est ta réponse elle-même qui lève le blocage, sans commande. Un ajout de permission prévu par le plan t'est demandé une fois, en oui/non.

### Ce que ça touche
~~~
LoopKit/
├── .claude/
│   ├── hooks/
│   │   ├── loop-record.py                    (~) lit tes réponses « Kit release » et « Release », lève le blocage
│   │   ├── protect-files.sh                  (~) sur un refus V8 pré-autorisé : lève et dit de réessayer
│   │   ├── test-hooks.sh                     (~) les cas AM75-AM90
│   │   └── test-workflow-contracts.sh        (~) les cas AMC26.x, et 5 contrôles existants reformulés
│   ├── commands/loop/
│   │   ├── orchestrate.md                    (~) questions « Kit release » et « Release », élargissement à EXECUTE
│   │   ├── plan.md                           (~) bloc `Permission widening:` et sa question au gate
│   │   └── ship.md                           (~) le PR nomme chaque élargissement
│   └── agents/
│       └── github.md                         (~) « Where to look » nomme chaque élargissement, définition du record levé
├── workflow.py                               (~) sur un record bloqué : ouvre une session sur le handoff, qui te pose « Release »
├── README.md                                 (~) la reprise d'un blocage
└── docs/
    ├── Claude_Workflows.md                   (~) le mode auto : la levée par ton go
    └── specs/auto-mode.md                    (~) V8 et la levée par le contract go
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, tables lues : aucune (outillage du kit).

### Pourquoi chaque ajout
- La question « Kit release » au Contract gate : critères 1 et 3. La pré-autorisation vient de ta réponse, jamais d'un texte écrit par l'agent.
- L'opération `v8_release` dans loop-record.py : critères 1 et 4. Elle ne joue qu'une seule fois, seulement sur V8, jamais sur un record déjà bloqué.
- La question « Release », lue par le hook : critère 2. Elle évite toute commande à taper. La commande `--release` du shell reste exactement comme aujourd'hui.
- Le bloc `Permission widening:` : critères 5 et 6.
- Alternative écartée : laisser `--release` lancé par l'agent demander un clic au lieu d'être refusé. Le critic a montré que l'agent pourrait alors lever son propre blocage sur une demande à laquelle personne ne répond. C'est refusé : seule ta réponse lève le blocage.
- Autre alternative écartée : rester en `auto` après la levée. Ça élargirait ce qui tourne sans toi.

### Comment tu testes
1. Lance une passe `auto` dont la recherche touche `.claude/hooks/`. Au Contract gate, réponds `as written`, puis `go` à « Kit release ». À la première écriture du kit, l'agent dit que le blocage est levé par ton go et réessaie. Claude Code te demande un clic, et la passe continue en `moi`.
2. Même passe, mais réponds `no` à « Kit release » : elle s'arrête en blocked stop. Relance `./workflow.sh` comme d'habitude. Il ouvre une seule session sur le handoff de la passe, et cette session te pose « Release » oui/non avant toute autre chose. Tu réponds oui et la passe reprend en `moi`, sans rien taper d'autre.
3. Prends un plan qui ajoute une entrée allow. Au gate du plan, une question « Widening » go/refuse apparaît. À EXECUTE, si Claude Code refuse l'édition, l'agent te repose un oui/non, jamais une commande.

## Skips
- DB : SKIP — no data.
- Interface : SKIP — no screen.
- The shell twin of V8 (`GUARD_AUTO_DENY`, prevent-destructive-commands.sh:649-666) : SKIP. A shell touch of kit code in `auto` (`chmod`, `git mv`) stays a blocked stop, lifted by the `Release` yes; the release covers the Write/Edit V8 deny only. A follow-up records it.
- The shell `--release` rule (prevent-destructive-commands.sh:975-979) : unchanged, as the entry says.
- Recording K2 by hook (research Q5) : SKIP. The agent writes the widening go into `## Gate`; the edit itself still asks (guarded path in `moi`; in `auto`, V8 then this release).
- The pre-existing lifts by `post_plan_go` / `post_contract_go` (research T7) : follow-up.

## Write chain (sequential)
1. `.claude/hooks/test-hooks.sh`:
   - a helper `lp_ask2 <cwd> <h1> <q1> <a1> <h2> <q2> <a2> [event]`: two questions, both answers in `tool_input.answers` and `tool_response.answers`, keyed by question text;
   - an `am_tree` variant `kitlike`: `install.sh` and `addons/` in the tree, `CLAUDE_PROJECT_DIR` set to it;
   - cases AM75-AM90 below.

   Run it alone. Expect red on AM75, AM79, AM80, AM80.2, AM81, AM82, AM84.2, AM86 and AM87: the behaviour or the text does not exist yet. The pins are green at once: AM76-AM78, AM83, AM84, AM85, AM88, AM89 and AM90.
2. `.claude/hooks/loop-record.py`, until AM75-AM81 and AM84-AM87 are green:
   - Constants `RELEASE_HEADER = "Kit release"` and `LIFT_HEADER = "Release"`, both added to `pre_ask`'s headers, so a pre-filled answer is denied, and so is an unreadable input that names them.
   - `post_contract_go`: once the auto record is built, `gate_answer(data, RELEASE_HEADER)` on the same input. The text's first line must be exactly `Kit release — docs/work/<slug>/research.md`, with the contract go's slug, and the answer exactly `go`. Then the record gets `v8_release: {"at", "tool_use_id"}`. Any other answer, slug or shape: no key.
   - `post_release_go`, a new PostToolUse branch for header `Release`, through `gate_answer` (main thread only). The text's first line is exactly `Release — docs/work/<slug>/handoff.md`, the answer exactly `yes`, the record is v1 with `blocked` true and the same `slug`. Then the same release as `--release`. Anything else: nothing written.
   - A shared helper `release_in_place(tree, record)` holds today's body of `release_record`: the comment-out of verdict-only `.tdd-unfrozen` lines, `blocked`/`blocked_at` popped, `v8_release` popped, `mode = "moi"`, `released_at`. `release_record`, `post_release_go` and the op all call it, under `locked`.
   - The stdin op `{"loop_record_op": "v8_release", "path", "abs"}` in `main`, next to `guarded`, with the tree resolved the way `guarded` resolves it. Under `locked`, it acts only when:
     - the record is v1;
     - `auto_mode` holds;
     - `blocked` is absent;
     - `v8_release` is a dict.

     It then pops `v8_release`, runs `release_in_place` and exits 0. Otherwise it writes nothing and exits 1.
3. `.claude/hooks/protect-files.sh`, the V8 `denied` branch (:248-250), until AM80-AM82, AM89 are green:
   - **The release:** the branch releases only when all three hold:
     - the record holds a `v8_release` object (jq);
     - it has no `blocked`;
     - the path would ask in `moi`, so not `cwk_installed && cwk_is_kit_code` (checked on the name and the real path, as at :262-268).

     It then pipes the op (pattern `pf_ledger`). On exit 0 it denies with `auto mode — released by your contract go: $REL is not written in auto mode (docs/specs/auto-mode.md V8). The loop record is now a released moi record, its ledger kept: retry this same write, it asks you once as in moi.`
   - **Every other case** gets the V8 deny `auto mode — blocked stop: $REL is not written in auto mode (docs/specs/auto-mode.md V8); a pass that needs it ends in a blocked stop, which the user lifts with one yes/no (Release) in a new session.`
4. Prompts first, then contracts. The AMC26.x cases and the reworded checks are written first and observed red.
   - **orchestrate.md:**
     - Phase 1 Contract gate:
       - When to ask: research names a path of the V8 `denied` class (`cwk_auto_class`: every `CWK_AUTO_DENIED` path and all kit code, installed kit prompts included), or the spec or research names a permission widening.
       - The question: the same `AskUserQuestion` carries a second question, header `Kit release`, options `go` / `no`, never pre-filled. Its text opens with exactly `Kit release — docs/work/<slug>/research.md`, then each widening named by the spec or research, one exact entry per line, then one line saying the go lifts the first V8 stop once and the pass then continues in `moi`, with each later kit write asking one click.
     - Blocked stop paragraph:
       - a V8 deny that says `released by your contract go` is not a blocked stop: `retry the same write`;
       - after it, `loop-record.py --mode` prints `moi`, and every later gate is the user's;
       - the run that blocked never asks `Release` itself: it ends the turn, and the next `./workflow.sh` opens the session that asks it.
     - Phase 0 step 2: `blocked` → stop before any phase and write nothing. Ask one question, header `Release`, options `yes` / `no`, whose text opens with exactly `Release — docs/work/<slug>/handoff.md`. The user's `yes` releases the record as `loop-record.py --release` would, and the pass resumes in `moi`. Never tell the user to type a command, and never relay the shell guard's `--release` deny text.
     - L47 and L85: the lift is the user's, either the `Release` yes or the user's own `loop-record.py --release`. `in their own terminal` appears nowhere in the file.
     - Phase 4: a planned widening is written as the exact entry the gate recorded, citing it. If Claude Code refuses it, ask one yes/no (`AskUserQuestion`, header `Widening`); on yes, the same Edit again. Never a shell command handed back.
   - **plan.md:**
     - Template: a `Permission widening:` line right under the `## Files` table: `none`, or one exact allow entry per line.
     - Step 7: after the Frozen block and a blank line, the parsed text carries `Permission widening:` and its lines.
     - When the block is not `none`, a second question in the same call, header `Widening`, options `go` / `refuse`, its answer recorded in `## Gate` as `widening <entry> → go|refuse`.
     - In `auto`, a widening is never the arbiter's. One listed in the Contract gate's `Kit release` text is covered by that go; one not listed there is a blocked stop.
   - **github.md:**
     - `Where to look` names every permission widening by its exact entry.
     - The released-record definition, :110-111: lifted by the user's `Release` yes, by `loop-record.py --release`, or by the contract go on a V8 stop.
   - **ship.md:**
     - 4bis-PR step 2: a clause naming each permission widening.
     - :225: the lift is the user's, either the `Release` yes or the user's own `loop-record.py --release`.
5. `workflow.py` (the launcher), then the remaining docs:
   - First launch on a blocked record (`refuse_if_blocked` at `main`'s start):
     - the record carries a string `slug` and `docs/work/<slug>/handoff.md` exists → exactly one Claude session, with the arguments `restart_arguments` builds and `/loop:orchestrate docs/work/<slug>/handoff.md` (its Phase 0 step 2 asks `Release`). Its status is returned, with no saturation restart and no Codex relay after it. stderr: `[workflow] loop record blocked (<at>): the session opens on docs/work/<slug>/handoff.md and asks you one yes/no (Release).`;
     - no slug or no handoff → refused as today, exit 2, stderr: `… start ./workflow.sh "/loop:orchestrate docs/work/<slug>/handoff.md": it asks you one yes/no (Release).`
   - A record blocked during a session (saturation restart, Codex relay) is still refused, exit 2. stderr: `… run ./workflow.sh again: the new session asks you one yes/no (Release).`
   - README.md:119-122, docs/specs/auto-mode.md:36-39 and :64, and docs/Claude_Workflows.md (auto section): the contract-go release and the `Release` yes/no, opened by `./workflow.sh`.
   - In these docs, avoid `gate go lifts the mark` and `a new gate go` (AMC24).
6. Gates: test-hooks, workflow contracts, test-install, kit-lint, kit-doctor, test-kit-doctor, rules floor, and every other kit-ci suite.

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: the loop record and the guard hooks, which every pass reads. No other kit pass runs beside this one until it merges.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/hooks/loop-record.py` | Edit | `Kit release` → `v8_release`; `Release` → release; `release_in_place`; stdin op; `pre_ask` headers |
| `.claude/hooks/protect-files.sh` | Edit | V8 deny → release when pre-authorised and the path asks in moi; new deny text |
| `.claude/hooks/test-hooks.sh` | Edit | `lp_ask2`, `am_tree kitlike`, AM75-AM90 |
| `.claude/hooks/test-workflow-contracts.sh` | Edit | AMC26.x; AMC20.3, AMC24.3, WF-B pins (:234, :247, :255) reworded |
| `.claude/commands/loop/orchestrate.md` | Edit | Kit release, Release, Phase 4 widening, the lift without a typed command |
| `.claude/commands/loop/plan.md` | Edit | `Permission widening:` template and gate question |
| `.claude/commands/loop/ship.md` | Edit | PR names each widening |
| `.claude/agents/github.md` | Edit | `Where to look` widening; released-record definition |
| `workflow.py` | Edit | a blocked record opens one session on its handoff (Release), messages |
| `README.md` | Edit | the lift of a blocked stop |
| `docs/Claude_Workflows.md` | Edit | the auto section |
| `docs/specs/auto-mode.md` | Edit | V8 and the contract-go release |

Permission widening: none

## Contracts
- **Contract gate `AskUserQuestion` (auto, V8-class paths or a widening named):**
  - Question 1 is unchanged.
  - Question 2: header `Kit release`, line 1 `Kit release — docs/work/<slug>/research.md`, then the widening entries; answers `go` | `no`.
- **Fresh-session lift:** header `Release`, line 1 `Release — docs/work/<slug>/handoff.md`, answers `yes` | `no`. The hook releases on `yes` when the record is blocked with that slug.
- **Record key:** `v8_release: {"at": <iso>, "tool_use_id": <str>}`. Written only by `post_contract_go`, from the `Kit release` answer `go`. Removed by the op.
- **Stdin op:** `{"loop_record_op": "v8_release", "path": <rel>, "abs": <abs>}` exits 0 when released and 1 when nothing is done.
- **A released record:**
  - `mode: "moi"` and `released_at` set;
  - no `v8_release` and no `blocked`;
  - `.tdd-unfrozen` handled as `--release` does;
  - every other key byte-equal: `contract_go`, `verdicts`, `guarded`, `rows`, `branch`, `base`, `base_sha`, `barrier`.
- **V8 deny texts:**
  - released: `auto mode — released by your contract go: … retry this same write …`;
  - not released: `auto mode — blocked stop: … which the user lifts with one yes/no (Release) in a new session.`, with no `python3` in it.
- **plan.md:** `Permission widening:` then `none` | `<exact allow entry>` lines. The gate question has header `Widening`, answers `go` | `refuse`.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — none
There is no TS or Python service layer. The kit's hooks are tested by fixture suites: test-after files, not frozen.

### Test-after — `.claude/hooks/test-hooks.sh` (bash fixtures, AM family)
**Core behaviour**
- [ ] AM75 *(red)* `lp_ask2`: Contract gate `as written`, plus `Kit release` `go` (line 1 `Kit release — docs/work/s1/research.md`): the record has `mode: auto` and a `v8_release` object holding `at` and `tool_use_id`.
- [ ] AM80 *(red)* `am_tree kitlike` auto record with `v8_release`, Write `.claude/hooks/x.sh`:
  - the deny contains `released by your contract go` and `retry this same write`;
  - `loop-record.py --mode` then prints `moi`;
  - the record has `released_at`, and neither `v8_release` nor `blocked`;
  - `contract_go`, `verdicts`, `guarded`, `rows`, `branch`, `base`, `base_sha` equal their values before (jq).
- [ ] AM80.2 *(red)* same, with a verdict-only `.tdd-unfrozen` line and a row-backed line seeded: after the V8 release the file content equals AM63.2's (verdict-only line commented, row-backed kept).
- [ ] AM81 *(red)* after AM80, a second Write to `.claude/hooks/x.sh`: no `auto mode` deny; the decision is the moi guarded ask.
- [ ] AM86 *(red)* blocked auto record (slug s1) holding a `v8_release` object, `lp_ask` header `Release`, line 1 `Release — docs/work/s1/handoff.md`, answer `yes`, main thread:
  - `--mode` prints `moi`;
  - `released_at` is set, `blocked`, `blocked_at` and `v8_release` are gone, every other key is equal.
**Business rules**
- [ ] AM76 *(pin)* `Kit release` answered `no`, or any text other than exactly `go`: auto record written, no `v8_release`.
- [ ] AM77 *(pin)* `Kit release` line 1 naming another slug (`docs/work/s2/research.md`), or missing: no `v8_release`.
- [ ] AM78 *(pin)* the AM75 input carrying `agent_id`: no record, no `v8_release`.
- [ ] AM79 *(red)* PreToolUse AskUserQuestion with only a `Kit release` question and `answers` set: deny `never pre-filled`; the same for only a `Release` question.
- [ ] AM87 *(pin)* `Release` refused:
  - answered `no`, line 1 naming another slug, `agent_id` set, or on an unblocked auto record: record byte-identical;
  - the blocked record stays blocked.
- [ ] AM84 *(pin)* the stdin op on an auto record without `v8_release`: nothing written, record byte-identical.
- [ ] AM84.2 *(red)* the op exits 1 and leaves the record byte-identical on each forged record:
  - `v8_release: true` (not an object);
  - a moi record holding a `v8_release` object;
  - an auto record on another branch (HEAD ≠ `branch`).
**Edge cases**
- [ ] AM82 *(red)* auto record without `v8_release`, Write `.claude/hooks/x.sh`: the deny has `one yes/no (Release) in a new session` and lacks `python3`; record byte-identical.
- [ ] AM83 *(pin)* blocked auto record with `v8_release`, Write `.claude/hooks/x.sh`: a V8 blocked-stop deny; record still `blocked`, `v8_release` still there, byte-identical.
- [ ] AM85 *(pin)* auto record with `v8_release`, Edit `.claude/.tdd-unfrozen` adding a line with no ledgered verdict: today's `auto mode — blocked stop:` deny for that path (protect-files.sh:469); record byte-identical (V8 only).
- [ ] AM88 *(pin)* blocked tree a18b: `python3 .claude/hooks/loop-record.py --release; git push`, `python3 -I .claude/hooks/loop-record.py --release`, `env python3 .claude/hooks/loop-record.py --release` and `python3 /abs/.claude/hooks/loop-record.py --release` are each denied. AM18.r and AM18.r1 unchanged (deny).
- [ ] AM89 *(pin)* installed-shaped `am_tree` (default, no install.sh/addons) with `v8_release`, Write `.claude/hooks/x.sh`: a V8 blocked-stop deny, no release; record byte-identical.
- [ ] AM90 *(pin)* `python3 .claude/hooks/loop-record.py < op.json` with a `v8_release` op: deny (AM18 shape), record byte-identical.

### Test-after — `.claude/hooks/test-workflow-contracts.sh` (prompt contracts, AMC26)
- [ ] AMC26.1 *(red)* orchestrate.md's Contract gate block: in order `Contract (validated by this go)` → `` header `Kit release` `` → `Kit release — docs/work/<slug>/research.md`, plus `` `go` / `no` `` and `each widening`. AMC3 and PK71.6/6b stay green.
- [ ] AMC26.2 *(red)* orchestrate.md's Blocked stop section has `released by your contract go`, `retry the same write` and `every later gate is the user's`.
- [ ] AMC26.3 *(red)* orchestrate.md's Phase 0 step 2 block has `` header `Release` `` and `Release — docs/work/<slug>/handoff.md`. The whole file lacks `in their own terminal`. AMC25.3 stays green.
- [ ] AMC26.4 *(red)* orchestrate.md Phase 4 has `` header `Widening` `` and `never a shell command handed back`.
- [ ] AMC26.5 *(red)* plan.md:
  - in the template, in order `## Files` → `Permission widening:` → `## Contracts`;
  - step 7, in order `Frozen cases to amend:` → `Permission widening:`, plus `` header `Widening` ``, `` `go` / `refuse` ``, `widening <entry> → go|refuse` and `not listed there asks the user once in moi after a `Kit release` go, and is a blocked stop without one`;
  - the loop at :1434-1436 stays green.
- [ ] AMC26.6 *(red)* github.md `Where to look` and ship.md step 2 each have `permission widening`. github.md's released-record definition has `` `Release` yes ``. pr_order (PK32/AMC10) is unchanged.
- [ ] AMC26.7 *(red)* README.md lacks `in your own terminal` and has `one yes/no`. auto-mode.md has `released by your contract go`. Claude_Workflows.md has `Kit release`. AMC23.2-4, AMC24, AMC24.2, AMC25.5/5b stay green.
- [ ] AMC20.3 *(reworded)*: `only the user's \`loop-record.py --release\` lifts it` → `only the user lifts it`.
- [ ] AMC24.3 *(reworded)*: README `you take over by running \`python3 .claude/hooks/loop-record.py --release\`` → README `you take over by answering yes to the \`Release\` question`.
- [ ] WF-B1, WF-B4, WF-B5 *(reworded, red)* (:234, :247, :255): the stderr grep moves from `loop-record.py --release` to `one yes/no (Release)`. WF-B1's record has no slug, so it is still refused, exit 2, no session.
- [ ] WF-B6 *(red)* blocked record `{"version":1,"slug":"feat","blocked":true,…}` with `docs/work/feat/handoff.md`:
  - exactly one claude call, whose arguments end with `/loop:orchestrate docs/work/feat/handoff.md`;
  - exit 0, the session's status (a fall-through to the refusal exits 2);
  - stderr has `one yes/no (Release)`;
  - with `say-limit` set, no codex call.
- [ ] WF-B7 *(red)* the same record without `docs/work/feat/handoff.md` (nor `handoff-codex.md`): exit 2, no session, stderr has `loop-record.py --release`.
- [ ] WF-B7b *(red)* the same record with slug `../x` and a `docs/work/../x/handoff.md` present: exit 2, no session.
- [ ] AMC26.8 *(red)* ship.md lacks `only the user's \`python3 .claude/hooks/loop-record.py --release\` lifts it`. auto-mode.md has `` `Release` `` near F8b. README has `./workflow.sh` in its blocked-stop paragraph.

## Vigilance (carried from research)
- T1: the op refuses a record holding `blocked` (AM83).
- T2: `v8_release` comes only from `gate_answer(…, "Kit release")`: main thread, `tool_response` first, never the question text alone (AM77, AM78), never pre-filled (AM79). The same holds for `Release` (AM79, AM87).
- T3: question 1 of the Contract gate keeps line 2 `Validation: auto` and the answer `as written` (PK71.6b, AMC3 green).
- T4: single use. The op pops `v8_release` (AM80), and `KEPT_ON_PLAN_GO` does not gain it.
- T5: after the release, kit writes ask in moi (AM81). No allow is added.
- T6: the shell guard still denies every hand-run `loop-record.py` form other than the exact five (AM88, AM90). The `--release` rule is unchanged.
- T7: the pre-existing lifts by `post_plan_go`/`post_contract_go` go to a follow-up.
- T8: `release_in_place` sets `mode: moi` and `released_at` together, and does the `.tdd-unfrozen` comment-out (AM80.2).
- T9: the plan-go `Permission widening:` block comes after a blank line (AMC26.5; parse_rows untouched).
- T10: `pre_ask` covers `Kit release` and `Release` (AM79). `Widening` writes no record and grants nothing: the edit still asks.
- T11: the rules floor stays at 518/520, since no rule or CLAUDE.md line is added. github.md's order is unchanged.
- T12: in `auto`, `.claude/settings.json` is V8 `denied`, so a planned widening needs the `Kit release` go, and needs to be listed in its text.
- Installed project: the release never fires on kit code that stays denied in moi (AM89).
- (critic pass 2)
  - M1: ship.md:225 and auto-mode.md:64 no longer name `--release` as the only lift (AMC26.8).
  - V1: the shell guard's `--release` deny text is unchanged, and orchestrate says never relay it.
  - V2: the run that blocked never asks `Release`.
  - V3: AM87 is a pin.
  - V4: `release_in_place` pops `v8_release` (AM86).
- The launcher opens a blocked record's session only on its own handoff, once: no restart and no Codex relay after it (WF-B6). That session runs no phase before the `Release` answer (Phase 0 step 2).
- (critic pass 3, resolved at EXECUTE)
  - F2: "refuses to launch" is rewritten in README:120, auto-mode.md:36 and orchestrate.md:84, and AMC26.8 checks that none of the three keeps it.
  - F9: the Pour toi line for workflow.py says the launcher opens one session on the blocked record's handoff.
  - Q1: WF-B6 also asserts exit 0 (the session's status), so a fall-through to the refusal (exit 2) fails. The saturation bullet is dropped: sup_err removes `saturated-once`.
  - Q2: Phase 0 step 2's blocked check runs first, before step 0 (closing check) and step 1 (small pipeline), whenever `--mode` prints `blocked`. AMC26.3 pins `before step 0`.
  - Q3: the no-slug/no-handoff refusal names the user's own `loop-record.py --release` as the one remaining lift; no command is invented. WF-B7 greps `--release`. `handoff-codex.md` is accepted too (HANDOFF_NAMES).
  - Q4: the launcher accepts only a slug matching `^[a-z0-9][a-z0-9.-]*$`, else it refuses. WF-B7b uses slug `../x`: refused, no session.
  - Q5: the WF-B rewordings and WF-B6/B7 land in step 5 with workflow.py, not in step 4.
  - Q6: the Blocked stop text carries both `only the user lifts it` and `only the user's`.
  - Q7: accepted. After the Release yes the session runs without the launcher's restart; at saturation the handoff checkpoint stands, and the next `./workflow.sh` resumes it. Named in the PR.
  - Q8: AMC26.8 reads auto-mode.md through `section` between `F8b` and the next `F` heading.
- The `Release` hook is a new lift path. It lifts only a blocked record, of the same slug, on the user's main-thread `yes`. The PR names it under `Where to look`.

## Acceptance criteria (carried from the entry artifact)
- [ ] With an auto record whose contract go carried the kit-code line, a V8-denied Write produces two results:
  - the deny text says the stop is lifted by the contract go;
  - `loop-record.py --mode` then prints `moi`, the record holds `released_at`, and the ledger is unchanged.
- [ ] The same V8 deny with an auto record without that line leaves the record blocked-eligible exactly as today. Its deny text asks one yes/no and names no command to type.
- [ ] The pre-authorisation is written only from the user's answer to a main-thread `Contract gate`, never from a pre-filled answer, a subagent or a Bash call. A forged record key alone is not enough (the hook checks it the way it checks the contract go).
- [ ] The release is single-use and V8-only: any other blocked-stop cause on the same record behaves as today.
- [ ] `plan.md`'s template and `/loop:plan` step 7 carry `Permission widening:`. The moi gate asks it as its own question, and contract checks pin the wording and its place.
- [ ] orchestrate (EXECUTE) and the github PR template say that a refused widening is asked as a yes/no and never handed back as a command, and that the PR names it. Contract checks pin both.
- [ ] Kit gates are green: kit-lint, test-hooks, workflow contracts, test-install, kit-doctor, rules floor.

## Plan critic
- pass 1: completeness 62, quality 55. 8 Majors, rewrite.
- pass 2: completeness 88, quality 84. 1 Major (N1), rewrite.
- pass 3: completeness 90, quality 82. N1 fixed, 10 Minors in Vigilance.
- surviving blockers: none

## Gate
- 2026-11-29 go (user, moi). Frozen cases to amend: none. Permission widening: none.
- Contract: as written, with two readings the user validated:
  - the pre-authorisation is a second question, `Kit release`;
  - the blocked-stop lift is the `Release` answer read by a hook, and `--release` is unchanged.
- Q1 pre-authorisation → second question `Kit release` (AM75-AM79)
- Q2 blocked record → never released by V8 (AM83)
- Q3 kit writes after the release → one click each, no allow (AM81)
- Q4 lift of a blocked stop → `Release` hook, opened by ./workflow.sh (AM86, AM87, WF-B6); no handoff → the message names `--release` (WF-B7)
- Q5 widening go → written to `## Gate` by the agent, not by a hook
- Q6 pre-existing lifts by a new plan or contract go → follow-up
- 2026-11-29 review BLOCKED 3/3 (T1: WF-B6's exit status depends on a timing race). The user chose "corrige puis ship": a 4th attempt limited to WF-B6. The fake traps INT to a fixed status, proven by 50 runs in parallel, then ship. The PR names it.
