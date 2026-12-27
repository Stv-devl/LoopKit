# Spec: restart on a fresh context at phase boundaries
Token profile: economy
Validation: auto

Source: levers B1, B2 and L1 of `docs/measurements/token-context-audit-2026-12-21.md`.

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Quand une phase de la boucle se termine avec un contexte trop gros, on repart sur une session neuve à partir du handoff, au lieu de payer des relectures puis une compaction qui perd des informations. En auto, sous `./workflow.sh`, la purge se fait toute seule.

### Ce que ça touche
~~~
LoopKit/
├── workflow.py                            (~) redémarrage de phase, attente des agents, profil conservé — vérifié (workflow.py)
├── .claude/hooks/token-statusline.py      (~) taille du contexte en tokens, profil conservé — vérifié (.claude/hooks/token-statusline.py)
├── .claude/hooks/ ou .claude/scripts/     (+) petit script qui demande le redémarrage de phase — hypothèse
├── .claude/commands/loop/orchestrate.md   (~) quand demander le redémarrage, avertissement hors workflow.sh — vérifié (.claude/commands/loop/orchestrate.md)
├── .claude/rules/11-token-budget.md et son guide  (~) la règle et sa raison — vérifié (.claude/guides/11-token-budget.md)
├── .claude/hooks/test-workflow-contracts.sh       (~) nouveaux cas — vérifié (.claude/hooks/test-workflow-contracts.sh)
└── install.sh, kit-doctor.py, .gitignore  (~) nouveau marqueur à ignorer et à contrôler — hypothèse
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue.

### Pourquoi chaque ajout
- Script de demande de redémarrage : la session doit pouvoir le demander à une frontière de phase, sans écrire de fichier depuis le shell (critères 1 à 3).
- Alternative écartée : baisser seulement `autoCompactWindow`. Une ligne de réglage, mais la compaction perd des informations et peut tomber en plein milieu d'une phase.

### Comment tu testes
1. Lancer `./workflow.sh` sur une passe en auto et dépasser 200 000 tokens → à la fin de la phase, une session neuve reprend seule à la phase suivante.
2. Lancer `claude` sur une passe en `moi` dans les mêmes conditions → Claude te propose `/clear` puis `go` au moment de ta validation.
3. Lancer `claude` sur une passe en auto → un avertissement te dit que la purge automatique demande `./workflow.sh`, puis la passe continue sans s'arrêter.

## Objective
At a phase boundary with a large context, the loop continues in a fresh session on its handoff, by itself under `./workflow.sh`.

## Scope
- IN  : a phase-boundary restart above an absolute token threshold (default 200,000); the supervised, `moi` and `auto` behaviours below; B1 (token profile kept in both fallback handoffs); B2 (the supervisor no longer cuts running subagents on a context restart).
- OUT : changing `autoCompactWindow` (L0); restarting after `awaiting-merge` or `shipped` to chain the next feature; the Codex relay on a usage limit or an exhausted API retry; clearing the context of a `claude` started without the supervisor; the other levers (C2, C4-C6, L2-L6).

## Data model
none

## Custom backend
NONE — kit tooling only.

## Front surface
none

## Acceptance criteria
- [ ] 1. Under `./workflow.sh`, when a phase has passed its gate, its handoff has just been refreshed and the context is above the threshold, the session ends and a fresh one opens on that handoff, in `moi` and in `auto`, with nothing typed by the user.
- [ ] 2. Below the threshold, or with a missing or stale handoff, no phase-boundary restart happens, and the reason is printed.
- [ ] 3. The restarted session resumes at the recorded phase with the same model, effort, permission flags and validation mode; no gate already passed is asked again.
- [ ] 4. Phase-boundary restarts do not count toward the limit of two saturation restarts. Two in a row on the same handoff phase never happen: the second is refused, so a pass cannot restart in a loop.
- [ ] 5. Without the supervisor, in `moi`: above the threshold, at a gate where the user already answers, the loop proposes `/clear` then `go`. It never adds a stop of its own.
- [ ] 6. Without the supervisor, in `auto`: the loop never stops for this. The Contract gate says once that the automatic purge needs `./workflow.sh`.
- [ ] 7. B1: a fallback handoff written by `workflow.py` or `token-statusline.py` carries the profile recorded in the pass's own artifacts. A `critical` pass still arms its security audit after such a restart. With no recorded profile, the handoff says it is unknown instead of `economy`.
- [ ] 8. B2: on a context restart (phase boundary or saturation), the supervisor waits for running subagents to finish before it ends the session. The wait is bounded, and a timeout is printed.
- [ ] 9. A blocked loop record still prevents any restart, and a usage limit still never restarts Claude.
- [ ] 10. The threshold is declared in one place, or `/kit:doctor` checks that its copies agree. New runtime markers are git-ignored and never installed or copied to a worktree.

## Business logic to cover
- The decision to restart: threshold, handoff freshness, supervised or not, repeated phase.
- The supervisor's handling of a phase restart next to a saturation, a usage limit and a blocked record.
- The profile carried by both fallback handoffs, including when none is recorded.
- The wait for running subagents, including its timeout.

## Open questions for research
- Does the status line payload expose the context size in tokens, or only a percentage?
- How can the supervisor know reliably that a subagent is still running?
- Which gates are safe boundaries in `auto`, where `loop-record.py` holds the mode?
- Does any restart path drop the loop record, and so lose `auto`?
