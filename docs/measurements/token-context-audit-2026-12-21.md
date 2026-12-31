# Audit tokens et contexte — 2026-12-21

Statut : **à relire, puis choisir** (section 1). Rien n'est modifié dans le kit ni dans les réglages.
Regroupe `token-audit-2026-12-21.md` (où part l'argent, leviers L et bugs B) et `context-audit-2026-12-21.md` (ce qui remplit le contexte, leviers C). Les identifiants d'origine sont conservés.

**En bref**

- La session principale (Opus) pèse 56 % du coût EcoCrew, surtout en relectures et écritures de cache.
- L'auto-compaction plafonne le contexte vers 368k : les seuils 90/95/97 et le redémarrage propre ne servent jamais.
- `CLAUDE.md`, les guides et les skills du kit ne pèsent pas trop. Ce qui pèse : le bloc « règles + mémoire » recopié dans chaque agent, puis les commandes `/loop:*`, qui restent en contexte et reviennent après chaque compaction.

## 1. Ton choix

Gains estimés en part du coût total (leviers C : gains maximums, en part du coût EcoCrew). Ils se recoupent en partie : **ne pas les additionner**. À confirmer par `kit-measure` après chaque passe.

Coche ce que tu retiens et indique l'ordre (1, 2, 3…).

### Hors kit (réglages et mémoire)

| Choix | # | Levier | Gain estimé |
| --- | --- | --- | ---: |
| [x] | C1 | Raccourcir `MEMORY.md` — fait le 2026-12-26 (LoopKit et EcoCrew) | ~3 % |
| [x] | C4 | Couper skills et connecteurs inutiles au projet — fait le 2026-12-31 (LoopKit seul), premier tour mesuré de 51 349 à 41 985 tokens (-18 %) | ~2-4 % |
| [ ] | L0 | Test : baisser `autoCompactWindow` | à mesurer |

### Passes kit (moi)

| Choix | # | Levier | Gain estimé |
| --- | --- | --- | ---: |
| [x] | B1 + B2 + L1 | Redémarrage aux frontières de phase — fusionné le 2026-12-27 (PR #71), gain à mesurer | 10-15 % |
| [x] | L7 + B3 | Remettre la mesure d'aplomb — fait le 2026-12-27 | 0 % (outil) |
| [ ] | L2 | GREEN test-first à `implementer`, en A/B | 4-8 % |
| [x] | L3 = C3 | Alléger les prompts `/loop:*` — fait le 2026-12-29 (branche `feat/lean-loop-prompts`), gain à mesurer | 3-6 % (audit tokens), ~2-3 % (audit contexte) |
| [x] | C6 | Couper dans les règles, **avant C2** — fusionné le 2026-12-27 (PR #72), gain à mesurer | jusqu'à ~3,5 % |
| [x] | C2 | Agents sans le bloc fixe — `arbiter` fusionné le 2026-12-28 (PR #74), sept autres faits le 2026-12-29 (branche `feat/lean-agents-context`), gain à mesurer | 2-3 % (estimation corrigée, ~5 % avant) |
| [x] | C5 | `07-backend.md` à la demande, et erreur sur les lignes `@` — fait le 2026-12-30 (branche `feat/small-token-pass`), gain à mesurer sur EcoCrew après réinstallation | ~1 % |
| [x] | L4 | Effort de la session découplé de `critical` — fait le 2026-12-30 (branche `feat/small-token-pass`) ; gain nul pour qui ne tape jamais `--critical`, `workflow.py` était déjà en medium | 2-4 % annoncés, 0 % sans `--critical` |
| [ ] | L5 | `test-writer` neuf par couche — **justification à revoir**, voir section 6 | 2-4 % annoncés, non confirmés |
| [ ] | L6 | Reviewers avec moins de tours | 2-3 % |

### Décision à part

- [ ] agent-ia : confirmer ou retirer `critical` pour les prochaines stories

Notes :

## 2. Détail des leviers

### Hors kit

- **C1 — `MEMORY.md`** (LoopKit et EcoCrew) : retirer de l'index les PR fusionnées et closes, garder les fichiers de détail.
- **C4 — Skills et connecteurs** : `skillOverrides`, `disableClaudeAiConnectors`, `deniedMcpServers`, dans `.claude/settings.local.json`. `syncClaudeAiSkills: false` écarté : il peut supprimer les skills synchronisés de tous les projets. Environ 80 % de la liste des skills ne vient pas du kit.
- **L0 — `autoCompactWindow`** : baisser la valeur (par ex. 250k), mesurer une semaine, revenir en arrière si besoin. Une ligne de réglage, modifiée avec ton accord. La compaction perd des informations : à surveiller.

### Passes kit

- **L1 — Redémarrage aux frontières de phase** (inclut B1 et B2) : la session lève le marqueur juste après un rafraîchissement du handoff, au-dessus d'un seuil en tokens absolus. Ces redémarrages ne comptent pas dans le plafond de 2. Le superviseur redémarre aussi après `awaiting-merge`/`shipped`. Qualité meilleure : le handoff est conçu pour ça, et un long contexte dégrade le modèle.
- **L7 — Mesure** : corriger B3, compter les couches (reprises) plutôt que les fichiers d'agent. `kit-measure.py` serait aussi l'endroit où intégrer la mesure par bloc de contexte.
- **L2 — GREEN à `implementer`** (Sonnet) : toujours lui confier le GREEN des couches test-first, avec un A/B sur une feature. Qualité protégée par les tests gelés et le RED prouvé. Sur LoopKit, la route Codex échoue (bwrap), donc tout reste sur Opus.
- **L3 = C3 — Prompts `/loop:*`** : `orchestrate.md` (501 lignes), `plan.md` (441), `ship.md` (401), `review.md` (335). Mettre les branches rares (small, release, captures PR) dans des fichiers lus à la demande. Qualité neutre. **Fait (2026-12-29)** : huit fichiers dans `.claude/guides/loop/`, et une passe normale lit 80 366 octets au lieu de 107 171 (-25,0 %) ; avec un écran à regarder, -19 %. Mesures : `docs/work/lean-loop-prompts/proof.md`.
- **C6 — Couper dans les règles** : détail en section 3. À faire avant C2, qu'il recoupe en partie : plus sûr, et utile aussi à la session principale.
- **C2 — Agents sans le bloc fixe** : `omitClaudeMd: true` sur `arbiter`, `verifier`, `github`, `plan-critic`, `e2e-tester`, `story-critic`, `story-writer`. Essai sur `arbiter` seul d'abord. À tester : l'option retire-t-elle aussi les règles et `MEMORY.md` ? (hook `InstructionsLoaded`). Les prompts doivent reprendre les règles indispensables. **Essai fait sur `arbiter` (2026-12-28, Claude Code 2.1.358, Opus)** : premier tour 15 920 → 7 230 tokens ; `CLAUDE.md`, les règles et `MEMORY.md` sont bien absents (`docs/research-cache/claude-code-subagent-context.md`). **Fait sur sept agents de plus (2026-12-29)** : les six autres et `reviewer`, ajouté par toi. Chaque premier tour perd 9 034 à 9 459 tokens ; `reviewer`, `verifier` et `plan-critic` en relisent ensuite 1 000 à 2 100 (médiane) dans les règles utiles. Sur des cas déjà jugés, rejoués avant et après, aucun défaut trouvé avant n'est manqué après. L'estimation de ~5 % était trop haute : elle comptait `arbiter` et des règles plus longues à l'époque ; 2 à 3 % est un calcul, à vérifier avec `kit-measure.py`. Mesures : `docs/work/lean-agents-context/proof.md`.
- **C5 — `07-backend.md` à la demande** : frontmatter `paths:` et retrait de sa ligne `@` ; adapter le contrôle `rules-loaded` de `/kit:doctor`. Corriger en même temps l'erreur du kit : `.claude/guides/rules-index.md` et `CLAUDE.md` disent qu'une règle sans ligne `@` ne se charge jamais, la doc officielle dit que, sans `paths:`, elle se charge au lancement.
- **L4 — Effort** : garder la session à medium en `critical`, les gates et le security-auditor restant en high (`workflow.py:360`). Option : afficher le coût dans la question `critical` du spec. Qualité gardée là où ça compte.
- **L5 — `test-writer` neuf par couche**, au lieu de la reprise par `SendMessage` (le repli existe déjà, `orchestrate.md:398-400`). Qualité neutre ; dérive possible des noms de fixtures, que la review rattrape.
- **L6 — Reviewers** : moins de tours, en leur passant le diff et la checklist déjà calculés. Qualité neutre.

### Bugs, à corriger quoi qu'on décide

- **B1** — Le handoff de secours écrit `Token profile: economy` en dur, à deux endroits : `token-statusline.py:69-71` et `workflow.py:175-178`. Une passe `critical` qui redémarre avant son vrai handoff repart en `economy`, sans security-auditor au ship.
- **B2** — Le superviseur tue les agents en cours sur `.restart-ready`, sans attendre une frontière de phase.
- **B3** — `kit-measure.py:167` plante sur un `meta.json` rempli d'octets nuls.

### À ne pas toucher

`explorer` (Haiku), `github` (hors C2), `arbiter` (hors C2), les gates déterministes, le TTL 1h de la session principale (peu de poids face aux lectures).

### Propositions rejetées

- **Seuils absolus avec redémarrage, telle qu'écrite au départ.**
  - `workflow.py:310-318` envoie Ctrl-C dès que `.restart-ready` existe, ce qui tue les agents en cours.
  - `MAX_RESTARTS = 2` par feature (`workflow.py:114`) arrêterait les runs.
  - Le modèle ne peut pas faire `/clear` lui-même (`next-feature-on-clear.py:4-5`).
- **`standard` par défaut pour les passes du kit** : cela **augmenterait** le coût, car le défaut actuel est `economy`.
- **Laisser le plan-critic trancher le profil** : cela casse `spec.md:32-34`, où seul l'utilisateur en décide.
- **Raccourcir seulement le format du rapport des reviewers** : cela ne touche pas la réflexion cachée.

## 3. C6 — Détail par règle

Cible côté EcoCrew : 13 800 → ~8 000 tokens par agent. Tailles « après » estimées à la lecture, pas mesurées ; le gain est un prorata.

| Règle | Tokens | Avis | Après |
| --- | ---: | --- | ---: |
| `07-backend` (addon FastAPI) | 5 700 | Couper fort | ~2 000 |
| `06-database` (version FastAPI) | 1 700 | Couper | ~700 |
| `11-token-budget` | 900 | Sortir des règles : ne sert qu'à la session principale | ~150 |
| `05-testing` | 1 300 | Réduire : les hooks expliquent déjà leurs refus | ~800 |
| `09-icons` | 200 | Supprimer : une ligne dans `CLAUDE.md`, `no-forbidden-icons.sh` bloque déjà | 0 |
| `08-feedback` | 300 | Garder | 300 |
| `01`, `02`, `03` | 2 900 | Garder | ~2 900 |
| `00`, `04` | 850 | Garder | 850 |

`07-backend` :

- vers `.claude/guides/07-backend.md` : explications sur les hooks TDD, la mutation, les codes de sortie de pytest ;
- vers `patterns/pytest-backend.md` : bloc `pyproject.toml` et détail de la couverture ;
- à supprimer si `patterns/fastapi-architecture.md` la montre déjà (à vérifier) : l'arborescence de `app/` ;
- à garder : couches, interdits, isolation par `tenant_id`, commandes, liste des patterns, et les pièges en une ligne chacun (`python -m pytest`, `ruff format` limité à `app/`).

`06-database` : les pièges d'Alembic vont dans `/database:migration`.

Points d'attention :

- `kit-doctor.py` lit `00`, `01`, `02`, `05` et `11` : sortir `11` demande d'adapter ses contrôles. Vérifier aussi `test-rules-floor.sh`.
- Les « Non-negotiables » de `CLAUDE.md` répètent une partie de `02`, `03` et `05` : petit gain possible, rappels utiles.
- La copie EcoCrew de `07-backend` est en retard sur le kit (tests en parallèle absents, ancien réglage `TEST_FIRST_DIRS`) : réinstaller après la passe.

## 4. Mesures : où part l'argent

### Par poste (EcoCrew)

| Poste | Part |
| --- | ---: |
| Session principale (Opus) | 56 % |
| `reviewer` (Opus) | 15 % |
| `test-writer` (Sonnet) | 8 % |
| `plan-critic` | 5 % |
| `arbiter` | 4 % |
| Le reste | 12 % |

Par phase (estimation heuristique) : review 36 %, execute 34 %, plan 11 %, research 11 %, ship 7 %. Sur LoopKit, la review monte à 46 %.

**Session principale** : 57 % de relectures de cache, 26 % d'écritures de cache (toutes au TTL 1h, facturé 2×), 17 % de sortie.

**Contexte par tour**, une fois les doublons de `message.id` retirés :

- EcoCrew : médiane ~238k, p90 ~362k, max 467k ;
- LoopKit : médiane ~182k.

**Prix vérifiés (Opus 5.5)** : 4 $ en entrée, 20 $ en sortie, 0,20 $ en lecture de cache, 8 $ en écriture 1h, fenêtre de 1M, pas de surcoût en contexte long. C'est la table de `kit-measure.py`. Opus 5.5 est maintenant « legacy » ; Opus 5.6 coûte le même prix.

### Constats confirmés par la contre-review

1. **L'auto-compaction plafonne le contexte, pas le kit.**
   - EcoCrew a eu 81 compactions automatiques dans 50 sessions sur 87.
   - Depuis décembre, elles tombent à ~368k en médiane (max 373k). Avant le 2026-11-30, elles allaient jusqu'à ~474k.
   - Réglages en cause : `~/.claude/settings.json` contient `autoCompactWindow: 500000`, et `modelSettings.claude-opus-5-5.autoCompactWindow: "auto"` pourrait primer.
2. **Le seuil de 70 % se déclenche, mais 90/95/97 jamais.**
   - `.token-delegate` a bien été observé, vers 317-351k de contexte. Le dénominateur de `used_percentage` est donc d'environ 390-450k, pas 1M.
   - La compaction passe avant 90 %. Le checkpoint et le redémarrage propre sur handoff ne servent donc jamais : la compaction, qui perd plus d'informations, les remplace.
3. **`test-writer` coûte 0,36 $ par couche RED, contre 0,16 $ dans la mesure de référence (×2,2).**
   - `kit-measure` compte un agent repris par `SendMessage` comme un seul lancement : 256 fichiers d'agent pour ~644 couches.
   - 45 % des reprises ratent le cache, parce que le TTL des sous-agents est de 5 min et que le GREEN fait entre-temps dépasse ce délai.
4. **~70 % de la sortie des reviewers est de la réflexion cachée.** Ce sont des blocs de thinking vides mais signés. Le levier est donc l'effort, pas le format du rapport. Le prompt du reviewer a aussi grossi depuis la mesure de référence (contrats de closure, commit 4c8827e).
5. **Profil `critical`** : 47 plans sur 101 sur EcoCrew, 38 sur 68 sur LoopKit.
   - 21 sont légitimes : annulation-unique, choisi explicitement par toi pour des changements destructifs.
   - Les passes de garde de LoopKit correspondent au déclencheur listé « assouplit une garde du kit ».
   - **agent-ia (25 plans) n'indique aucune raison.**

## 5. Mesures : ce qui remplit le contexte

### Part du coût par bloc

| Bloc | EcoCrew | LoopKit | Verdict |
| --- | ---: | ---: | --- |
| Règles `.claude/rules/` | 8,8 % | 3,9 % | Trop lourd dans les agents |
| `MEMORY.md` | 4,4 % | 2,1 % | Trop lourd, presque inutile aux agents |
| Commandes `/loop:*` à l'appel | 3,0 % | 3,2 % | À alléger |
| Les mêmes, réinjectées après compaction | 3,5 % | 2,3 % | À alléger |
| Listes de skills, instructions et outils MCP | 5,5 % | 4,9 % | Surtout hors kit |
| `CLAUDE.md` | 1,9 % | 1,7 % | Correct |
| Guides lus | 0,4 % | 0,6 % | Correct |
| Skills lus (patterns, templates) | 0,1 % | 0,6 % | Correct |

La sortie des modèles pèse 21 % (EcoCrew) et 27 % (LoopKit).

### Ce que lit chaque agent (EcoCrew, en tokens)

| Agent | Lancements | Contexte au départ | Lu ensuite, en moyenne |
| --- | ---: | ---: | --- |
| Session principale | 50 | 66 000 | rapports d'agents 83 000, commandes 37 000 |
| `reviewer` | 227 | 33 000 | code 18 000, diff 8 000, plan et docs 6 000, guides 2 700 |
| `test-writer` | 160 | 35 000 | code 12 000, tests 9 000, plan 5 000 |
| `plan-critic` | 76 | 32 000 | code 19 000, plan et recherche 14 000 |
| `arbiter` | 230 | 33 000 | plan 6 000, code 1 500 |
| `github` | 90 | 37 000 | non détaillé ; prompt le plus gros (8 500) |

- Bloc fixe règles + `CLAUDE.md` + `MEMORY.md` : ~24 000 tokens par agent.
- `arbiter` : 42 % de son coût vient de ce bloc.
- `MEMORY.md` : 7 agents sur 1 170 ont ouvert un fichier mémoire.
- `07-backend.md` : 5 000 à 5 700 tokens, 3,6 % du coût, dont environ un quart dans des sessions ou agents qui ne touchent pas à `backend/`.

### Par feature

- Les 28 features EcoCrew les plus chères coûtent de 26 à 54 $, environ la moitié dans la session principale.
- Environ 23 agents par session, soit près de 550 000 tokens de règles et de mémoire recopiées.
- Compaction vers 368 000 tokens ; le contexte repart à ~157 000. Les commandes réinjectées en représentent ~39 000 (~102 000 caractères). La doc annonce un plafond de 25 000 tokens : écart non expliqué.

## 6. Méthode et limites

**Audit tokens** : `kit-measure.py` sur les vrais transcripts, puis 2 reviewers indépendants (mesures, propositions) et 2 contre-reviewers sur leurs constats. Prix vérifiés dans la doc officielle.

- EcoCrew : 87 sessions depuis le 2026-11-21, ~2 700 $ en équivalent prix API (indicatif).
- LoopKit : 30 sessions depuis le 2026-12-01, ~600 $. La session `9ad087c9` est exclue, car ses `meta.json` sont corrompus.

**Audit contexte** : transcripts depuis le 2026-12-01, 50 sessions EcoCrew (~1 447 $) et 33 sessions LoopKit (~645 $), en équivalent prix API.

- Chaque bloc est mesuré en caractères, puis converti avec le ratio tokens/caractères du premier tour de son transcript. Les parts sont donc des **estimations**.
- L'écriture de cache va aux blocs nouveaux du tour, la lecture de cache est répartie sur les blocs déjà présents.
- Le script était temporaire et n'est pas dans le repo.

Les deux audits n'ont pas la même période : leurs parts ne se comparent pas directement.

**Erreurs de la première version de l'audit tokens** (corrigées ci-dessus) :

- « Les seuils ne se déclenchent jamais sur une fenêtre de 1M » : **faux**. Le 70 % se déclenche, et c'est la compaction qui plafonne.
- « `test-writer` ×5,6 » : **faux**. C'est ×2,2, l'écart venant de la façon de compter les lancements.
- « Cause de la sortie des reviewers inconnue » : **répondu**, c'est la réflexion cachée.
- « `critical` surutilisé » : **en partie seulement**.
- Les médianes de contexte étaient gonflées d'environ 2,5 % par les lignes dupliquées.

**Correction du 2026-12-27**, avec `kit-measure.py` corrigé (L7 + B3), sur les 69 sessions EcoCrew encore présentes depuis le 2026-11-21 :

- `test-writer` : 195 lancements, 445 couches, 0,33 $ par couche. L'audit comptait 256 et ~644 sur 87 sessions.
- Reprises de `test-writer` qui retrouvent leur cache : **94 %**. L'audit annonçait 45 % d'échecs ; ce chiffre n'est pas reproduit, et l'écart n'est pas expliqué (18 sessions ne sont plus dans la mesure).
- Conséquence : L5 reposait surtout sur ces échecs de cache. À remesurer avant de le retenir.

Sources : <https://code.claude.com/docs/en/memory.md>, <https://code.claude.com/docs/en/sub-agents.md>, <https://code.claude.com/docs/en/skills.md>, <https://code.claude.com/docs/en/settings-reference.md>.
