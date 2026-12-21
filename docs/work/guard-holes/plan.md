# Plan: guard-holes   (entry: docs/specs/guard-holes.md · research: docs/work/guard-holes/research.md · design: n/a)
Token profile: critical
Base: cd374d7ae5acaf8afe757e6fd133502227473d7b

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Quatre demandes des hooks du kit qui ne protègent rien disparaissent :
- `git add` d'un fichier Next.js entre guillemets (`'src/app/[lang]/…'`) ou avec le préfixe `:(literal)` ;
- un fichier de config ou un dossier de sortie Playwright/Vitest placé dans le scratchpad de la session elle-même ;
- le faux « pas un appel git » sur un `grep 'git add'` qui n'est pas du git (quand le texte cité ne
  contient lui-même ni `$` ni `\` : la commande réelle de la session 651f0772, qui en contenait, demande
  toujours).

`git worktree add` et `git remote add` demandent toujours, mais avec une raison qui dit ce qu'ils font.

### Ce que ça touche
~~~
LoopKit/
└── .claude/hooks/
    ├── enforce-git-workflow.sh            (~) chemins entre guillemets, avec crochets ou `:(literal)` acceptés dans `git add` ; raison propre à worktree/remote add ; le mot « git » qui n'est que du texte ne déclenche plus la demande
    ├── prevent-destructive-commands.sh    (~) lit `scratchpad_dir` ; config et dossier de sortie sous ce scratchpad ne demandent plus
    ├── test-hooks.sh                      (~) setup `nextjs` (vrais fichiers à crochets), nouveaux cas scratchpad + mode auto, enregistrement des lanceurs
    └── fixtures/_harness/git-guard.jsonl  (~) nouveaux cas git + 9 cas existants amendés (G14.18 et 8 raisons worktree)
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune base.

### Pourquoi chaque ajout
- Nouvelle forme acceptée dans la règle git : critère 1 (les 25 `git add "src/app/[lang]/…"` d'agencestv).
- Lecture de `scratchpad_dir` dans le shell guard : critère 3 (52 demandes inutiles sur agencestv).
- Raison worktree/remote : critère 6.
- Test « git seulement dans du texte inerte » : critère 7.
- Alternative écartée : exempter tout `/tmp/claude-*/…/scratchpad`. Un autre scratchpad que celui de la session doit continuer à demander (OUT du spec), donc on s'appuie sur le champ de l'entrée du hook et pas sur la forme du chemin.

### Comment tu testes
1. Dans un projet Next.js : `git add 'src/app/[lang]/layout.tsx'` → passe sans demande. `git add src/app/[lang]/layout.tsx` sans guillemets → demande toujours.
2. `pnpm exec playwright test --output=<ton scratchpad>/out` → plus de « writes outside the project ». Même commande vers `/tmp/autre` → demande toujours.
3. `git worktree add ../x feat/y` → demande, avec une raison qui parle de création de worktree.

## Skips
- DB : SKIP (aucune base). Backend : SKIP (hooks du kit). INTERFACE : SKIP (aucun écran).
- Test-first TS/Python layers : SKIP, aucun `utils`/`mapper`/`repository`/`services`. Le cycle propre au kit
  s'applique : les cas de fixture d'abord, le RED observé sur une exécution ciblée, puis le hook.
- Codex : SKIP (hooks du kit, pass moi, inline).
- `addons/` : SKIP. Aucune copie de `grammar_*` ni de `guard_classify_outside` (research, Blast radius).

## Write chain (sequential)
1. Branch: `git switch -c feat/guard-holes main` (seul dans son propre appel Bash). Le spec, la ligne du
   board et le dossier de travail, encore non commités, suivent la branche.
2. **Git add, RED.**
   a. Setup `nextjs` dans le bloc `enforce-git-workflow.sh:*` de `test-hooks.sh` (à côté de `*-secrets-*`,
      `:458`) : `if [[ "$fixture_name" == *-nextjs-* ]]` crée, **non commités** (un fichier non suivi
      passe le dry-run), dans `$tmp/.feat` : `src/app/[lang]/layout.tsx`, `src/app/[lang]/page.tsx`,
      `src/app/[slug]/x.tsx`, `src/a.ts`, `src/b.ts`, `src/a b.ts`, `src/ab.ts`, et un fichier `-x` à la
      racine de `.feat`. Sans ces fichiers, le dry-run d'add (`EGW:737-741`, `:2336-2337`) refuse
      « could not confirm » avant la grammaire (F2, F3).
   b. Ajouter G27.01-G27.19 et G27.45-G27.47 à la fin de `git-guard.jsonl`, et appliquer l'amendement A1
      (G14.18 → pass).
      Lancer `CWK_CASE_PREFIX=G27. bash .claude/hooks/test-hooks.sh` (puis `G14.18`).
   - Rouges attendus : G27.01-G27.05 et G14.18, chacun avec `not a plain git call` (et non le refus du
     dry-run : un refus « could not confirm » sur G27.01-G27.05 signale un fichier de setup manquant, corrigé
     avant de continuer ; G27.10, G27.17 et G27.47 attendent ce refus, c'est leur valeur épinglée).
   - Les autres doivent déjà passer, ce sont des épingles. Une épingle rouge aujourd'hui revient vers toi
     avant toute modification.
3. **Git add, GREEN** (`enforce-git-workflow.sh`).
   a. Une nouvelle classe à côté de `EGW:2748-2749`, qui laisse les classes existantes intactes :
      `qpath="'(:\(literal\))?[][A-Za-z0-9._/@+-]+'|\"(:\(literal\))?[][A-Za-z0-9._/@+-]+\""`.
      Elle exclut l'espace, `$`, le backtick, `\`, l'autre guillemet, `*`, `?` et toute autre magie de
      pathspec. La forme add devient
      `^git( -C ($safe))? (add|stage)( --)?(( ($safe|$qpath))+)$`. Les groupes capturés sont relus par
      position, et `-C` reste `$safe`.
   b. `grammar_add_ok` : par mot, retirer **une** paire de guillemets englobants identiques, puis un
      préfixe exact `:(literal)` (seulement si le mot était entre guillemets). Le reste passe ensuite
      par les contrôles existants : non vide, `grammar_value_ok` (pas de `-` en tête, pas `.`, pas de
      `/../`) et `[[ ! -d "$full" ]]`, relatif à `$tree` comme aujourd'hui. **En plus**, un mot qui
      contient `[` ou `]` et n'a pas le préfixe `:(literal)` n'est accepté que si `[[ -f "$full" ]]` : sans
      `:(literal)`, git lit les crochets comme un glob, et `'[s]rc'` ajouterait tout `src` (G27.46, G27.47, F12).
   c. Les crochets ne sont acceptés **qu'entre guillemets** : un mot `$safe` n'en contient jamais, donc
      G14.137 garde sa demande.
   d. Le commentaire d'en-tête qui décrit la forme stricte d'add mentionne les chemins entre guillemets,
      les crochets et `:(literal)`.
4. **Worktree/remote reason, RED.** Ajouter G27.20-G27.25 et appliquer les amendements A2 (huit lignes,
   nouvelle raison). Lancer le préfixe. Rouges attendus : G27.20-G27.23 et les huit lignes A2.
5. **Worktree/remote reason, GREEN.**
   - Une variable `WORKTREE_REMOTE_REASON` à côté de `EGW:192-214` :
     `This creates a git worktree or adds a remote (git worktree add / git remote add): it changes the repository's layout, so the user decides. Show the exact call, then let the user decide.`
   - Dans `grammar_decide`, avant `ask` à `EGW:2808`, une fonction `grammar_layout_add`, vraie seulement si
     les trois tiennent :
     - une ligne de `PARSED` a la sous-commande **brute** `worktree` ou `remote` (jamais `effective_sub` :
       un alias comme `git wa` garde l'ancien texte, G24.39 inchangé) ;
     - `$BLANK_NORM` contient `(worktree|remote)[[:space:]]+add` entre limites de mot. Les lignes de
       `PARSED` ne portent pas d'arguments (`EGW:1866-1867`), donc aucune colonne n'est ajoutée (F5) ;
     - aucune ligne de `PARSED` n'a une sous-commande effective `add`, `stage`, `commit` ou `switch` : un
       commit ou un add dans la même commande garde l'ancien texte, qui le nomme.
     Alors `ask "$WORKTREE_REMOTE_REASON"`.
   - Toute demande antérieure (cd plus tôt, dépôt étranger, alias `git wa` hors `.claude/worktrees/`) garde
     sa raison, car elle se déclenche avant `grammar_decide`.
6. **Git word test, RED.** Ajouter G27.26-G27.44 et G27.48-G27.51 et lancer le préfixe. Rouges attendus : G27.26 et G27.27.
   Les autres sont des épingles de la décision d'aujourd'hui (pass, ask ou deny), avec le texte exact
   qu'elles portent déjà.
7. **Git word test, GREEN.**
   a. **Source « lecteur » du loose** (F1). Aujourd'hui, un token `git add` venu de `grep -c 'git add'`
      passe `LOOSE_TOKEN` (`EGW:384`) à la branche `EGW:1953-1955` et met `GIT_LOOSE=1`. Dans le walk Python,
      chaque endroit qui pose `state["loose"]` note aussi sa source. La branche `:1953` note `reader` quand
      `os.path.basename(prog)` est dans `READERS = {grep, jq, echo, printf}` (`rg` retiré à la revue R2) et que le nom du programme
      n'est pas lui-même git (`endswith("git")`/`startswith("git-")` faux). Toute autre branche note `other`.
      `sed` est exclu (sa commande `e` lance un shell) ; `xargs`, `flock`, `su`, `watch`, `timeout`, les
      shells et `PREFIXES` sont exclus par construction (liste blanche, pas liste noire). La sortie émet
      `#loose-reader` en plus de `#loose` quand **toutes** les sources sont `reader`. Côté bash
      (`EGW:2114-2119`), `GIT_LOOSE` garde son sens actuel pour tous ses lecteurs, et une nouvelle variable
      `GIT_LOOSE_READER=1` est posée sur `#loose-reader`.
   b. Une fonction `grammar_git_inert` ; `grammar_triggered` ne lance `grammar_words` que si
      `grammar_uncertain && ! grammar_git_inert`. `grammar_git_inert` est vraie seulement si **toutes** ces
      conditions tiennent :
   - `PARSE_TRUSTED == 1`, `PARSE_FAILED` vide, `GIT_LOOSE == 0` **ou** `GIT_LOOSE_READER == 1`, aucune
     ligne `?`/`UNPARSABLE`, pas de CR. Les seules sources d'incertitude restantes sont donc
     `blank_has_live_special` et un `git` cité en argument d'un lecteur.
   - **Tous les segments sont inertes** (F5, réponse proposée au Plan gate) : le programme de chaque segment,
     après les `PREFIXES` sautés comme dans le walk, est dans une liste blanche fermée `INERT = READERS ∪
     {cat, wc, head, tail, true, :}` (`rg`, `sort`, `uniq` retirés à la revue R2), ou est un mot-clé de boucle `for`/`in`/`do`/`done`. Le walk
     Python émet `#all-inert` quand c'est le cas ; tout autre programme (`.`, `source`, shells, `eval`,
     `xargs`, `awk`, `busybox`, `fish`, `parallel`, un programme inconnu) rend faux. Liste blanche, jamais
     liste noire : un lecteur qui alimente un programme qui exécute son entrée garde la demande d'aujourd'hui.
   - Le texte brut ne contient, hors guillemets simples, ni `$(`, ni backtick, ni `<(`, ni `>(`, ni `$[`,
     ni `((`, ni retour à la ligne, ni `<<`.
   - Chaque occurrence du mot `git` (même limites de mot que `grammar_word`) se trouve dans un segment
     entre guillemets simples qui ne contient ni `$`, ni backtick, ni `\`, ou dans un segment entre
     guillemets doubles qui ne contient ni `$`, ni backtick, ni `\`. **Jamais** comme mot nu.
   - Le scan réutilise l'état de guillemets de l'automate awk de `blank_has_live_special`
     (`EGW:2668-2701`), et une construction qu'il ne sait pas lire rend faux.
8. **Scratchpad, RED.** Écrire `sp_probe` et `run_scratchpad_cases` (SP1-SP17) dans `test-hooks.sh`,
   enregistrés à côté de `run_shell_guard_cases` (liste principale `:9448` et les deux sous-ensembles
   shell-guard `:9526`, `:9532`).
   - `sp_probe <proj> <command> <sp-json-value>` construit l'entrée `{tool_name, tool_input.command,
     cwd: proj}`, plus `scratchpad_dir` quand la valeur n'est pas `none`. Il la passe par
     `project_hook_probe`.
   - Les scratchpads sont créés avec `mktemp -d /tmp/cwk-sp.XXXXXX`, explicitement sous `/tmp` quel que
     soit `TMPDIR` (c'est le cas sous macOS), puis supprimés à la fin.
   - Rouges attendus : SP1-SP4, SP15 et SP17.
9. **Scratchpad, GREEN** (`prevent-destructive-commands.sh`).
   a. À `:25-28`, lire `.scratchpad_dir // empty` dans un `jq -r` **séparé** de celui de la commande
      (la commande peut contenir des retours à la ligne, F6).
   b. Après les champs d'entrée, une seule fois : `GUARD_SP_REAL=""`. La valeur n'est acceptée que si
      elle commence par `/`, si `[[ -d ]]` est vrai, et si son chemin physique est strictement sous le
      chemin physique de `/tmp` (`TMP_REAL=$(cd -P /tmp && pwd -P)`, donc `/private/tmp` sous macOS, F8),
      et pas `TMP_REAL` lui-même. Le chemin physique accepté devient `GUARD_SP_REAL`. Tout autre cas laisse
      la valeur vide, donc la demande d'aujourd'hui. Le script tourne sous `set -e` (`PDC:9`) : chaque
      `cd` est écrit `v_real="$(cd -P -- "$v" 2>/dev/null && pwd -P)" || v_real=""` (F7).
   c. `guard_in_scratchpad <target>` : vide → faux. Sinon, résoudre le chemin physique de la cible :
      plus profond ancêtre existant via `cd -P`, plus le suffixe non résolu, qui ne contient ni `..`
      (cibles déjà normalisées par `SGT:2427`) ni lien, puisque ses éléments n'existent pas. Vrai
      **seulement** si le résultat est `"$GUARD_SP_REAL"/*`, donc strictement dessous.
   d. Dans `guard_classify_outside` (`:832`), avant le remplissage de `GUARD_ASK_O` :
      `[[ ( "$verb" == cfg || "$verb" == flag-r ) ]] && guard_in_scratchpad "$target" && return 0`.
      `rm-r` et tous les autres verbes sont inchangés.
   e. Mettre à jour le commentaire d'en-tête de `:815-816`.
10. **Auto mode, RED → GREEN.** GA1-GA4 dans un lanceur `run_guard_holes_auto_cases` (`am_git` / `am_tree`
    auto, `am_cmd` / `sp_probe`), enregistré dans `UNITS` (`test-hooks.sh:9431`) et la liste principale,
    comme `run_scratchpad_cases` (F14). Ces cas sont verts après les étapes 3-9 ; leur premier lancement est
    un contrôle, pas un nouveau RED (le comportement auto passe par le `ask()` existant). Les lanceurs autres
    que `run_git_guard_cases` se ciblent par le sélecteur d'unité, pas par `CWK_CASE_PREFIX` (F10).
11. Lancer en entier `test-hooks.sh`, puis toute la batterie de suites du kit (`.claude/scripts/kit-suites.sh`),
    `kit-lint.sh` et `/kit:doctor`. Tout autre cas qui bascule revient vers toi avant d'être modifié.
12. Refactor : seulement sous une suite verte, sans modifier aucun test.

## Parallel lots (inside this track, same tree)
none — fully sequential (`test-hooks.sh` and `git-guard.jsonl` are shared by steps 2-10).

## Track isolation
- Worktree : aucun, une seule piste.
- Fondations partagées touchées : les hooks du kit, communs à tous les pass. Aucun autre pass kit ne tourne
  en parallèle avant le merge.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/enforce-git-workflow.sh | Edit | `qpath` + add form + `grammar_add_ok` dequote/literal/`-f`; `WORKTREE_REMOTE_REASON` + `grammar_layout_add`; loose source `reader` in the Python walk + `GIT_LOOSE_READER`; `grammar_git_inert`; header |
| .claude/hooks/prevent-destructive-commands.sh | Edit | read + validate `scratchpad_dir`; `guard_in_scratchpad`; cfg/flag-r exemption; header |
| .claude/hooks/test-hooks.sh | Edit | setup `nextjs`; `sp_probe`, `run_scratchpad_cases` SP1-SP17, `run_guard_holes_auto_cases` GA1-GA4, registration in `UNITS` + main list |
| .claude/hooks/fixtures/_harness/git-guard.jsonl | Edit | G27.01-G27.51; A1 (G14.18), A2 (8 reason rows) |

Permission widening: none

## Contracts
- New ask reason, byte for byte:
  `This creates a git worktree or adds a remote (git worktree add / git remote add): it changes the repository's layout, so the user decides. Show the exact call, then let the user decide.`
  Test needle: `creates a git worktree or adds a remote`.
- "Not a plain git call" text: unchanged.
- "Writes outside the project" text: unchanged.
- Auto prefix: unchanged (`auto mode — blocked stop: `).
- `scratchpad_dir`: read from the hook input only, never from env. It is accepted when absolute, an
  existing directory, and physically strictly under `/tmp/`. It applies to the verbs `cfg` and `flag-r`,
  and only to targets physically strictly below it.
- `shell_targets.py` contract untouched (argv 3, `cwk-guard-api: 6`).

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — kit fixtures (`git-guard.jsonl`, `.claude/hooks/test-hooks.sh`)
(Les valeurs attendues viennent des textes de raison existants du hook, lus dans le code
(`EGW:2808`, `PDC:1204`, la deny `ADD_HIDDEN_REASON` `EGW:195`), plus la nouvelle raison des Contracts.
Les commandes reprennent celles qui ont demandé dans agencestv, CRMperso et LoopKit (research, « Real
asks measured »). Le 2026-12-20, on a vérifié à la main la décision actuelle de `env git add $x`,
`command git add $f`, `eval "git add $x"` (deny « hides what it stages »), de `$GIT add x` (aucune
décision) et de l'exemple for/grep (ask).)

#### Git add — `git-guard.jsonl` (setup `nextjs` unless named, cwd `__FEAT_TREE__`)
(Setup `nextjs` : les fichiers de l'étape 2a existent, non suivis, donc le dry-run d'add confirme et la
décision vient de la grammaire. Chaque voisin de la règle métier atteint la grammaire, sauf G27.10, G27.16,
G27.17 et G27.47, épinglés sur le refus réel d'aujourd'hui. Contrôle de mutation à l'étape 3 : un `qpath` qui
accepte l'espace fait passer G27.15, un strip `:(literal)` absent fait passer G27.07/G27.09/G27.11 ou
échouer G27.03, une règle `-f` absente fait passer G27.46 ; chacune de ces trois mutations est essayée une
fois à la main, observée rouge, puis annulée.)
**Core behaviour — the real Next.js shapes pass**
- [ ] G27.01 pass: `git add "src/app/[lang]/layout.tsx"` (agencestv, 19 occurrences).
- [ ] G27.02 pass: `git add 'src/app/[lang]/layout.tsx'`.
- [ ] G27.03 pass: `git add -- ':(literal)src/app/[lang]/layout.tsx'`.
- [ ] G27.04 pass: `git -C __FEAT_TREE__ add 'src/app/[slug]/x.tsx'`.
- [ ] G27.05 pass: `git add 'src/a.ts' "src/app/[lang]/page.tsx" src/b.ts` (mixed words, each dequoted).
**Business rules — each neighbour keeps its ask** (reason `not a plain git call`, decided by the grammar)
- [ ] G27.06 ask: `git add 'src'` (quoted existing directory).
- [ ] G27.07 ask: `git add ':(literal)src'` (literal pathspec naming a directory: fails only if the strip runs).
- [ ] G27.08 ask: `git add 'src/../src/x.ts'` (`..` inside quotes, the file exists).
- [ ] G27.09 ask: `git add ':(literal)src/../src/x.ts'` (`..` after the strip: fails only if the strip runs).
- [ ] G27.10 deny: `git add '-x'`, reason `could not confirm` (git rejects `-x` as an unknown switch before any path, exit 129; probed 2026-12-21; the leading-`-` grammar check is G27.11).
- [ ] G27.11 ask: `git add -- ':(literal)-x'` (leading `-` after the strip).
- [ ] G27.12 ask: `git add ':(glob)src/*.ts'`.
- [ ] G27.13 ask: `git add ':!src/x.ts'`.
- [ ] G27.14 ask: `git add ':(exclude)src/x.ts'`.
- [ ] G27.15 ask: `git add 'src/a b.ts'` (space; the file exists: turns pass if `qpath` lets a space in).
- [ ] G27.16 deny: `git add 'src/$x.ts'`, reason `hides what it stages` (ADD_HIDDEN_REASON, `EGW:195`, probed 2026-12-21: denied before the grammar).
- [ ] G27.17 deny: `git add "src/x\".ts"`, reason `could not confirm` (dry-run, probed 2026-12-21).
- [ ] G27.45 deny: ``git add 'src/a`b.ts'``, reason `hides what it stages` (backtick inside quotes; pinned at the RED run 2026-12-21: the earlier `ADD_HIDDEN_REASON` deny, kept as is).
- [ ] G27.46 ask: `git add 'src/[ab].ts'` (quoted brackets, no `:(literal)`, no file of that exact name: a git glob over `src/a.ts`/`src/b.ts`, kept as an ask by step 3b's `-f` rule).
- [ ] G27.47 deny: `git add '[s]rc'`, reason `could not confirm` (as a git glob it matches no path, so the dry-run fails before the grammar, probed 2026-12-21; pins that the glob-directory shape stays blocked).
**Edge cases — denies earlier in the hook are untouched**
- [ ] G27.18 deny, setup `secrets`: `git add ':(literal).env.local'`, reason `.env.local` (the dry-run sees the magic: no new hole).
- [ ] G27.19 deny, setup `secrets`: `git add '.env.local'`, reason `.env.local`.

#### Worktree / remote reason — `git-guard.jsonl`
**Core behaviour**
- [ ] G27.20 ask: `git worktree add ../x feat/y`, reason `creates a git worktree or adds a remote`.
- [ ] G27.21 ask: `git remote add up https://example.invalid/r.git`, reason `creates a git worktree or adds a remote`.
- [ ] G27.22 ask: `git -C __FEAT_TREE__ worktree add .claude/worktrees/x -b feat/x main` (CRMperso shape), reason `creates a git worktree or adds a remote`.
- [ ] G27.23 ask: `git remote add origin https://example.invalid/r.git && git remote -v` (agencestv shape), reason `creates a git worktree or adds a remote`.
**Business rules — the reason never leaks**
- [ ] G27.24 pass: `git remote remove up` (no ask today, none after).
- [ ] G27.25 pass: `git worktree list`.

#### Git word test — `git-guard.jsonl`
**Reproduction** (LoopKit session 651f0772, audit 2026-12-20)
- [ ] G27.26 pass: `for s in a b; do echo $s; done; grep -c 'git add' log.txt`.
**Core behaviour**
- [ ] G27.27 pass: `echo $HOME; grep -n "git commit" notes.md`.
**Business rules — every real or hidden git call keeps today's verdict**
- [ ] G27.28 deny: `for f in a b; do git add $f; done`, reason `hides what it stages` (pinned at the RED run 2026-12-21).
- [ ] G27.29 deny: `echo $(git add x)`, reason `could not confirm what this stages` (substitution; pinned at the RED run 2026-12-21, user go).
- [ ] G27.30 deny: `bash -c 'git add $x'`, reason `hides what it stages` (pinned at the RED run 2026-12-21, user go).
- [ ] G27.31 deny: `'git' add $x`, reason `hides what it stages` (a quoted command word is still a call; pinned at the RED run 2026-12-21).
- [ ] G27.32 deny: `echo git add $x`, reason `unreadable git add` (bare `git`; pinned at the RED run 2026-12-21, user go).
- [ ] G27.33 deny: `eval "git add $x"`, reason `hides what it stages`.
- [ ] G27.34 deny: `env git add $x`, reason `hides what it stages`.
- [ ] G27.35 deny: `command git add $f`, reason `hides what it stages`.
- [ ] G27.36 pass: `$GIT add x` (no decision from this hook today, unchanged).
- [ ] G27.37 ask: `x='git add'; $x f` (variable program, loose).
- [ ] G27.38 ask: `python3 k.py --summary "env -S'git commit' without \$ ok"` (`\` in the double-quoted span holding `git`: known leftover).
- [ ] G27.39 ask: `grep 'git add' log.txt; echo $(date)` (a substitution elsewhere keeps the word test).
- [ ] G27.40 ask or deny: `bash -c "git commit -m $m"` with cwd on the feature tree, today's verdict and text pinned at the RED run (Q4 covers it: criterion 7 reads "keep today's verdict").
**Business rules — a loose `git` that is not a reader's quoted argument keeps its ask** (F1: the tolerated source is an allow-list)
- [ ] G27.41 ask: `echo $x | xargs sh -c 'git commit -m y'` (xargs is not a reader).
- [ ] G27.42 ask: `flock /tmp/l -c 'git commit -m y'; echo $x` (flock runs its `-c` through a shell).
- [ ] G27.43 ask: `su -c 'git commit -m y' me`.
- [ ] G27.44 ask: `sed 'e git commit -m y' f; echo $x` (sed is left out of the readers: its `e` runs a shell).
**Business rules — a reader feeding a program that runs its input keeps its ask** (F5, proposed answer: inert allow-list on every segment)
- [ ] G27.48 ask: `echo 'git add -A' | . /dev/stdin`, reason `not a plain git call` (probed today: ask).
- [ ] G27.49 ask: `echo 'git add -A' | source /dev/stdin`, reason `not a plain git call`.
- [ ] G27.50 ask: `echo 'git add -A' | awk '{system($0)}'`, reason `not a plain git call`.
- [ ] G27.51 ask: `echo 'git add -A' | busybox sh`, reason `not a plain git call`.
**Business rules — a reader that writes, or runs a program, keeps its ask** (review R1, R2, R3)
- [ ] G27.52 ask: `echo 'git commit -m wip' >> /tmp/s.sh`, reason `not a plain git call` (a write redirect).
- [ ] G27.53 ask: `echo 'git commit -m x' | sort -o /tmp/s.sh`, reason `not a plain git call` (a writer option).
- [ ] G27.54 ask: `grep -h 'git add -A' notes.log | sort -S 1 --compress-program=sh`, reason `not a plain git call`.
- [ ] G27.55 ask: `rg --pre=sh 'git add' notes.log`, reason `not a plain git call`.
- [ ] G27.56 ask: `rg --hostname-bin=sh 'git add' notes.log`, reason `not a plain git call`.
- [ ] G27.57 ask: `rg '--pre=git' -e $x commit`, reason `not a plain git call`.
- [ ] G27.58 ask: `echo $HOME; grep -n 'git add \$x' log.txt`, reason `not a plain git call` (the quoted-span rule).
- [ ] G27.59 ask: `echo $HOME; grep -n 'git add x$' log.txt`, reason `not a plain git call` (the quoted-span rule).
- [ ] G27.60 ask: `echo 'git commit -m wip' >| /tmp/s.sh`, reason `not a plain git call` (round 2 N1: `>|` is one grouped token).
- [ ] G27.61 ask: `echo 'git commit -m wip' 2>/dev/null >|/tmp/s.sh`, reason `not a plain git call`.
- [ ] G27.62 ask: `(echo 'git commit -m wip')>/tmp/s.sh`, reason `not a plain git call` (`)>` glued to a subshell).
- [ ] G27.63 ask: `echo 'git commit -m wip' > /tmp/s.sh`, reason `not a plain git call`.
- [ ] G27.64 ask: `echo 'git commit -m wip' &> /tmp/s.sh`, reason `not a plain git call`.
- [ ] G27.65 ask: `echo 'git commit -m wip' <> /tmp/s.sh`, reason `not a plain git call`.
- [ ] G27.66 ask: `echo 'git commit -m wip' >& /tmp/s.sh`, reason `not a plain git call`.
- [ ] G27.67 ask: `echo 'git commit -m wip' >&²`, reason `not a plain git call` (N2: only ASCII digits dup an fd).

(G24.14-G24.16 (`timeout`/`xargs`/`nice` + shell `-c`) stay unchanged. G27.28-G27.32 (G27.28 and G27.31 likely a `hides what it stages` deny), G27.37, G27.39, G27.40 and G27.41-G27.44 record today's exact verdict and needle at the RED run. A pin
whose real verdict differs from the line above comes back to you before it is written.)

#### Scratchpad — `test-hooks.sh` `run_scratchpad_cases` (project = `am_tree … none`, `$sp` = `mktemp -d /tmp/cwk-sp.XXXXXX` with `pw/a.config.ts` created)
**Reproduction** (agencestv, 2026-12-14)
- [ ] SP1 pass: `pnpm exec playwright test --config $sp/pw/a.config.ts e2e/x.spec.ts --workers=2`, scratchpad_dir `$sp` (cfg).
- [ ] SP17 pass: `pnpm exec playwright test -c $sp/pw/a.config.ts e2e/x.spec.ts`, scratchpad_dir `$sp` (cfg, the `-c` form criterion 3 names; F13).
- [ ] SP2 pass: `npx playwright test --project=public --output=$sp/pw-fix-4`, scratchpad_dir `$sp` (flag-r, `=` form).
- [ ] SP3 pass: `pnpm exec playwright test e2e/x.spec.ts --output $sp/out2`, scratchpad_dir `$sp` (flag-r, space form).
**Core behaviour**
- [ ] SP4 pass: `pnpm exec vitest run --coverage.reportsDirectory=$sp/cov`, scratchpad_dir `$sp`.
**Business rules — every other case keeps `This writes outside the project`**
- [ ] SP5 ask: SP2's command with `--output=$other/out`, `$other` a second `mktemp -d /tmp/cwk-sp.XXXXXX` (another session's scratchpad), scratchpad_dir `$sp`.
- [ ] SP6 ask: `npx playwright test --output=$sp`, scratchpad_dir `$sp` (the dir itself, not strictly below).
- [ ] SP7 ask: `npx playwright test --output=$sp/../x`, scratchpad_dir `$sp`.
- [ ] SP8 ask: `npx playwright test --output=$sp/ln/out`, `$sp/ln` a symlink to `$other`, scratchpad_dir `$sp`.
- [ ] SP9 ask: SP2's command, no scratchpad_dir field.
- [ ] SP10 ask: SP2's command, scratchpad_dir `""`.
- [ ] SP11 ask: SP2's command with `--output=$sp/x`, scratchpad_dir the relative `cwk-sp-rel`.
- [ ] SP12 ask: SP2's command, scratchpad_dir `$sp-missing` (does not exist).
- [ ] SP13 ask: `npx playwright test --output=/usr/share/cwk-x`, scratchpad_dir `/usr/share` (exists, not under `/tmp`).
- [ ] SP14 ask: `rm -r $sp/x`, scratchpad_dir `$sp` (rm-r out of scope; pinned at the RED run 2026-12-21: `This writes outside the project` + `by rm-r`).
**Edge cases**
- [ ] SP15 pass: scratchpad_dir `$spl`, a symlink under `/tmp` to `$sp`; command SP2 with `--output=$sp/o` (physical comparison on both sides).
- [ ] SP16 ask: scratchpad_dir `/tmp`; command SP2 with `--output=/tmp/cwk-x` (`/tmp` itself is not a scratchpad).
- [ ] SP18 ask: `pnpm exec playwright test -c $sp/d/*.config.ts`, `$sp/d/x.config.ts` a symlink to a file in `$other`, scratchpad_dir `$sp` (review R4: a glob target never takes the exemption).
- [ ] SP19 ask: `npx playwright test --output=$sp/out/*`, `$sp/out` existing, scratchpad_dir `$sp` (review R4).

#### Auto mode — `run_guard_holes_auto_cases`
- [ ] GA1 auto (`am_git … auto`, the case first creates `src/app/[lang]/x.tsx` untracked in the am tree, F2): `git add 'src/app/[lang]/x.tsx'` → pass (no blocked stop).
- [ ] GA2 auto: `git worktree add ../x feat/y` → deny `auto mode — blocked stop: This creates a git worktree`.
- [ ] GA3 auto (`am_tree … auto`): SP2 under scratchpad_dir `$sp` → pass.
- [ ] GA4 auto: SP5 → deny `auto mode — blocked stop: This writes outside the project`.

### Test-after
none (the whole pass is fixture-driven, test-first).

## Gate amendments to validate (written into `## Gate` on the go)
- A1, G14.18 (GG:179) `git add 'src/x.ts'`: verdict ask → **pass** (criterion 1 makes it so). The line keeps
  its id and command, the `reason` key is dropped.
- A2, reason `not a plain git call` → `creates a git worktree or adds a remote`, verdict still ask: G14.70
  (GG:219), G16.079 (GG:351), G17.75 (GG:480), G22.115.2 (GG:669), G22.116 (GG:670), G22.117 (GG:671),
  G22.129 (GG:687), G24.08 (GG:726, `git status && git worktree add ../x`; F4). Eight rows. If one of these
  asks earlier for another reason (e.g. G17.75 `..`), or holds an add/stage/commit/switch call (step 5's
  third condition), it keeps its reason, probed at the RED run, and comes back to you only if its verdict
  moves. G24.39 (GG:757, alias `git wa` + `git ci`) is **not** amended: step 5 reads the raw subcommand and
  the row holds a commit.
- These are jsonl fixture rows, outside the TDD freeze (no `.tdd-unfrozen` line; `Frozen cases to amend: none`).

## Contract amendments proposed (open questions of research)
- Q1 (existing cases): criterion 8 becomes "Every existing case in the kit guard suites still passes, except
  the nine amended at the plan gate (A1, A2)".
- Q2 (`scratchpad_dir`): it is in the documented common input table (`docs/research-cache/claude-code-hook-input.md`
  §3-4, hooks.md, cache 2026-11-20). Ship fail-safe (absent → today's ask) with no spike. The first agencestv
  run after reinstall measures whether the 52 asks drop.
- Q3 (`git switch main`): add to OUT "Switching to an existing branch (`git switch main`) keeps its ask".
- Q4 (found while planning): criterion 7's second sentence says `$GIT add x`, `env git add $x`,
  `command git add $f` and `eval "git add $x"` "still ask". Probed today: the last three get a **deny**
  ("hides what it stages"), and `$GIT add x` gets **no decision** from this hook. Reword it to "keep today's
  verdict (deny or ask, or no decision for `$GIT add x`)". G27.33-G27.36 pin exactly that, and G27.40 pins
  `bash -c "git commit -m $m"` the same way (F11).

## Vigilance (carried from research)
- The quoted add class excludes space, `$`, backtick, `\`, the other quote, and glob/magic characters other
  than `[` `]` and the exact `:(literal)` prefix. The old `double`/`single` classes are not reused for paths
  (G27.15-G27.17).
- Brackets are accepted only inside quotes (G14.137 unchanged).
- `:(literal)` is stripped before `grammar_value_ok` and the `-d` test (G27.07, G27.09, G27.11).
- Dequote per word, one matching pair. A path never keeps a quote character.
- Absolute paths: no widening beyond today (`grammar_add_ok` still does not check containment, which
  predates the pass). No new case relies on it.
- `-C` stays `$safe`.
- The secrets dry-run sees the real pathspec, magic included (G27.18).
- `scratchpad_dir` is untrusted. It needs to be absolute, an existing directory, and physically strictly
  under `/tmp/`. Comparison is physical on both sides and strict (SP6, SP8, SP15, SP16).
- Only `cfg` and `flag-r` benefit. `rm-r` and every other verb are unchanged (SP14).
- No change to `shell_targets.py`'s argv or to `cwk-guard-api` (`test-hooks.sh:4000`).
- `grammar_git_inert` errs toward false: a substitution anywhere, a bare `git`, or a quoted span holding
  `git` with `$`/backtick/`\` keeps today's word test (G27.29-G27.32, G27.38, G27.39).
- The worktree/remote reason stays an ask, becomes a blocked stop in auto (GA2), and never reaches `git remote
  remove` or `git worktree list` (G27.24, G27.25) or the alias rows.
- Test scratchpads are created under `/tmp` explicitly, not via `TMPDIR`, and removed at the end of the runner.
- (F1) The loose tolerance is an allow-list of readers `{grep, jq, echo, printf}` (`rg` out, review R2), never "not a shell":
  every other loose source (xargs, flock, su, watch, timeout, sed, shells, PREFIXES) keeps `GIT_LOOSE`
  meaning loose (G27.41-G27.44, G24.14-G24.16). `GIT_LOOSE` keeps its meaning for every other reader of it.
- (F5) `PARSED` rows carry no arguments: no new column (it would spill into `DESTR` in `read -r … ADDV
  DESTR` loops); the worktree/remote `add` is read from `$BLANK_NORM`.
- (F6) `scratchpad_dir` is read by its own `jq -r`, never in the same call as the multi-line `COMMAND`.
- (F7) `prevent-destructive-commands.sh` runs `set -e`: every `cd`/`pwd -P` in the new code ends in `|| …`.
- (F8) The `/tmp` bound is the physical path of `/tmp` (`/private/tmp` on macOS).
- (F9) The real 651f0772 command held `\$\(` inside its single-quoted git text: it keeps asking (a `$` in a
  quoted span holding `git`). G27.26 is the shape without it; the "Pour toi" says so.
- (F10) `CWK_CASE_PREFIX` filters only `run_git_guard_cases`; the scratchpad and auto runners are run
  through the unit selector.
- (F12) Quoted brackets without `:(literal)` are a git glob: accepted only when the exact file exists
  (`-f`), so `'[s]rc'` and `'src/[ab].ts'` keep their ask (G27.46, G27.47).
- (F13) `-c` and `--config` are both covered (SP1, SP17).
- (F14) `run_scratchpad_cases` and `run_guard_holes_auto_cases` are registered in `UNITS` and in the main list.
- Step 5 reads the raw subcommand (an alias keeps the old text) and never takes over a command that also
  holds an add/stage/commit/switch call.
- (pass 2 F5) `grammar_git_inert` requires every segment's program to be in the closed `INERT` allow-list,
  not only the source of the loose token (G27.48-G27.51).
- (pass 2 F6) G27.47 is a dry-run deny today and after; the `-f` mutation is observed through G27.46.
- (pass 2 F7) The bash side strips `#loose`, `#loose-reader` and `#all-inert` wherever they appear in the
  tail, never only as the last line (`EGW:2114-2119`): an unstripped marker would be read as a git row
  (G24.14-G24.16, G27.37-G27.44 catch it).
- (pass 2 F8) Without `:(literal)` git still applies the glob, so `'src/app/[lang]/x.tsx'` also stages
  `src/app/l/x.tsx` if it exists. Accepted: the dry-run sees every staged file (secrets still denied), and the
  App Router shape has no single-letter siblings in practice.
- (pass 3 F9, corrected by review R1) `segments()` splits on `;&|()` and newline only, never on `<`/`>`: a
  redirect stays in its segment. A PREFIXES-only segment (`then`, `{`, `}`) is not in `INERT`, so such a command
  keeps today's ask. A redirect operator is any token made only of `();<>|&` that holds `<` or `>` (so `>|`,
  `)>`, `)>>`, `)&>` too); it is quiet only as exactly `<` or `<<<`, to exactly `/dev/null`, or `>&` followed by
  ASCII digits (`[0-9]+`, never `isdigit`); everything else writes and the segment is not inert (`writes_file`;
  G27.52, G27.60-G27.67). `<`, `<<<`, `>/dev/null`, `2>/dev/null` and `2>&1` stay inert. Stricter, never looser; criterion 7 is met (G27.26/G27.27).
- (review R2) `READERS = {grep, jq, echo, printf}` and `INERT = READERS ∪ {cat, wc, head, tail, true, :}` (plus
  the loop keywords): `rg`, `sort` and `uniq` are out, since `rg --pre`/`--hostname-bin`, `sort --compress-program`
  and `sort -o`/`uniq IN OUT` run a program or write a file. A command using them keeps today's ask (G27.53-G27.57).
- (review R3) The span rule (a quoted span holding `git` with `$`, backtick or `\`) is reached by G27.58, G27.59.

## Acceptance criteria (carried from the entry artifact)
- [ ] `git add 'src/app/[lang]/layout.tsx'`, `git add "src/app/[lang]/page.tsx"`, `git add -- ':(literal)src/app/[lang]/layout.tsx'` and `git -C <project tree> add 'src/app/[slug]/x.tsx'` (files, inside the project) pass `enforce-git-workflow.sh` with no ask, in default and auto mode.
- [ ] A quoted path that names an existing directory, a path with `..`, a path starting with `-`, an unquoted bracketed path, `:(glob)…`/`:!…`/`:(exclude)…`, and a quoted path containing `$`, a backtick, `\` or a space still ask exactly as today.
- [ ] `playwright test -c <scratchpad_dir>/pw/cfg.ts` (cfg) and a `flag-r` option writing to `<scratchpad_dir>/out/` pass `prevent-destructive-commands.sh` with no ask when the input's `scratchpad_dir` is that directory.
- [ ] The same commands still ask "writes outside the project" when the target is another session's scratchpad, `scratchpad_dir` itself (not strictly below it), a path escaping it by `..` or by a symlink, or when `scratchpad_dir` is absent, relative, missing or not under `/tmp`.
- [ ] `rm -r <scratchpad_dir>/x` still asks.
- [ ] `git worktree add ../x feat/y` and `git remote add up <url>` still ask, with a reason naming worktree/remote creation, never the "not a plain git call" text.
- [ ] A non-git command holding `git` only as data and a live `$`, e.g. `for s in a b; do echo $s; done; grep -c 'git add' log.txt`, gets no ask from `enforce-git-workflow.sh`. `eval "git add $x"`, `bash -c "git commit -m $m"`, `$GIT add x`, `env git add $x` and `command git add $f` still ask.
- [ ] Every existing case in the kit guard suites still passes unchanged. The full kit suite set and `/kit:doctor` are green.

## Plan critic
- pass 1: completeness 72 / quality 50 — 4 Major (F1-F4, demonstrated), 10 Minor; raw report in
  docs/work/guard-holes/plan-critic-1.md. Verifier 2026-12-21: F1-F4 all CONFIRMED (probes on the live
  hook). Routed (route-plan-1.json): F1-F4 rewrite, F5-F14 vigilance. Rewritten: steps 2, 3b, 5, 7, 9, 10;
  test plan git add (setup `nextjs`, G27.08-G27.11/15-17 reworked, G27.45-G27.47), word test G27.41-G27.44,
  SP17, GA1; A2 (+G24.08), Q1 (nine), Q4 (+G27.40); Vigilance F1, F5-F14.
- pass 2: completeness 88 / quality 76 — F1, F2, F4 fixed; F3 not-fixed (G27.10), new F5 Major
  interpretation (inert consumers), 3 Minor. Verifier: F3, F5 CONFIRMED. Routed (route-plan-2.json): F3
  rewrite, F5 arbitrate (Plan gate, proposed answer written: `INERT` allow-list on every segment, G27.48-G27.51),
  F6-F8 vigilance. Attempts plan-critic 2/3.
- pass 3 (narrow rerun): completeness 93 / quality 88 — F3 fixed; F5's written answer coherent (G27.26/27
  pass, G27.48-51 ask); F9 Minor vigilance. Route (route-plan-3.json): `arbitrate` (F5), no attempt.
- surviving blockers: none (F5 open for the user at the Plan gate).

## Gate
- 2026-12-21 go (user, Plan gate, AskUserQuestion)
- Contract: as written + Q1-Q4 (gate answers below)
- Q1 → criterion 8 reads "except the nine amended at the plan gate (A1, A2)"
- Q2 → `scratchpad_dir` read with no spike, fail-safe (absent → today's ask); measured on agencestv after reinstall
- Q3 → OUT gains "Switching to an existing branch (`git switch main`) keeps its ask"
- Q4 → criterion 7: eval/env/command git add keep today's verdict (deny), `$GIT add x` no decision, G27.40 pinned at RED
- Plan critic, open F5 → accepted as written (INERT allow-list on every segment, G27.48-G27.51)
- Amendments A1 (G14.18 → pass), A2 (8 reason rows incl. G24.08) accepted; Frozen cases to amend: none; Permission widening: none
- amended 2026-12-21 (user, step 6 RED): G27.29/G27.30/G27.32 ask → deny pinned with today's text
- amended 2026-12-21 A3 (user, step 7 GREEN, criterion 8): G26.93 `grep -n 'git add' ~/f` ask → pass (a reader's quoted pattern, inert; jsonl row, no `.tdd-unfrozen`)

## Plan critic, open
- F5 (interpretation): a reader feeding a program that runs its input (`echo 'git add -A' | . /dev/stdin`)
  would become inert under step 7 as first written. Proposed answer, already in step 7b and the test plan:
  `grammar_git_inert` requires every segment's program to be in a closed `INERT` allow-list; G27.48-G27.51
  keep today's ask.
