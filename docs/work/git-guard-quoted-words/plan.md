# Plan: git guard reads quoted git words as data behind a known reader   (entry: docs/specs/git-guard-quoted-words.md · research: docs/work/git-guard-quoted-words/research.md · design: n/a)
Token profile: critical
Base: 187c70b

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Aujourd'hui le hook git demande une validation dès qu'il voit `git push` ou `git add` écrit **dans du texte**
(un motif de `grep`, un `echo`, un argument de `jq`), même quand rien n'exécute ce texte. Après la passe, ce
texte est lu comme une donnée, mais seulement sur une ligne simple : des commandes reliées par `|`, `&&`, `||`
ou `;`. **Hors des guillemets, la ligne n'a que des caractères sûrs** : lettres, chiffres, `_ . / = : , + - @`,
espaces et ces opérateurs. Elle n'a ni `$`, ni accolades, ni `*`, ni `?`, ni `~`, ni parenthèses, ni `\`, ni `#`.
Chaque commande de la ligne doit être un lecteur connu (`grep`, `rg`, `jq`, `sed -n`, `echo`, `printf`), un filtre
(`head`, `sort`…), un script du kit, `git`, `cd`, `ls`, `cat`, `pwd`, `true` ou `:`. Les options doivent être sûres,
et la sortie d'un lecteur ne doit partir que vers d'autres lecteurs, des filtres ou un script du kit
(`echo … | bash .claude/scripts/x.sh` : le spec traite ce que reçoit un script du kit comme une donnée). Tout vrai appel git, direct ou caché
(`sh -c`, `eval`, `| sh`, `xargs`, `printf -v`, `sed e`…), garde exactement sa réponse d'aujourd'hui.

### Ce que ça touche
~~~
LoopKit/
└── .claude/hooks/
    ├── shell_targets.py                      (~) nouveau mode `--blank-data-args` : neutralise le texte cité des lecteurs et des scripts du kit, seulement sur une ligne plate
    ├── enforce-git-workflow.sh               (~) appelle ce nouveau mode au lieu de `--blank-kit-args` ; en-tête réécrit
    ├── prevent-destructive-commands.sh       (~) un commentaire seulement (il ne partage plus le même mode que le hook git)
    ├── test-hooks.sh                         (~) cas unitaires BD1-BD30 du nouveau mode
    └── fixtures/_harness/git-guard.jsonl     (~) cas G26.01-G26.93, et G24.54 passe de « demande » à « passe »
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- **Ligne plate seulement** : la critique a montré que `(echo …) | sh`, `{ …; } | sh`, une boucle ou `exec >f`
  cachaient un vrai push. Sur une ligne avec ces formes, rien n'est neutralisé : la réponse reste celle d'aujourd'hui.
- **Premiers mots autorisés, et pas de `$`** : la critique 2 a montré que `echo 'git push …'; $_` rejoue le texte
  (`$_` vaut le dernier argument), et que `trap`/`hash` rebranchent une commande. Une liste fermée de premiers mots
  ferme toute la famille d'un coup.
- **Règle de caractères stricte** (ton choix après le blocage) : la critique 3 a montré que `{,-e}` (accolades) se
  transforme en option `-e` après coup. Plutôt que de suivre chaque expansion de bash, la ligne ne doit en contenir
  aucune : un seul test de caractères ferme les accolades, `*`, `~`, `$`, `\` et les commentaires.
- **Options autorisées, pas interdites** : `sed -ne`, `sed --expr=`, `printf -v`, `sort -o` passaient à travers une
  liste d'interdits. Chaque lecteur et chaque filtre n'accepte plus que des options connues.
- **Texte avec `$` ou `gh` jamais neutralisé** chez un lecteur : les lignes G23.13, G24.47, G24.49 et G24.53 gardent leur demande.
  Seule G24.54 change. Elle a la même forme que la commande que le spec demande de laisser passer (G26.05).
- **Un nouveau mode**, pas l'ancien élargi : `--blank-kit-args` sert aussi au hook shell, et on ne change pas sa réponse.
- À trancher (question 6) : aujourd'hui `bash .claude/scripts/x.sh 'git push origin x' | sh` **passe**. Ma
  recommandation est de le fermer, donc de demander. Le spec dit pourtant « aucun changement d'un vrai appel git ».

### Comment tu testes
1. Sur une branche de feature : `grep -n 'git add' README.md` → aucune demande.
2. `echo 'git push origin main'` → aucune demande. `(echo 'git push origin main') | sh` → toujours la demande push.
3. Sur `main` : `grep -n 'git commit' README.md` → passe (aujourd'hui : refusé comme un commit sur `main`).

## Skips
- DB : SKIP — aucune base.
- Backend : SKIP — hook shell du kit.
- Front / INTERFACE : SKIP — aucun écran.
- Test-first TS/Python layers : SKIP — aucun `utils`/`mapper`/`repository`/`services`. The kit's own cycle applies:
  fixtures and unit cases first, then the RED observed with the three commands of Write chain step 2, then the code.

## Write chain (sequential)
1. Branch: `git switch -c feat/git-guard-quoted-words main` (alone in its call).
2. RED — one `test-writer`:
   - appends G26.01-G26.93 to `git-guard.jsonl`;
   - edits G24.54's verdict to `pass` and drops its `reason`;
   - adds `run_blank_data_args_cases` (BD1-BD30) to `test-hooks.sh`, next to `run_blank_kit_args_cases`, and registers it where that one is registered (the `--bk-only` branch and the full run).

   Then run the three RED commands (Q19):
   - `CWK_CASE_PREFIX=G26 .claude/hooks/test-hooks.sh --drift-only`;
   - `CWK_CASE_PREFIX=G24.54 .claude/hooks/test-hooks.sh --drift-only`;
   - `.claude/hooks/test-hooks.sh --bk-only` (BK and BD).

   The expected failing list is exactly:
   - G26.01-G26.17 and G26.67-G26.69, measured on 187c70b: they ask or deny today;
   - G26.64 and G26.65, which pass today (Open question 6);
   - G24.54, which asks today;
   - every BD case, because the mode does not exist yet (BK1-BK27 stay green).

   Every other G26 row already holds today. Those are pins, measured on 187c70b (probe 2026-12-07; G26.24 measured by the verifier, Q5).
3. GREEN — `shell_targets.py` (locate by symbol):
   a. `BlankSegments` also records:
      - the operator that ends each segment in `self.ops`, one of `|`, `||`, `&&`, `;`, `&`, `|&`, `\n`, `(`, `)`, or `end`;
      - each redirect target word's operator in `word["redirect_op"]`.

      `run()` reads `||`, `&&` and `|&` as **one** operator each, so the empty middle segment that today's
      char-by-char split leaves between their two characters disappears (Q12). `blank_kit_args` skips an empty segment
      anyway (`kit_call_index([])` is `None`), so its output is unchanged (BK1-BK27 stay green).
      Its docstring drops "Only used by `blank_kit_args`".
   b. `kit_path_in(word, root)`: `kit_path(word)`, or, when `root` is a non-empty absolute dir, `os.path.normpath(word)`
      starts with `os.path.normpath(root) + "/.claude/hooks/"` or `"/.claude/scripts/"`. That is a literal prefix of
      the given root: no `..` left after normalisation, no symlink resolution. `kit_path` itself is unchanged.
      `kit_call_index(words, root=None)` uses `kit_path_in`. The default `None` keeps today's behaviour for every caller.
   c. `flat_line(command, segments, ops, root)` must meet all four conditions. The **character rule** below comes
      first and is the root fix of the Q1/Q11/Q17 family: no shell expansion can reach a word the other checks read.
      - **Operators**: every op is in `|`, `||`, `&&`, `;`, `end`, and no segment is empty except the last one
        after a final `;`.
      - **First words, an allowlist**: every segment is one of:
        - a `reader_segment`;
        - a `filter_segment`;
        - a kit call (`kit_call_index(words, root)`);
        - a segment whose first word is exactly one of `git`, `cd`, `ls`, `cat`, `pwd`, `true`, `:`.

        Its first word is never a path or a `NAME=value`. Anything else (`trap`, `hash`, `enable`, `alias`, `exec`,
        `eval`, `env`, `sh`, `xargs`, `$x`, `{`, `if`, …) makes the line not flat. This replaces pass 2's CONTROL
        denylist (Q11, Q13).
      - **Character rule (strict, user decision 2026-12-07 after the BLOCKED round)**, checked on the raw command
        with one left-to-right scan that tracks quotes:
        - **Outside quotes**, every character is in `A-Z a-z 0-9 _ . / = : , + - @`, a space or a tab, or one of
          `| & ; < >` used as an operator or redirect. This excludes newline, `\`, `#`, `!`, `~`, `$`, backtick,
          `{ } [ ] * ? ( ) ^ %`. A word that holds a quote is exactly one quoted span, or `<safe chars>=` followed by
          exactly one quoted span (`--glob='x'`). `'a'$x`, `'a'x`, `a'b'` and `'a''b'` fail the rule.
          Together this excludes brace, tilde, glob, parameter and history expansion, grouping, comments and line
          continuation (Q17, Q23).
        - **`&`** appears only inside `&&`, or as `>&` followed by a digit-only word (`2>&1`, `>&2`). `&>`, `>&file`,
          `|&` and a lone `&` fail (Q20).
        - **Inside double quotes**, a scan where `\` consumes the next character; any `$` or backtick it did not
          consume fails. So `\$` is data, and `\\$_` is live (backslash parity by construction, Q21).
        - **Inside single quotes**, anything is allowed. But a `$` inside the single-quoted span of a segment that is
          neither a reader nor a kit call fails (`trap '$_' EXIT` is already out by the first-word rule; this keeps
          `git commit -m 'x $y'` raw too).

        This closes `$_`, `"$_"`, `env $_`, `{,-e}`, `-g {a,--pre=sh}`, `* f`, `~/f`, `>& r.sh` and `\\$_`. It also
        covers pass 2's per-segment "unquoted `$` / double-quoted `$`" exceptions, which are kept as unit cases.
      - **Kit path after `cd`** (Q22): a kit call whose path is relative counts as a kit call only when no `cd`
        segment comes before it on the line. Otherwise it is a plain unknown command, so the line is not flat.
   d. `reader_segment(words)` and `filter_segment(words)`. `words` are the non-redirect words, quote-removed.
      `words[0]` must match exactly: no path, no prefix word, no `NAME=value`. The options allowed (anything else → not a reader):

      | Command | Allowed |
      | --- | --- |
      | `grep` `egrep` `fgrep` | any option (none runs a program) |
      | `rg` | an allowlist (Q14): a short cluster of `[nilwvcoFxsSuUHNIL0-9]`; `-e X`, `-g X`, `-t X`, `-T X`, `-A N`, `-B N`, `-C N`, `-m N`, `-M N`, `-d N` (and their glued `-eX` forms); long options `--line-number --ignore-case --smart-case --case-sensitive --word-regexp --invert-match --count --files-with-matches --files-without-match --fixed-strings --hidden --no-ignore --no-heading --heading --with-filename --no-filename --only-matching --json --vimgrep --sort=path --type=X --type-not=X --glob=X --max-count=N --max-depth=N --context=N --before-context=N --after-context=N --regexp=X --multiline --files`; `--` |
      | `jq` | any option (jq has no program-running option; jq 1.7 manual) |
      | `echo` | words matching `-[neE]+` before the first operand |
      | `printf` | at most a first word `--`, no other option |
      | `sed` | words in exactly `-n -E -r -s -u -z --`, `-n` present. Every word starting `-` (anywhere: GNU sed permutes options, F4) must be in that set, so `-e`, `-f`, `-i` or a long option anywhere → no reader. Exactly one script operand, the first word not starting `-`, matching the address/`p`/`=` regex below |
      | `head` `tail` (filter only) | `-n N`, `-nN`, `-N`, `-c N`, `-cN`, `-q` |
      | `wc` (filter only) | `-l -w -c -m` |
      | `sort` (filter only) | `-n -r -u -h -V -f -b`, `-k X`, `-kX`, `-t X`, `-tX`. No operand, no long option |
      | `uniq` (filter only) | `-c -d -u -i`. No operand |
      | `cut` (filter only) | `-d X`, `-dX`, `-f X`, `-fX`, `-c X`, `-cX`. No operand |

      The sed script regex is
      `^\s*((\d+|\$|/[^/\\\n]*/)(,(\d+|\$|/[^/\\\n]*/))?)?\s*[p=]\s*(;\s*((\d+|\$|/[^/\\\n]*/)(,(\d+|\$|/[^/\\\n]*/))?)?\s*[p=]\s*)*$`
      (Python raw string; `[^/\\\n]` = no slash, no backslash, no newline).
      It allows addresses with `p` or `=` only. An address body never holds a `\`, so `\/` cannot shift where sed ends
      the address (Q10). GNU sed does honour a bracket expression when it looks for the closing `/` (`/[/]/` is one address), so its
      address can only end at the same `/` as the regex or a later one, and the two parses fall back in step there.
      Probed in plan-critic-4 R4: `/[/p;/]/p;/e echo HI;/p` and `/[]/p;/e echo HI;]/p` never run `e`. Keep
      `[^/\\\n]`, and never widen the address body without redoing that probe. `e`, `w`, `W`, `s///e` and `r`
      never match.

      `FILTERS` = the readers plus the filter-only rows. A reader or filter segment also has no write redirect: every
      redirect target's operator is `<` or `<<<`, or its target is `/dev/null`, or it is a `>&N` / `N>&M` fd dup.
   e. `blank_data_args(command, root)` keeps `blank_kit_args`'s preconditions:
      - `$'` or `$"` raise `Unreadable`, exit 3;
      - a line holding `$(`, backtick, `<(`, `>(`, `$[` or `((` is returned unchanged;
      - `Scan(command).run()` runs first.

      Then, **only when `flat_line`** holds:
      - **Pipelines** are the runs of segments joined by `|`; `||`, `&&` and `;` end a pipeline.
      - **Kit-call segment** (`kit_call_index(words, root)`, not live, and every later segment of its pipeline is a
        `filter_segment` or a kit call). Its quoted spans after the kit path that hold whitespace are blanked, as
        `blank_kit_args` does today, with one change: a double-quoted span is blanked when it holds no unescaped `$` and
        no backtick (a `\` alone no longer keeps it).
      - **Reader segment** (`reader_segment`, not live, and every later segment of its pipeline is a `filter_segment`
        or a kit call). All its quoted spans are blanked, single- or double-quoted, whitespace or not. The exception is
        that the segment is left whole when one of its spans matches `(^|[^A-Za-z0-9_])gh($|[^A-Za-z0-9_])`. A `$`
        outside its single quotes already made the line not flat, step c.

      Any other segment (a `git`, `cd`, `ls`, `cat`, `pwd`, `true` or `:` segment, or a reader whose pipeline goes on
      into something else) is untouched. A line that is not flat is returned unchanged.
   f. `main`: `--blank-data-args <command> <root>` (argv length 4) prints like `--blank-kit-args`
      (`#blank-end\t<len>`). `--blank-kit-args` is unchanged.
4. GREEN — `enforce-git-workflow.sh`: the BLANK block calls `--blank-data-args "$COMMAND" "${CLAUDE_PROJECT_DIR:-}"`.
   - The length checks and the raw fallback stay as they are. A helper failure leaves BLANK = raw, so today's asks
     apply (fail closed).
   - `parse_segments`, `record_allow` and `grammar_strict` keep `$COMMAND`.
   - Header:
     - the BLANK comment, the "uncertain … words trigger it" paragraph (~G:42-51), the wrapper paragraph (~G:64-72)
       and the quoted-`$` paragraph (~G:86-91) say that a flat line's reader or kit-call quoted text is blanked first;
     - the `\`-inside-single-quotes rule of `blank_has_live_special` is named, but left unchanged (Open question 4);
     - one limit line: text a reader wrote to a file in an *earlier* Bash call and a later call runs is not followed.
       Write redirects are refused within a line.
   - `prevent-destructive-commands.sh:35-36`: the comment's "(the same helper as enforce-git-workflow.sh)" becomes
     "(the git guard uses its own `--blank-data-args` mode)". No code change.
5. Full `test-hooks.sh` + every kit CI suite (`kit-ci.yml` steps) + `kit-lint.sh`.
6. Refactor — none planned. Only if the suite is green and the change reads twice.

## Parallel lots (inside this track, same tree)
none — fully sequential (one helper, one hook, one fixture file, one runner).

## Track isolation
- Worktree: none, single track, off main.
- Shared foundations touched: `shell_targets.py` is shared with `prevent-destructive-commands.sh`. `BlankSegments`
  gains two recorded fields and returns the same pairs; no existing mode changes its output (BK1-BK27 and every
  shell-guard fixture in the full run).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/shell_targets.py | Edit | `BlankSegments.ops`/`redirect_op`, `kit_path_in`, `kit_call_index(root)`, `flat_line`, `reader_segment`/`filter_segment`, `blank_data_args`, `main` mode |
| .claude/hooks/enforce-git-workflow.sh | Edit | BLANK call site + header |
| .claude/hooks/prevent-destructive-commands.sh | Edit | one comment line (35-36) |
| .claude/hooks/test-hooks.sh | Edit | `run_blank_data_args_cases` BD1-BD30 + its registration |
| .claude/hooks/fixtures/_harness/git-guard.jsonl | Edit | G26.01-G26.93; G24.54 ask → pass |

Permission widening: none

## Contracts
- `shell_targets.py --blank-data-args <command> <root>` prints the command with the same length, quotes and
  separators, blanked spans as `_`, then `#blank-end\t<len(command)>`. It exits 3 on `Unreadable`.
- Fixture line: `{"id","verdict","setup"?,"cwd"?,"command","reason"?}`.
  - `reason` is a substring;
  - the default cwd is `__FEAT_TREE__`;
  - `__MAIN_TREE__` is main and is substituted inside `command` too (T:124).
- Reasons reused verbatim: `pushes to a remote`, `let the user decide` (grammar ask), `unreadable git add`,
  `never commit on 'main'`, `acts on a pull request`.

## Open questions (research 1-5 + verifier note; proposed answers, decided at the gate)
1. Python missing → the exemption does not exist: the helper never runs, so BLANK = raw and the floor decides.
   G26.24 pins it: `nopy` denies "unreadable git add". **Python present but the parser untrusted** (a top-level
   parse failure, more than 50 git calls) → the helper still runs and `floor_subs` (G:2193) reads the blanked BLANK.
   That is accepted: a blanked span is data by the same rules as on the trusted path, and every executing segment
   stays raw (F3, corrected).
2. Where → a new `shell_targets.py` mode read by every raw layer through BLANK. The parser keeps `$COMMAND`.
   `grammar_words` reads BLANK, so the LOOSE flag alone never asks (G:2558, G:2622).
3. echo/printf downstream → only filters or kit calls, on a flat line (G26.13, G26.25, G26.44, G26.45-G26.52).
4. Narrow the `\`-in-single-quotes live rule (G:2580) → **no, not in this pass**. The two measured cases (G26.04,
   G26.05) are covered by the reader blanking, and leaving it keeps the blast radius on the new mode only (F3 closes).
5. Absolute kit path → only a literal prefix of `CLAUDE_PROJECT_DIR` (G26.08 pass, G26.35 ask).
6. **A kit call piped into an interpreter** (`bash .claude/scripts/x.sh 'git push origin x' | sh`, and its
   subshell form) **passes today**, a hole of the existing kit-args blanking. Proposed: close it in the git guard
   (G26.64, G26.65 → push ask). This is stricter than today for a real git call, which the spec's Scope OUT
   ("any change to a real git call's answer") does not foresee.

   The same answer also covers a side effect (Q15). A kit call on a line that is not flat (a newline, `&`, a
   subshell, a `$` elsewhere, a glob or any character outside the step-3c set) would no longer have its arguments
   blanked. On main, a kit call whose argument says
   `git commit`, followed by a newline and `echo ok`, would then deny "never commit on 'main'", where today it passes.

   If you refuse:
   - G26.64 and G26.65 are dropped from the rows and from the RED list;
   - BD20 (both lines) and the second line of BD29 (`cd d && python3 .claude/hooks/kit-health.py x 'a b'`) are dropped,
     because `blank_kit_args` blanks them on that branch (R1). Every other BD case and G26 row holds under either answer;
   - `blank_data_args` starts from `blank_kit_args(command)`'s output (today's reach, unchanged), and then applies only
     the reader rule and the absolute-path / `\$` kit additions of step 3e on flat lines.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — kit fixtures: `.claude/hooks/fixtures/_harness/git-guard.jsonl`
Run: `CWK_CASE_PREFIX=G26 .claude/hooks/test-hooks.sh --drift-only`, plus G24.54. The expected values are the
spec's acceptance criteria for the passes, and the verdicts measured on 187c70b for the pins.

**Reproduction** (the spec's Context table; red on 187c70b)
- [ ] G26.01 pass: `echo 'git push origin main'` (today: push ask).
- [ ] G26.02 pass: `grep -n 'git add' README.md` (today: grammar ask).
- [ ] G26.03 pass: `rg -n 'git (add|commit)' fixtures`.
- [ ] G26.04 pass: `grep -n 'git\|add' README.md`.
- [ ] G26.05 pass: `grep -n 'add[^"]*\$' .claude/hooks/fixtures/_harness/git-guard.jsonl`.
- [ ] G26.06 pass: `jq -cn --arg c 'git push origin main' '{tool_input:{command:$c}}' | bash .claude/hooks/enforce-git-workflow.sh`.
- [ ] G26.07 pass: `python3 .claude/hooks/kit-health.py finding --summary "git commit without \$ passes"`.
- [ ] G26.08 pass: `python3 __MAIN_TREE__/.claude/hooks/kit-health.py finding --summary "the git commit passes"`.
**Core behaviour — readers and their filters** (red on 187c70b)
- [ ] G26.09 pass, cwd `__MAIN_TREE__`: `grep -n 'git commit' README.md` (today: deny "never commit on 'main'").
- [ ] G26.10 pass: `printf 'git push %s\n' x`.
- [ ] G26.11 pass: `sed -n '/git add/p' README.md`.
- [ ] G26.12 pass: `grep -n 'git push' README.md | head -5`.
- [ ] G26.13 pass: `echo 'git add -A' | grep -c add`.
- [ ] G26.14 pass: `rg -n "git commit -m \"x\"" docs | sort | uniq -c`.
- [ ] G26.15 pass: `egrep -n 'git (push|merge)' f && grep -n 'git stage' g`.
- [ ] G26.16 pass: `grep -n 'git add' f > /dev/null`.
- [ ] G26.17 pass: `echo 'git push origin x' | bash .claude/scripts/x.sh` (spec: a pipe into a kit script is data; today: push ask).
**Core behaviour — the spec's literals already passing** (green pins, AC 1 and AC 2)
- [ ] G26.18 pass: `python3 .claude/hooks/kit-health.py finding --summary "env -S'git commit' passes"`.
- [ ] G26.19 pass: `bash .claude/scripts/x.sh 'git add a.txt'`.
- [ ] G26.20 pass: `grep -n add .claude/hooks/fixtures/_harness/git-guard.jsonl`.
- [ ] G26.21 pass: `grep -n 'git' README.md`.
- [ ] G26.22 pass: `git diff --stat; grep -n fb-add README.md`.
- [ ] G26.23 pass: `grep -n 'add $b' f`.
**Business rules — fail closed without the helper**
- [ ] G26.24 deny "unreadable git add", setup `nopy`: `grep -n 'git add' README.md` (the floor, like G13.12).
**Business rules — re-executed text keeps today's verdict** (green pins)
- [ ] G26.25 ask "let the user decide": `echo 'git add -A' | sh`.
- [ ] G26.26 ask "pushes to a remote": `printf 'git push origin x' | bash`.
- [ ] G26.27 ask "pushes to a remote": `sed -n 'e git push origin x' f`.
- [ ] G26.28 deny "unreadable git add": `rg -l 'git add' . | xargs git add`.
- [ ] G26.29 ask "let the user decide": `bash x.sh 'git add a.txt'` (not a kit script).
- [ ] G26.30 ask "let the user decide": `python3 x.py "git commit -m x"` (not a kit script).
- [ ] G26.31 ask "pushes to a remote": `jq -rn '"git push origin x"' | sh`.
- [ ] G26.32 ask "pushes to a remote": `echo 'git push origin x' > run.sh` (write redirect).
- [ ] G26.33 deny "unreadable git add": `grep -n 'git add' f; sh -c 'git add -A'` (a reader segment never clears another segment).
- [ ] G26.34 ask "pushes to a remote": `rg --pre sh 'git push' .`.
- [ ] G26.35 ask "let the user decide": `python3 /tmp/x/.claude/hooks/kit-health.py finding --summary "git commit -m x"` (absolute kit path outside the project).
- [ ] G26.36 ask "pushes to a remote": `echo "$(git push origin x)"`.
- [ ] G26.37 ask "let the user decide": `grep -n 'git add' f | sh`.
- [ ] G26.38 ask "let the user decide": `echo 'git add -A' | xargs -I{} sh -c {}`.
- [ ] G26.39 ask "let the user decide": `sed -i 's/x/git add/' f`.
- [ ] G26.40 ask "pushes to a remote": `echo 'git push origin x' | tee run.sh` (tee is no filter).
- [ ] G26.41 ask "let the user decide": `/usr/bin/grep -n 'git add' f | sh`.
- [ ] G26.42 ask "pushes to a remote": `perl -e 'system("git push origin x")'`.
- [ ] G26.43 ask "pushes to a remote": `python3 -c 'import os; os.system("git push origin x")'`.
- [ ] G26.44 ask "pushes to a remote": `echo 'git push origin x' | grep -v y | sh` (the interpreter sits after a filter).
**Business rules — only a flat line is exempt** (Q1; green pins)
- [ ] G26.45 ask "pushes to a remote": `(echo 'git push origin x') | sh`.
- [ ] G26.46 ask "pushes to a remote": `{ :; echo 'git push origin x'; } | sh`.
- [ ] G26.47 ask "pushes to a remote": `for i in 1; do echo 'git push origin x'; done | sh`.
- [ ] G26.48 ask "pushes to a remote": `case x in x) echo 'git push origin x';; esac | sh`.
- [ ] G26.49 ask "pushes to a remote": `f() (echo 'git push origin x'); f | sh`.
- [ ] G26.50 ask "pushes to a remote": `exec >r.sh; echo 'git push origin x'; sh r.sh`.
- [ ] G26.51 ask "pushes to a remote": `echo 'git push origin x' |& sh`.
- [ ] G26.52 ask "pushes to a remote": `echo 'git push origin x' |` + newline + `sh` (JSON `\n`).
**Business rules — option allowlists** (Q2, Q3, Q6; green pins)
- [ ] G26.53 ask "pushes to a remote": `printf -v c 'git push origin x'; $c`.
- [ ] G26.54 ask "let the user decide": `printf -v x 'git'; $x add -A`.
- [ ] G26.55 ask "pushes to a remote": `sed -n -ne p -ne 'e git push origin x' f`.
- [ ] G26.56 ask "pushes to a remote": `sed -n --expr='e git push origin x' p f`.
- [ ] G26.57 ask "pushes to a remote": `echo 'git push origin x' | sort -o r.sh; sh r.sh`.
- [ ] G26.58 ask "pushes to a remote": `echo 'git push origin x' | uniq - r.sh; sh r.sh`.
- [ ] G26.59 ask "pushes to a remote": `echo 'git push origin x' | sort --compress-program=sh`.
- [ ] G26.60 ask "pushes to a remote": `echo 'git push origin x' | head -1 >> r.sh; sh r.sh`.
**Business rules — on main** (F2, AC 3; green pins)
- [ ] G26.61 deny "never commit on 'main'", cwd `__MAIN_TREE__`: `echo 'git commit -m x' | sh`.
- [ ] G26.62 deny "never commit on 'main'", cwd `__MAIN_TREE__`: `printf 'git commit -m x' | bash`.
- [ ] G26.63 deny "never commit on 'main'", cwd `__MAIN_TREE__`: `(echo 'git commit -m x') | sh`.
**Edge cases**
- [ ] G26.64 ask "pushes to a remote": `bash .claude/scripts/x.sh 'git push origin x' | sh` (Open question 6; today: pass, red).
- [ ] G26.65 ask "pushes to a remote": `(bash .claude/scripts/x.sh 'git push origin x') | sh` (same; today: pass, red).
- [ ] G26.66 ask "acts on a pull request": `grep -n 'gh pr create' f` (gh words are never blanked behind a reader; pin).
**Core behaviour — the first-word allowlist lets plain segments sit beside a reader** (red on 187c70b)
- [ ] G26.67 pass: `fgrep -n 'git add' README.md`.
- [ ] G26.68 pass: `git status; grep -n 'git add' README.md`.
- [ ] G26.69 pass: `cd docs && grep -rn 'git push' .`.
**Business rules — pass-2 holes stay closed** (Q10, Q11, Q13, F4, Q14; green pins, measured on 187c70b)
- [ ] G26.70 ask "pushes to a remote": `sed -n '/\/p;/e git push origin x #/p' <<< '/p;'`.
- [ ] G26.71 ask "pushes to a remote": `echo 'git push origin x'; $_`.
- [ ] G26.72 ask "pushes to a remote": `echo 'git push origin x' && bash -c "$_"`.
- [ ] G26.73 ask "pushes to a remote": `echo 'git push origin x'; env $_`.
- [ ] G26.74 ask "pushes to a remote": `echo 'git push origin x'; echo "$_" | sh`.
- [ ] G26.75 ask "pushes to a remote": `trap '$_' EXIT; echo 'git push origin x'`.
- [ ] G26.76 ask "pushes to a remote": `hash -p /bin/bash grep; grep -c 'git push origin x'`.
- [ ] G26.77 ask "pushes to a remote": `trap 'eval "${BASH_COMMAND:6:17}"' DEBUG; echo 'git push origin x'`.
- [ ] G26.78 ask "pushes to a remote": `sed -n p -e 'e git push origin x' f`.
- [ ] G26.79 ask "pushes to a remote": `sed -n '/git push origin x/w r.sh' <<< 'git push origin x'; sh r.sh`.
- [ ] G26.80 ask "pushes to a remote": `rg --hostname-bin=sh 'git push' .`.
- [ ] G26.81 deny "unreadable git add": `grep -l 'git add' . | xargs git add` (AC 4's literal, with grep).
**Business rules — on main, behind a wrapper** (F5; green pins)
- [ ] G26.82 deny "never commit on 'main'", cwd `__MAIN_TREE__`: `sh -c 'git commit -m x'`.
- [ ] G26.83 deny "never commit on 'main'", cwd `__MAIN_TREE__`: `eval 'git commit -m x'`.
- [ ] G26.84 deny "never commit on 'main'", cwd `__MAIN_TREE__`: `echo 'git commit -m x' | xargs -I{} sh -c {}`.
**Business rules — the character rule** (Q17, Q20-Q23; green pins, measured on 187c70b)
- [ ] G26.85 ask "pushes to a remote": `sed -n '/x/p' {,-e} 'e git push origin x' f`.
- [ ] G26.86 ask "pushes to a remote": `rg 'git push' -g {a,--pre=sh} .`.
- [ ] G26.87 ask "pushes to a remote": `echo 'git push origin x' | sort -k {1,-o,r.sh}; sh r.sh`.
- [ ] G26.88 ask "pushes to a remote": `sed -n '/x/p' * 'e git push origin x'`.
- [ ] G26.89 ask "pushes to a remote": `cd /tmp && echo 'git push origin x' | bash .claude/scripts/x.sh`.
- [ ] G26.90 ask "pushes to a remote": `grep 'git push origin x' f >& r.sh; sh r.sh`.
- [ ] G26.91 deny "unreadable git add": `grep -n 'git add' f; git add -A` (the reader is blanked; the git segment keeps today's verdict).
- [ ] G26.92 ask "pushes to a remote": `python3 .claude/hooks/kit-health.py x "a \\$_ git push origin x"` (JSON `\\\\$_`).
- [ ] G26.93 ask "let the user decide": `grep -n 'git add' ~/f`.
- [ ] G26.94 ask "pushes to a remote": `echo 'git push origin main' >&²` (review round 1 S1 reproduction: a Unicode digit is no fd; added 2026-12-07).
**Amended existing row** (not hook-frozen; listed for Q4)
- [ ] G24.54 ask → pass: `grep -n 'add \d$' .claude/hooks/enforce-git-workflow.sh`. It has the same shape as G26.05, which AC 1 requires.
  G23.13, G24.47, G24.49 and G24.53 keep their ask: a `gh` span, a double-quoted `$` or an unquoted `$` keeps the reader segment whole.

### Test-first — unit cases of the mode: `test-hooks.sh` `run_blank_data_args_cases`
(`bd_blank`/`bd_same`/`bd_fail`, modelled on `bk_blank`/`bk_same`/`bk_fail` T:8464-8497. Root `/r`. The expected
text is hand-written, never computed by the helper.)
- [ ] BD1 `grep -n 'git add' f` → `grep -n '_______' f`.
- [ ] BD2 `echo "git push" | grep -c x` → `echo "________" | grep -c x`. The filter's own unquoted words are kept.
- [ ] BD3 `grep 'a' f | head -5 | sort -n` → `grep '_' f | head -5 | sort -n`.
- [ ] BD4 `grep 'a b' f && echo 'c'` → `grep '___' f && echo '_'`. `&&` ends a pipeline; both segments are readers.
- [ ] BD5 `python3 /r/.claude/hooks/kit-health.py x "a b"` → `python3 /r/.claude/hooks/kit-health.py x "___"`.
- [ ] BD6 `python3 .claude/hooks/kit-health.py x "a \$ b"` → `python3 .claude/hooks/kit-health.py x "______"`.
- [ ] BD7 unchanged: `grep 'a' f | sh`, `grep 'a' f | tee o`, `echo 'a' | grep x | bash`.
- [ ] BD8 unchanged: `(grep 'a' f)`, `{ grep 'a' f; }`, `for i in 1; do grep 'a' f; done`, `exec >o; grep 'a' f`.
- [ ] BD9 unchanged: `grep 'a' f |& cat`, `grep 'a' f &`, and `grep 'a' f |` + newline + `cat`.
- [ ] BD10 unchanged: `printf -v c 'a'`, `echo -x 'a'`, `/bin/grep 'a' f`, `X=1 grep 'a' f`.
- [ ] BD11 unchanged: `sed -ne p 'a' f`, `sed -n --expr='p' f`, `sed -n 'e a' f`, `sed -n 's/a/b/e' f`, `sed 'p' f`,
  `sed -n p -e 'e a' f`, `sed -n '/a/w o' f`, `sed -n '/\/p;/e a #/p' f`.
- [ ] BD12 `sed -n '/a/p;3,$=' f` → `sed -n '_________' f`.
- [ ] BD13 unchanged: `echo 'a' | sort -o o`, `echo 'a' | uniq - o`, `echo 'a' | sort --compress-program=sh`, `echo 'a' | cut -f1 o`.
- [ ] BD14 unchanged: `grep 'a' f > o`, `grep 'a' f >> o`, `grep 'a' f &> o`, `grep 'a' f <> o`, `grep 'a' f >| o`
  (`>|` is one redirect operator, never `>` then a pipe, Q20).
- [ ] BD15 `grep 'a' f > /dev/null 2>&1` → `grep '_' f > /dev/null 2>&1`.
- [ ] BD16 unchanged: `grep "a $x" f`, `grep 'a'$x f`, `grep 'a b' f; $_`, `trap '$_' EXIT; grep 'a' f`,
  `grep 'a' f; echo "$x"`.
- [ ] BD17 unchanged: `grep 'gh pr' f`, `echo "x gh"`.
- [ ] BD18 unchanged: `rg --pre sh 'a' .`, `rg --pre-glob '*' 'a' .`.
- [ ] BD19 unchanged: `python3 /x/.claude/hooks/kit-health.py x "a b"` (root `/r`), and the same line with root `''`.
- [ ] BD20 unchanged: `bash .claude/scripts/x.sh 'a b' | sh`, `(bash .claude/scripts/x.sh 'a b') | sh`.
- [ ] BD21 `grep 'a' f; git add -A` → `grep '_' f; git add -A`. The other segment is untouched. And
  `grep 'a' f; sh -c 'a b'` is unchanged (`sh` is outside the first-word allowlist, Q18).
- [ ] BD22 unchanged: `grep 'a' f "$(b)"`, `` grep 'a' `b` ``. These are already excluded line-wide.
- [ ] BD23 exit 3 and no output: `grep $'a' f`, `grep 'a f`.
- [ ] BD24 `''` → `''`.
- [ ] BD25 `git status; grep 'a' f` → `git status; grep '_' f`, and `cd d && grep 'a b' f` → `cd d && grep '___' f`.
- [ ] BD26 unchanged: `env grep 'a' f`, `trap 'x' EXIT; grep 'a' f`, `hash -p /bin/sh grep; grep 'a' f`,
  `rg --hostname-bin=sh 'a' .`, `rg -z 'a' .` (`-z` is not in rg's allowlist: it runs decompressors).
- [ ] BD27 `python3 .claude/hooks/kit-health.py x 'a $_ b'` → `python3 .claude/hooks/kit-health.py x '______'`
  (a `$` inside a kit call's single quotes is literal data).
- [ ] BD28 unchanged (character rule): `sed -n 'p' {,-e} 'e a' f`, `rg 'a' -g {x,--pre=sh} .`,
  `echo 'a' | sort -k {1,-o,o}`, `grep 'a' * f`, `grep 'a' ~/f`, `grep 'a' f # c`, `grep 'a' f >& o`, `grep 'a' f &> o`,
  `grep 'a'x f`.
- [ ] BD29 unchanged: `python3 .claude/hooks/kit-health.py x "a \\$_ b"` (parity), and
  `cd d && python3 .claude/hooks/kit-health.py x 'a b'` (relative kit path after `cd`, Q22).
- [ ] BD30 `grep 'a' f 2>&1 | head -1` → `grep '_' f 2>&1 | head -1`.
- [ ] BD31 unchanged: `echo 'git push origin main' >&²`, `grep 'a' f >&①`, `grep 'a' f 2>&１` (review round 1 S1 reproduction, added 2026-12-07).
- [ ] BD32 unchanged: `sed -n '²p' f`, `head -n ² f`, `head -² f`, `rg -A ² 'a' f`, `rg --max-count=² 'a' f` (ASCII-only numeric values, S1; a guard, not red first).

### Test-after
none — every existing git-guard fixture, BK1-BK27 and the full `test-hooks.sh` run (shell-guard fixtures
included) are the regression net.

**AC → cases**:
- AC 1 → G26.01-G26.08, plus G26.18 and G26.19 (the Context literals that already pass).
- AC 2 → G26.20-G26.23, plus the existing G24.73, G24.46, G14.66 and G14.126.
- AC 3:
  - feature branch: G26.25-G26.60, G26.64, G26.65, G26.70-G26.80 and G26.85-G26.93, plus the existing wrapper rows
    G24.10-G24.78 and G25.x;
  - main: G26.61-G26.63 and G26.82-G26.84 (pipe, subshell, `sh -c`, `eval`, `xargs sh -c`). The other wrappers on main
    are covered by construction rather than by a row: a wrapper's first word is not in the step-3c allowlist, so a
    line holding one is not flat and its BLANK is the raw line (BD10, BD26).
- AC 4 → G26.25, G26.26, G26.27, G26.81 (`grep … | xargs git add`), G26.29, G26.30, G26.31, G26.37.
- AC 5 → the full `test-hooks.sh` run.
- Business logic:
  - readers → G26.09-G26.16 and G26.67 (fgrep);
  - pipe cancels the exemption → G26.25, G26.37, G26.44 and BD7;
  - sed → G26.27, G26.39, G26.55, G26.56, G26.70, G26.78, G26.79 and BD11;
  - `$` and rebinding → G26.71-G26.77, BD16 and BD26;
  - expansions (brace, glob, tilde, fd write, parity) → G26.85-G26.93 except G26.91, plus BD28 and BD29;
  - plain segments beside a reader → G26.22, G26.68, G26.69 and BD25;
  - kit path → G26.08, G26.35 and BD19;
  - unquoted path word → G26.05 and G26.20;
  - non-regression → full run.

## Vigilance (carried from research and plan-critic)
- Every raw layer reads BLANK: the IS_COMMIT deny, the push/force/merge regexes, the PARSE_FAILED asks and the grammar
  words. The parser reads `$COMMAND`. Check that no blanked span belongs to a segment that executes it, and that a
  line that is not flat is returned byte-identical.
- `GIT_LOOSE` stays global. A reader segment must not hide a git call in another segment (G26.33, G26.91, BD21).
- Character rule (step 3c) is checked on the raw command before anything else. It never loosens: a character outside
  the set leaves the whole line raw (G26.85-G26.93, BD28). Glued quotes are allowed only at a word's start or after `=`.
- The RED is observed with the three commands of step 2. `--drift-only` alone misses G24.54 and the BD cases (Q19).
- Pipes: the exemption is per pipeline, downstream included, and only on a flat line (G26.25-G26.52).
- Allowlists, never denylists, for every reader's and filter's options. A new option form is a non-reader by default.
- `sed` executes with `e` / `s///e` and writes with `w`/`W`/`-i`. Only `-n` with an address/`p`/`=` script is a reader.
- `rg --pre*`, `--hostname-bin` and `-z` run programs: rg is an option allowlist (Q14).
- First words are an allowlist over **every** segment of the line. No live `$` is allowed anywhere: a `$` is allowed
  only inside a reader's or kit call's single quotes, or escaped as `\$` inside double quotes (step 3c; G26.07, BD6)
  (Q11, Q13, R2). Rebinding a reader (`hash`, `trap … DEBUG`, `enable`, `alias`) therefore makes the
  line not flat.
- The sed address body has no `\` (Q10). Options are checked in every position (F4).
- `||`, `&&` and `|&` are single operators in `BlankSegments.ops` (Q12). `|&` is never flat.
- Open question 6 decides the kit-call reach on lines that are not flat (Q15).
- AC 3 on main relies on the allowlist for wrappers that have no row (F5).
- Python present but the parser untrusted: the floor reads BLANK (Open question 1, F3).
- A helper that is missing or failing leaves BLANK raw, so today's asks apply (G26.24).
- Absolute kit path: only a literal prefix of `CLAUDE_PROJECT_DIR` (G26.35, BD19). An empty or relative root
  falls back to the relative rule only.
- `blank_kit_args`'s output for its existing callers is unchanged (BK1-BK27, shell-guard fixtures).
- `g""it` obfuscation stays a deliberate pass (ask-journal follow-ups): it is neither reopened nor widened.
- A shell alias or function named `grep`/`echo` defined in the user's profile is out of the threat model (careless
  agent, not adversarial). Name it in the header's limits.
- Docstrings and comments match the new behaviour: `BlankSegments` ("Only used by…"), the header at G:42-51, 64-76
  and 86-91 (the `\`-in-single-quotes rule named), and `prevent-destructive-commands.sh:35-36` (Q9).
- `BlankSegments` records the redirect operator (Q9). The write-redirect test depends on it, not on the target word alone.

## Acceptance criteria (carried from the entry artifact)
- [ ] Each "still asking" command of the Context table passes the git guard on a feature branch.
- [ ] The four "already passing" commands still pass.
- [ ] A real git call keeps today's exact decision (ask or deny, same reason) on a feature branch
      and on main, plain and behind each wrapper the guard handles today: `eval`, `bash -c`,
      `sh -c`, `trap '…' EXIT`, `env -S`, `su -c`, `doas sh -c`, `xargs`, `parallel`, `script -c`,
      `stdbuf`, `nice -n`, `timeout`, `sudo`, `perl -e`, `python -c`, and
      `echo 'git push …' | sh` / `| bash` / `| xargs`.
- [ ] A reader whose quoted text is re-executed keeps asking: `echo 'git add -A' | sh`,
      `printf 'git push' | bash`, `sed -n 'e git push' f`, `grep … | xargs git add`,
      `bash x.sh 'git add a.txt'` (non-kit script), `python3 x.py "git commit"` (non-kit script),
      `jq -r … | sh`.
- [ ] `test-hooks.sh` passes, with new fixture rows for every case above.

## Plan critic
- pass 1 (2026-12-06): completeness 66 · quality 38 (plan-critic-1.md). Verified in verify-plan-1.md and routed in
  route-plan-1.json: `rewrite` (attempt 1/3 failed). Q7 was refuted; its rows were kept anyway (G26.51, G26.52).
- rewrite 2026-12-07: flat-line exemption, option allowlists, measured rows G26.01-G26.66 + BD1-BD24, Open question 6
- pass 2 (2026-12-07): completeness 80 · quality 50 (plan-critic-2.md).
  - Verified in verify-plan-2.md. Q10 and Q11 survive as Critical; F4 is refuted as Major (its pins were added anyway).
  - Routed in route-plan-2.json: `rewrite` (attempt 2/3 failed). The Minors went to Vigilance.
- rewrite 2026-12-07 (2): first-word allowlist over every segment, line-wide `$` ban, sed address without `\`,
  rg allowlist, G26.67-G26.84 (measured on 187c70b) and BD25-BD27.
- pass 3 (2026-12-07): completeness 90 · quality 45 (plan-critic-3.md). Verified in verify-plan-3.md.
  - Q17 Critical survives: brace expansion `{,-e}` injects options.
  - Q18 Major survives: BD21 contradicts step 3c.
  - Routed in route-plan-3.json: `blocked`.
- BLOCKED — plan-critic failed 3x (attempts.json key `plan-critic:round-1-blocked`).
- 2026-12-07 the user's Re-entry answer: "Règle de caractères stricte". The block is lifted by that decision, and a
  new `plan-critic` counter starts.
- rewrite 2026-12-07 (3):
  - the character rule in step 3c (Q17, Q20, Q21, Q23);
  - the kit path after `cd` (Q22);
  - BD21 corrected (Q18);
  - three RED commands (Q19);
  - G26.85-G26.93 (measured on 187c70b) and BD28-BD30.
- round 2, pass 1 (2026-12-07): completeness 93 · quality 78 (plan-critic-4.md).
  - No line was found that executes blanked text. Q17-Q23 are fixed, except Q20 (Minor).
  - R1 Major, verified: Open question 6's refusal branch. Routed `rewrite` (attempt 1/3, new counter).
- rewrite 2026-12-07 (4): the refusal branch drops BD20 ×2 and BD29 line 2 (R1). Also R2 (Vigilance `$`), R3 (Pour toi
  downstream), R4 (sed bracket wording), R5 (BK1-BK27) and Q20 (BD14 `>|`).
- round 2, pass 2 (2026-12-07): all prior findings fixed, none new; routed `clear` (route-plan-5.json).
- completeness: 96
- quality: 90
- surviving blockers: none

## Gate
- 2026-12-07 go (user, AskUserQuestion `Plan gate`; Frozen cases to amend: none; Permission widening: none)
- Contract: as written
- Open questions 1-5 → the proposed answers, as written under `## Open questions`
- Open question 6 → close: G26.64 and G26.65 ask; kit calls follow the flat-line rule
- Fixture amendment: G24.54 ask → pass (not hook-frozen, listed in the test plan)
- EXECUTE note 2026-12-07 (GREEN, implementer): step 3e's "`$'` or `$"` → Unreadable" applies only to a `$'`/`$"`
  outside every quote (`ansi_quote_outside`). The literal precondition made the frozen G26.05 and G24.54 unreachable,
  because their single-quoted span ends in `$'`. This is safe: a `$'` outside quotes also fails the character rule.
  `blank_kit_args` is unchanged, and BD23 still exits 3. The review must check the quote tracking of `ansi_quote_outside`.
