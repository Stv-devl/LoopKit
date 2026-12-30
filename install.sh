#!/usr/bin/env bash
#
# LoopKit — installe le kit dans un projet cible.
#
#   ./install.sh /chemin/vers/mon-projet [--react-ts] [--supabase] [--fastapi] [--nextjs]
#                                        [--no-ci] [--lefthook]
#                                        [--deploy=none|netlify|vercel|pages|ssh|ghcr]
#
# Sans profil, installe le core agnostique. --react-ts ajoute les hooks front ;
# --supabase et --nextjs l'impliquent ; --fastapi se cumule directement avec core.
# --nextjs ne se combine ni avec --supabase ni avec --fastapi (refusé, rien n'est écrit).
#
# --no-ci   n'installe AUCUN workflow GitHub. Pour un projet local sans depot
#           distant : les workflows n'y tourneraient jamais, et un deploy.yml
#           non rempli resterait un FILL que personne ne finira. Les gates, elles,
#           ne bougent pas — c'est /loop:ship qui les tient, avec ou sans CI.
#
# --deploy  choisit la cible du CD. Omis dans un terminal, la question est posee ;
#           omis dans un script (pas de TTY), c'est `none` — le workflow echoue
#           alors volontairement tant que personne n'a choisi.
#
# --lefthook  installe lefthook.yml (pre-push : typecheck, lint, test:run).
#           Omis dans un terminal, la question est posee, non par defaut ;
#           sans terminal, rien n'est installe.
#
# Le code du kit (hooks, scripts, lanceurs, et les prompts : agents, commands, skills, guides)
# est remplacé par la version du kit, après une sauvegarde de chaque fichier qui diffère dans
# .claude/kit-backup/<heure UTC>/. Les prompts livrés sont listés dans .claude/kit-manifest ;
# un prompt que le kit ne livre plus est sauvegardé au même endroit, puis supprimé ;
# les valeurs propres au projet vivent dans .claude/overlays/ et .claude/project.json. Tout
# autre fichier existant n'est jamais remplacé : il écrit `<fichier>.new` à côté. Exception
# volontaire : settings.json fusionne les hooks sélectionnés dans le fichier actif, faute
# de quoi une mise à jour installe des guardrails muets.

set -euo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${1:-}"
shift || true
WITH_SUPABASE=false
WITH_FASTAPI=false
WITH_NEXTJS=false
WITH_REACT_TS=false
DEPLOY_TARGET=""
NO_CI=false
WITH_LEFTHOOK=false

for arg in "$@"; do
    case "$arg" in
        --lefthook) WITH_LEFTHOOK=true ;;
        --react-ts) WITH_REACT_TS=true ;;
        --supabase) WITH_SUPABASE=true ;;
        --fastapi)  WITH_FASTAPI=true ;;
        --nextjs)   WITH_NEXTJS=true ;;
        --deploy=*) DEPLOY_TARGET="${arg#*=}" ;;
        --no-ci)    NO_CI=true ;;
        *) echo "erreur: option inconnue '$arg'." >&2; exit 1 ;;
    esac
done

# Supabase is a React/TypeScript layer in this kit; FastAPI remains cumulative
# directly on core and does not pull front-end assumptions by itself.
$WITH_SUPABASE && WITH_REACT_TS=true
$WITH_NEXTJS && WITH_REACT_TS=true
# Two 01-stack overrides (supabase) or the `app` folder (fastapi) would collide with the
# Next.js addon: refuse the mix before any write.
for other in supabase fastapi; do
    flag="WITH_${other^^}"
    if $WITH_NEXTJS && [[ "${!flag}" == true ]]; then
        echo "erreur: --nextjs ne se combine pas avec --$other (combinaison hors périmètre, rien n'est écrit)." >&2
        exit 1
    fi
done

# Les cibles disponibles SONT les fichiers de templates/github/publish/. Aucune
# liste en dur : en ajouter une, c'est deposer un fichier, et la question comme
# la validation le voient immediatement.
DEPLOY_DIR="$KIT_DIR/templates/github/publish"
# `none` en dernier, et jamais premier : `select` n'a pas de defaut, mais une
# liste alphabetique le poserait au milieu, ou il se choisit par accident.
mapfile -t DEPLOY_TARGETS < <(cd "$DEPLOY_DIR" && ls -1 *.yml | sed 's/\.yml$//' \
    | sort | grep -v '^none$'; echo none)

deploy_is_valid() {
    local t="$1" candidate
    for candidate in "${DEPLOY_TARGETS[@]}"; do
        [[ "$candidate" == "$t" ]] && return 0
    done
    return 1
}

if [[ -z "$TARGET" ]]; then
    echo "usage: ./install.sh /chemin/vers/mon-projet [--react-ts] [--supabase] [--fastapi] [--nextjs]" >&2
    exit 1
fi
if [[ ! -d "$TARGET" ]]; then
    echo "erreur: '$TARGET' n'est pas un dossier." >&2
    exit 1
fi
# Le kit ne s'installe jamais dans lui-même (ni par un lien) : son code y écraserait sa
# propre source, et le tampon d'installation en ferait un projet installé.
if [[ "$(cd "$TARGET" && pwd -P)" == "$(cd "$KIT_DIR" && pwd -P)" ]]; then
    echo "erreur: '$TARGET' est le kit lui-même ($KIT_DIR) : install.sh installe le kit dans un autre projet." >&2
    exit 1
fi

SKIPPED=()
INSTALLED=()
# Code du kit écrasé par ce run (chemins relatifs), et son dossier de sauvegarde.
KIT_OVERWRITTEN=()
KIT_BACKUP=""

# copy_file <source> <destination>
copy_file() {
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" ]]; then
        cp "$src" "$dst.new"
        SKIPPED+=("$dst")
    else
        cp "$src" "$dst"
        INSTALLED+=("$dst")
    fi
}

# copy_kit <source> <destination>
# Le code du kit (hooks, scripts, lanceurs, prompts) appartient au kit : il est écrasé, jamais
# laissé en .new. Un fichier qui diffère est d'abord sauvegardé (backup_kit_file).
copy_kit() {
    local src="$1" dst="$2" rel
    mkdir -p "$(dirname "$dst")"
    if [[ ! -e "$dst" ]]; then
        cp "$src" "$dst"
        INSTALLED+=("$dst")
        return
    fi
    cmp -s "$src" "$dst" && return 0
    rel="${dst#"$TARGET"/}"
    backup_kit_file "$rel"
    cp "$src" "$dst"
    KIT_OVERWRITTEN+=("$rel")
}

# backup_kit_file <chemin relatif> : le fichier du projet, copié à son chemin relatif sous
# .claude/kit-backup/<heure UTC>/ (un dossier par run, créé seulement si besoin).
backup_kit_file() {
    local rel="$1"
    [[ -n "$KIT_BACKUP" ]] || KIT_BACKUP=".claude/kit-backup/$(date -u +%Y%m%dT%H%M%SZ)"
    mkdir -p "$TARGET/$KIT_BACKUP/$(dirname "$rel")"
    cp -p "$TARGET/$rel" "$TARGET/$KIT_BACKUP/$rel"
}

# Prompts du kit : une seule source par destination, copiée une seule fois (une sauvegarde
# par chemin et par run). PROMPT_RELS[i] (chemin relatif) ← PROMPT_SRCS[i] ; une source vide
# laisse le fichier en place. PROMPT_KEPT : laissés en place et différents des deux addons.
PROMPT_RELS=()
PROMPT_SRCS=()
PROMPT_KEPT=()

# prompt_source <source> <chemin relatif> : la source d'un prompt ; un appel plus tardif pour
# le même chemin la remplace (le coeur d'abord, puis l'addon choisi).
prompt_source() {
    local src="$1" rel="$2" i
    for i in "${!PROMPT_RELS[@]}"; do
        if [[ "${PROMPT_RELS[$i]}" == "$rel" ]]; then
            PROMPT_SRCS[i]="$src"
            return 0
        fi
    done
    PROMPT_RELS+=("$rel")
    PROMPT_SRCS+=("$src")
}

# addon_marker <addon> : le fichier qu'un run de cet addon laisse dans le projet.
addon_marker() {
    case "$1" in
        supabase) echo ".claude/skills/patterns/SUPABASE-ADDON.md" ;;
        fastapi) echo ".claude/skills/patterns/FASTAPI-ADDON.md" ;;
        nextjs) echo ".claude/skills/patterns/NEXTJS-ADDON.md" ;;
    esac
}

# Prompts que le kit ne livre plus : « <origine> <chemin> », origine core ou fastapi. Jamais
# un chemin encore livré (test-install.sh, IN112).
RETIRED_PROMPTS=(
    "core .claude/commands/bmad/dev.md"
    "core .claude/commands/bmad/qa.md"
    "core .claude/commands/refactor/types.md"
    "fastapi .claude/commands/backend/audit.md"
    "fastapi .claude/commands/backend/crud.md"
    "fastapi .claude/commands/backend/deps-audit.md"
    "fastapi .claude/commands/backend/endpoint.md"
    "fastapi .claude/commands/backend/middleware.md"
    "fastapi .claude/commands/backend/model.md"
    "fastapi .claude/commands/backend/rag.md"
    "fastapi .claude/commands/backend/service.md"
    "fastapi .claude/commands/backend/sse-stream.md"
    "fastapi .claude/commands/backend/test.md"
)
# Règles que le kit ne livre plus : « <fichier> <où est passée sa ligne> ». Annoncées, jamais
# supprimées : rien ne prouve que le kit a écrit le fichier. Même liste que RETIRED_RULES de kit-doctor.py.
RETIRED_RULES=(
    "09-icons.md CLAUDE.md, Non-negotiables"
)
# Retirés par ce run ; laissés en place (« <chemin> : <raison> ») ; sortis du manifeste sans être
# supprimés ; en attente d'un run --fastapi, à garder dans un manifeste neuf.
RETIRED_DONE=()
RETIRED_LEFT=()
RETIRED_DISOWNED=()
RETIRED_WAITING=()

# in_target_link <chemin relatif> : vrai si le chemin, ou un dossier entre le projet et lui, est un lien.
in_target_link() {
    local path="$TARGET" part
    local -a parts
    IFS=/ read -r -a parts <<<"$1"
    for part in "${parts[@]}"; do
        path="$path/$part"
        [[ ! -L "$path" ]] || return 0
    done
    return 1
}

# from_kit <origine> <chemin relatif> : la preuve que le kit a installé ce fichier. Le manifeste le
# liste ; sans manifeste (installation plus ancienne), le kit, et l'addon, étaient là avant ce run.
from_kit() {
    if [[ -f "$TARGET/.claude/kit-manifest" ]]; then
        # La ligne exacte, fin CRLF comprise (checkout avec core.autocrlf).
        grep -Fxq -e "$2" -e "$2"$'\r' "$TARGET/.claude/kit-manifest"
    elif [[ "$1" == core ]]; then
        $KIT_WAS_HERE
    else
        $KIT_WAS_HERE && [[ " ${ADDONS_BEFORE[*]:-} " == *" $1 "* ]]
    fi
}

# retire_prompts : avant toute copie, sauvegarde puis supprime les prompts que le kit ne livre plus.
# Sans preuve, ou derrière un lien, le fichier reste. Les prompts d'un addon attendent un run qui
# le choisit : sans lui, ce qui les remplace n'est pas copié.
retire_prompts() {
    local entry origin rel
    local -a doomed=()
    # Passe 1 : décider et sauvegarder. Tout échec arrête le run avant la moindre suppression.
    for entry in "${RETIRED_PROMPTS[@]}"; do
        origin="${entry%% *}"
        rel="${entry#* }"
        [[ -e "$TARGET/$rel" || -L "$TARGET/$rel" ]] || continue
        if ! from_kit "$origin" "$rel"; then
            [[ -f "$TARGET/.claude/kit-manifest" || "$origin" == fastapi && "$WITH_FASTAPI" == false ]] \
                || RETIRED_LEFT+=("$rel : rien ne prouve que le kit l'a installé")
            continue
        fi
        if [[ "$origin" == fastapi ]] && ! $WITH_FASTAPI; then
            RETIRED_WAITING+=("$rel")
            continue
        fi
        if in_target_link "$rel" || [[ ! -f "$TARGET/$rel" ]]; then
            RETIRED_LEFT+=("$rel : lien symbolique, ou pas un fichier")
            RETIRED_DISOWNED+=("$rel")
            continue
        fi
        backup_kit_file "$rel"
        if ! cmp -s "$TARGET/$rel" "$TARGET/$KIT_BACKUP/$rel"; then
            echo "erreur: la sauvegarde de $rel diffère de l'original ; rien n'est supprimé." >&2
            exit 1
        fi
        doomed+=("$rel")
    done
    [[ ${#doomed[@]} -gt 0 ]] || return 0
    # Passe 2 : supprimer, en l'annonçant à mesure ; un run qui s'arrête plus loin l'a déjà dit.
    echo "prompts retirés, supprimés à mesure ; ta copie est dans $KIT_BACKUP/ :"
    for rel in "${doomed[@]}"; do
        rm -f -- "$TARGET/$rel"
        printf '  %s\n' "$rel"
        RETIRED_DONE+=("$rel")
    done
}

# resolve_prompt_winners : un prompt que livre aussi un addon, quand aucun addon choisi par ce
# run ne l'a pris : l'addon installé par un run précédent (son marqueur, lu avant les copies)
# gagne ; deux tels addons → le fichier reste en place.
resolve_prompt_winners() {
    local i rel src a cands
    for i in "${!PROMPT_RELS[@]}"; do
        rel="${PROMPT_RELS[$i]}"
        src="${PROMPT_SRCS[$i]}"
        [[ "$src" == "$KIT_DIR/.claude/"* ]] || continue
        cands=()
        for a in "${ADDONS_BEFORE[@]:-}"; do
            [[ -n "$a" && -f "$KIT_DIR/addons/$a/${rel#.claude/}" ]] && cands+=("$KIT_DIR/addons/$a/${rel#.claude/}")
        done
        if [[ ${#cands[@]} -eq 1 ]]; then
            PROMPT_SRCS[i]="${cands[0]}"
        elif [[ ${#cands[@]} -ge 2 ]]; then
            PROMPT_SRCS[i]=""
            if [[ -e "$TARGET/$rel" ]] && ! cmp -s "$TARGET/$rel" "${cands[0]}" \
                    && ! cmp -s "$TARGET/$rel" "${cands[1]}"; then
                PROMPT_KEPT+=("$rel")
            fi
        fi
    done
}

# flush_prompts : chaque prompt copié une fois depuis sa source gagnante (copy_kit).
flush_prompts() {
    local i
    for i in "${!PROMPT_RELS[@]}"; do
        if [[ -n "${PROMPT_SRCS[$i]}" ]]; then
            copy_kit "${PROMPT_SRCS[$i]}" "$TARGET/${PROMPT_RELS[$i]}"
        fi
    done
}

# write_manifest : .claude/kit-manifest, trié, après les copies : les prompts de ce run, plus
# les entrées d'un run précédent dont le fichier existe encore, sauf celles que retire_prompts a
# laissées au projet ; et les prompts retirés qui attendent leur addon. Écrit d'un coup (tmp + mv).
write_manifest() {
    local man="$TARGET/.claude/kit-manifest" tmp line
    tmp="$(mktemp "$TARGET/.claude/.kit-manifest.XXXXXX")"
    {
        printf '%s\n' "${PROMPT_RELS[@]}"
        for line in "${RETIRED_WAITING[@]:-}"; do
            [[ -z "$line" ]] || printf '%s\n' "$line"
        done
        if [[ -f "$man" ]]; then
            while IFS= read -r line || [[ -n "$line" ]]; do
                line="${line%$'\r'}"
                [[ "$line" =~ ^\.claude/(agents|commands|skills|guides)/[A-Za-z0-9._/-]+$ ]] || continue
                [[ "/$line/" == */../* || "/$line/" == */./* ]] && continue
                [[ " ${RETIRED_DISOWNED[*]:-} " == *" $line "* ]] && continue
                if [[ -f "$TARGET/$line" ]]; then printf '%s\n' "$line"; fi
            done <"$man"
        fi
    } | LC_ALL=C sort -u >"$tmp"
    mv "$tmp" "$man"
}

# seed_overlays : les modèles d'overlay du kit, copiés une fois ; un overlay existant est au
# projet (copy_file : .new seulement s'il diffère du modèle).
seed_overlays() {
    local f dst
    [[ -d "$KIT_DIR/templates/overlays" ]] || return 0
    while IFS= read -r -d '' f; do
        dst="$TARGET/.claude/overlays/${f#"$KIT_DIR/templates/overlays/"}"
        if [[ -e "$dst" ]] && cmp -s "$f" "$dst"; then continue; fi
        copy_file "$f" "$dst"
    done < <(find "$KIT_DIR/templates/overlays" -type f -name '*.md' -print0)
}

# copy_override <source> <destination>
# L'addon remplace le fichier générique que CE run vient d'installer.
# Si le fichier préexistait dans le projet, on retombe sur le .new.
copy_override() {
    local src="$1" dst="$2" f
    for f in "${INSTALLED[@]:-}"; do
        if [[ "$f" == "$dst" ]]; then
            cp "$src" "$dst"
            return
        fi
    done
    copy_file "$src" "$dst"
}

# install_deploy <cible>
# Assemble deploy.yml : le squelette + jusqu'a quatre fragments de la cible.
# Un seul squelette, un fichier par fragment : les quatre proprietes du CD
# n'existent qu'a un endroit et ne peuvent pas diverger d'une cible a l'autre.
#
#   <cible>.yml    le step Publish            OBLIGATOIRE
#   <cible>.perms  une permission en plus     optionnel (pages, ghcr)
#   <cible>.environment  le bloc `environment:` entier  optionnel (pages)
#                        PAS `.env` : ce suffixe est celui des fichiers de
#                        secrets, et protect-files.sh refuse de les lire.
#
# CONTRAT : chaque fragment porte SA PROPRE indentation, awk les recopie tels
# quels. C'etait vrai de trois fragments sur quatre et faux de `.environment`,
# a qui awk ajoutait six espaces — un fragment ecrit en regardant son voisin
# indente produisait alors un bloc a deux niveaux, YAML invalide, visible
# seulement chez GitHub. Une seule regle, pour les quatre.
#   <cible>.spa    le fallback SPA            optionnel (ssh/ghcr : cote nginx)
#
# Un fragment absent n'est pas une erreur : le marqueur disparait, sauf pour
# l'environment qui retombe sur `production`.
install_deploy() {
    local target="$1"
    local skeleton="$KIT_DIR/templates/github/deploy.yml"
    local step="$DEPLOY_DIR/$target.yml"
    local perms="$DEPLOY_DIR/$target.perms"   # optionnels : la plupart des cibles
    local envf="$DEPLOY_DIR/$target.environment"  # n'en ont aucun
    local spa="$DEPLOY_DIR/$target.spa"
    local out

    # awk lit les snippets avec `getline < fichier`, qui retourne -1 sur un
    # fichier absent SANS erreur et sans executer le corps de boucle. Le
    # marqueur serait alors consomme et remplace par rien : un deploy.yml sans
    # step Publish, qui parse, qui tourne, et qui reussit en ne deployant rien.
    # Exactement l'etat que `none.yml` existe pour rendre impossible. On refuse
    # ici, bruyamment, plutot que de faire confiance a awk.
    if [[ -z "$target" ]]; then
        echo "erreur interne: install_deploy appelee sans cible." >&2
        exit 1
    fi
    if [[ ! -f "$step" ]]; then
        echo "erreur: snippet de deploiement introuvable : $step" >&2
        exit 1
    fi

    out="$(mktemp)"

    awk -v step="$step" -v perms="$perms" -v envf="$envf" -v spa="$spa" '
        /# >>> PUBLISH_PERMISSIONS <<</ {
            while ((getline line < perms) > 0) print line
            close(perms); next
        }
        # Le seul marqueur avec un defaut : sans fragment, le bloc standard.
        /# >>> PUBLISH_ENVIRONMENT <<</ {
            n = 0
            while ((getline line < envf) > 0) { print line; n++ }
            close(envf)
            if (n == 0) {
                print "      name: production"
                print "      url: ${{ vars.PRODUCTION_URL }}"
            }
            next
        }
        /# >>> PUBLISH_SPA <<</ {
            while ((getline line < spa) > 0) print line
            close(spa); next
        }
        /# >>> PUBLISH_STEP <<</ {
            while ((getline line < step) > 0) print line
            close(step); next
        }
        { print }
    ' "$skeleton" > "$out"

    # Ceinture et bretelles : awk traite un fichier illisible comme un fichier
    # vide. Si un marqueur a survecu, ou si le step Publish n'est pas la, on
    # refuse — c'est exactement l'artefact que ce montage existe pour empecher.
    if grep -q '>>>' "$out" || ! grep -q 'name: Publish' "$out"; then
        echo "erreur: assemblage de deploy.yml incomplet pour '$target'." >&2
        rm -f "$out"; exit 1
    fi

    copy_file "$out" "$TARGET/.github/workflows/deploy.yml"
    rm -f "$out"
}

# glob_escape <chaîne>
# Échappe \ (d'abord), [, * et ? : un chemin de kit qui en contient reste littéral
# dans un motif `find -path` (IN99).
glob_escape() {
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\[/\\[}"
    s="${s//\*/\\*}"
    s="${s//\?/\\?}"
    printf '%s' "$s"
}

# copy_tree <source dir> <destination dir>
# Ignore les artefacts de build : un .pyc compilé sur la machine du kit n'a rien
# à faire dans le projet cible, et .claude/ est présenté comme lisible.
# Les fichiers runtime du kit (RUNTIME_PATHS de kit-doctor.py) ne partent jamais ;
# IN98 vérifie que les deux listes concordent. `$src` est le préfixe des motifs
# -path, échappé ; `$src_dir` le vrai dossier.
copy_tree() {
    local src_dir="$1" dst="$2" src rel
    src="$(glob_escape "$src_dir")"
    while IFS= read -r -d '' f; do
        rel="${f#"$src_dir"/}"
        case "$dst/$rel" in
            "$TARGET/.claude/hooks/"* | "$TARGET/.claude/scripts/"*) copy_kit "$f" "$dst/$rel" ;;
            "$TARGET/.claude/agents/"* | "$TARGET/.claude/commands/"* | "$TARGET/.claude/skills/"* \
                | "$TARGET/.claude/guides/"*) prompt_source "$f" "${dst#"$TARGET"/}/$rel" ;;
            *) copy_file "$f" "$dst/$rel" ;;
        esac
    done < <(find "$src_dir" \
        \( -name '__pycache__' -o -name '.tdd-red' -o -name 'worktrees' -o -name 'kit-backup' \
           -o -path "$src/overlays" \) -prune -o \
        -type f ! -name '*.pyc' ! -name '.DS_Store' ! -name 'settings.json' \
                 ! -name '.loop-record.json' ! -name '.loop-record.lock' \
                 ! -path "$src/project.json" \
                 ! -name '.hook-timings.log' ! -name '.eslint-queue*' \
                 ! -path "$src/.tdd-unfrozen" ! -path "$src/.token-*" \
                 ! -path "$src/.restart-ready" ! -path "$src/.codex-ready" \
                 ! -path "$src/.quota-warning" ! -path "$src/.kit-health.jsonl" \
                 ! -path "$src/settings.local.json" ! -path "$src/project.snapshot.json" \
                 ! -path "$src/project.proposed.json" ! -path "$src/INSTALL_PROFILE" \
                 ! -path "$src/.kit-snapshot" ! -path "$src/.fullset-record.json" \
                 ! -path "$src/.fullset-record.lock" ! -path "$src/hooks/probe" -print0)
}

# migrate_config <target>
# `.claude/project.json` n'est jamais copié : `project_config.py migrate` (celui du kit)
# l'écrit à partir des hooks de la cible, lus AVANT que copy_kit ne les écrase (créé s'il
# manque, v1 mis à niveau, v2 laissé tel quel). Un fichier invalide reste intact :
# l'install le signale et continue.
# KIT_WAS_HERE : la cible avait déjà un kit, donc une migration sans valeur trouvée le dit.
migrate_config() {
    local out rc=0 mode=()
    if ! command -v python3 &> /dev/null; then
        echo "  ! python3 absent : .claude/project.json non migré (installe python3, puis relance install.sh)." >&2
        return 0
    fi
    ! ${KIT_WAS_HERE:-false} || mode=(--existing)
    out="$(python3 -I -B "$KIT_DIR/.claude/hooks/project_config.py" migrate "$1" ${mode[@]+"${mode[@]}"} 2>&1)" || rc=$?
    [[ -z "$out" ]] || printf '  %s\n' "$out"
    if [[ "$rc" != 0 ]]; then
        echo "  ! .claude/project.json invalide, laissé intact : corrige-le, puis relance install.sh ou /kit:init." >&2
    fi
    return 0
}

# The P1 and prompt allow lists the kit's settings.json carries, kept here as the one written
# copy the contract suites compare it with (test-workflow-contracts.sh, test-install.sh).
# shellcheck disable=SC2034  # read by the suites, not by install.sh
P1_ALLOWS='["Bash(git add *)", "Bash(git commit -m *)", "Bash(git switch -c *)",
            "Bash(git branch --show-current)", "Bash(git worktree list)"]'
RETIRED_ALLOWS='["Bash(pnpm build *)", "Bash(pnpm test:run *)", "Bash(pnpm test:coverage *)",
                 "Bash(pnpm lint *)", "Bash(pnpm typecheck *)", "Bash(pnpm vitest run *)",
                 "Bash(pnpm exec vitest run *)", "Bash(pnpm exec tsc --noEmit *)",
                 "Bash(pnpm exec playwright test *)",
                 "Bash(bash .claude/hooks/test-install.sh)", "Bash(bash .claude/hooks/test-install.sh *)",
                 "Bash(bash .claude/hooks/test-workflow-contracts.sh)",
                 "Bash(bash .claude/hooks/test-workflow-contracts.sh *)",
                 "Bash(.claude/scripts/kit-lint.sh)", "Bash(.claude/scripts/kit-lint.sh *)",
                 "Bash(bash .claude/hooks/test-kit-lint.sh)", "Bash(bash .claude/hooks/test-kit-lint.sh *)",
                 "Bash(.claude/scripts/kit-suites.sh)", "Bash(.claude/scripts/kit-suites.sh *)",
                 "Bash(bash .claude/hooks/test-kit-suites.sh)", "Bash(bash .claude/hooks/test-kit-suites.sh *)",
                 "Bash(python3 .claude/hooks/kit-fullset.py fingerprint)",
                 "Bash(python3 .claude/hooks/kit-fullset.py run -- .claude/scripts/kit-suites.sh)",
                 "Bash(python3 .claude/hooks/kit-fullset.py gate -- .claude/scripts/kit-suites.sh)",
                 "Bash(bash .claude/hooks/test-fullset.sh)",
                 "Bash(bash .claude/hooks/test-fullset.sh *)"]'
# shellcheck disable=SC2034  # read by the suites, not by install.sh
PROMPT_ALLOWS='["Bash(pnpm exec tsc --noEmit)",
  "Bash(python3 .claude/hooks/kit-attempts.py *)", "Bash(python3 .claude/hooks/kit-health.py *)",
  "Bash(python3 .claude/hooks/kit-doctor.py)",
  "Bash(python3 .claude/hooks/kit-doctor.py *)", "Bash(python3 -I .claude/hooks/project_config.py detect-server-roots .)",
  "Bash(.claude/scripts/small-dispatch-check.sh *)",
  "Bash(.claude/scripts/small-paths.sh *)", "Bash(.claude/scripts/small-plan.sh *)",
  "Bash(.claude/scripts/small-scope.sh *)", "Bash(python3 .claude/hooks/loop-record.py --clear)", "Bash(python3 .claude/hooks/loop-record.py --block)",
  "Bash(python3 .claude/hooks/loop-record.py --mode)", "Bash(python3 .claude/hooks/loop-record.py --guarded-block)",
  "Bash(.claude/scripts/loop-pr-state.sh *)", "Bash(python3 .claude/scripts/kit-track.py fork *)", "Bash(python3 .claude/hooks/kit-pr-body.py --base *)", "Bash(.claude/scripts/case-hash.sh *)", "Bash(git fetch)", "Bash(git fetch *)", "Bash(git stash list)",
  "Bash(python3 .claude/hooks/kit-gate-route.py *)", "Bash(python3 .claude/hooks/kit-audit-surface.py *)",
  "Bash(bash .claude/hooks/test-attempts.sh)", "Bash(bash .claude/hooks/test-attempts.sh *)",
  "Bash(bash .claude/hooks/test-audit-surface.sh)", "Bash(bash .claude/hooks/test-audit-surface.sh *)",
  "Bash(bash .claude/hooks/test-gate-route.sh)", "Bash(bash .claude/hooks/test-gate-route.sh *)",
  "Bash(bash .claude/hooks/test-hooks.sh)", "Bash(bash .claude/hooks/test-hooks.sh *)",
  "Bash(bash .claude/hooks/test-kit-doctor.sh)", "Bash(bash .claude/hooks/test-kit-doctor.sh *)",
  "Bash(bash .claude/hooks/test-measure.sh)", "Bash(bash .claude/hooks/test-measure.sh *)",
  "Bash(bash .claude/hooks/test-rules-floor.sh)", "Bash(bash .claude/hooks/test-rules-floor.sh *)",
  "Bash(bash .claude/hooks/test-small-lane.sh)", "Bash(bash .claude/hooks/test-small-lane.sh *)"]'

# install_settings <target settings> <react true|false>
# settings.json is the one kit file that must merge on every update: a .new here
# means newly added hooks stay mute. User keys win; selected hook groups merge by
# event + matcher and commands remain unique, a leading `$CLAUDE_PROJECT_DIR/` ignored:
# an older kit's relative `.claude/hooks/x` and the current form are one hook, and the
# kit's entry wins. Re-running is byte-stable.
# permissions.deny is a union in order, never `unique`: the target's entries
# first, then the kit's missing ones, so `Read(!.env.example)` stays after
# `Read(.env.*)` (sorting would put the `!` first and carve nothing).
# P1: the narrow git allows are always unioned in (a defaultMode the target already
# set wins, $new * $old): the guard hooks that
# police it are overwritten from the kit by this same run (copy_kit), so they are
# current. The nine retired
# argument wildcards of the test/lint/build/typecheck runners go from every target,
# with the kit-development allows (the suites and tools listed in RETIRED_ALLOWS
# after the runners) that stay in the kit's own settings; the bare gate forms
# and everything else stay.
install_settings() {
    local target="$1" react="$2" selected tmp
    selected="$(mktemp)"
    tmp="$(mktemp)"

    if $react; then
        cp "$KIT_DIR/.claude/settings.json" "$selected"
    else
        jq '
          def core:
            (.command | endswith("protect-files.sh") or
                        endswith("english-comments.py") or
                        endswith("prevent-destructive-commands.sh") or
                        endswith("enforce-git-workflow.sh") or
                        endswith("auto-approve-config.sh") or
                        endswith("loop-record.py") or
                        endswith("phase-restart.py") or
                        endswith("next-feature-on-clear.py"));
          .hooks |= with_entries(
            .value |= [ .[] | .hooks |= map(select(core)) | select(.hooks | length > 0) ]
          )
        ' "$KIT_DIR/.claude/settings.json" > "$selected"
    fi

    jq --argjson retired "$RETIRED_ALLOWS" '.permissions.allow = ((.permissions.allow // []) - $retired)' \
        "$selected" > "$tmp"
    mv "$tmp" "$selected"
    tmp="$(mktemp)"

    mkdir -p "$(dirname "$target")"
    if [[ ! -e "$target" ]]; then
        cp "$selected" "$target"
        INSTALLED+=("$target")
        rm -f "$selected" "$tmp"
        return
    fi

    jq -s --argjson retired "$RETIRED_ALLOWS" '
      def hook_key:
        .command // "" | sub("^\"?\\$\\{?CLAUDE_PROJECT_DIR\\}?\"?/"; "");
      def merged_groups($groups):
        $groups
        | group_by(.matcher // "__all__")
        | map(.[0] as $base
              | $base + {hooks: ([.[].hooks[]] | group_by(hook_key) | map(last))});
      .[0] as $old | .[1] as $new
      | ($new * $old)
      | .permissions.allow = ((($old.permissions.allow // []) + ($new.permissions.allow // [])) | unique)
      | ($old.permissions.deny // []) as $own
      | .permissions.deny = ($own + [($new.permissions.deny // [])[] | . as $x | select($own | any(. == $x) | not)])
      | if .permissions.deny == [] then del(.permissions.deny) else . end
      | .permissions.allow -= $retired
      | .hooks =(reduce (($old.hooks // {}) + ($new.hooks // {}) | keys[]) as $event ({};
          .[$event] = merged_groups((($old.hooks[$event] // []) + ($new.hooks[$event] // [])))))
    ' "$target" "$selected" > "$tmp"
    if jq -e --slurpfile candidate "$tmp" '. == $candidate[0]' "$target" >/dev/null; then
        rm -f "$tmp"
    else
        mv "$tmp" "$target"
    fi
    rm -f "$selected"
}

# wire_fastapi <target>
# Câble ce qui peut l'être SANS risque : uniquement les fichiers que CE run vient
# d'installer (donc dont le kit est propriétaire). Un fichier préexistant n'est
# jamais réécrit — il repart en instruction manuelle, comme le reste.
#
# Ce qui est câblé ici : les 6 hooks dans settings.json, app et alembic dans
# protected_dirs (.claude/project.json). 07-backend.md n'a pas de ligne @ : son en-tête
# `paths:` la charge dès qu'un fichier Python est touché, et une ligne @ l'annulerait.
# Ce qui ne peut pas l'être : 01-stack.md, 00-project.md, 02-architecture.md,
# ship.md, reviewer.md — ils demandent de savoir ce que fait ton projet.
# add_py_hooks <fichier settings.json>  → déclare les 6 hooks de l'addon.
#
# Les trois derniers sont le cycle TDD Python (tdd-require-red-py,
# tdd-freeze-tests-py en Pre, tdd-prove-red-py en Post). Le timeout du prouveur
# est le seul qui compte : il lance pytest, donc il est aligné sur les 180 s du
# tdd-prove-red.sh TypeScript et non sur les 5 s des hooks qui ne font que lire.
add_py_hooks() {
    local target="$1" tmp="$1.tmp"
    jq '
          def add_pre($cmd):
            (.hooks.PreToolUse) |= map(
              if .matcher == "Write|Edit"
              then .hooks = ((.hooks + [{type: "command", command: $cmd, timeout: 5}]) | unique_by(.command))
              else . end);
          .hooks.PreToolUse |= ((. // []) +
            (if any(.matcher == "Write|Edit") then []
             else [{matcher: "Write|Edit", hooks: []}] end))
          | .hooks.PostToolUse |= ((. // []) +
            (if any(.matcher == "Write|Edit") then []
             else [{matcher: "Write|Edit", hooks: []}] end))
          | add_pre("$CLAUDE_PROJECT_DIR/.claude/hooks/no-any-type-py.py")
          | add_pre("$CLAUDE_PROJECT_DIR/.claude/hooks/enforce-backend-layers.py")
          | add_pre("$CLAUDE_PROJECT_DIR/.claude/hooks/tdd-require-red-py.py")
          | add_pre("$CLAUDE_PROJECT_DIR/.claude/hooks/tdd-freeze-tests-py.py")
          | (.hooks.PostToolUse) |= map(
              if .matcher == "Write|Edit"
              then .hooks = ((.hooks + [{type: "command",
                               command: "$CLAUDE_PROJECT_DIR/.claude/hooks/ruff-on-save.sh",
                               timeout: 30},
                              {type: "command",
                               command: "$CLAUDE_PROJECT_DIR/.claude/hooks/tdd-prove-red-py.py",
                               timeout: 180}]) | unique_by(.command))
              else . end)
          | .permissions.allow = (((.permissions.allow // []) + [
              "Bash(python -m pytest)", "Bash(python -m pytest *)",
              "Bash(uv run pytest)", "Bash(uv run pytest *)",
              "Bash(mypy *)", "Bash(pyright *)", "Bash(ruff check .)", "Bash(ruff check app)",
              "Bash(ruff check app/)", "Bash(uv audit *)",
              "Bash(uv run ruff check .)", "Bash(uv run ruff check app)", "Bash(uv run ruff check app/)",
              "Bash(uv run mypy app)", "Bash(uv run pyright)"]) | unique)
        ' "$target" > "$tmp" 2>/dev/null && mv "$tmp" "$target"
}

wire_fastapi() {
    local t="$1" f installed_claude=false
    for f in "${INSTALLED[@]:-}"; do
        [[ "$f" == "$t/CLAUDE.md" ]] && installed_claude=true
    done

    if ! command -v jq &> /dev/null; then
        echo "  ! jq absent : déclare les 6 hooks Python à la main (.claude/skills/patterns/FASTAPI-ADDON.md, § 8)." >&2
    elif [[ -e "$t/.claude/settings.json" ]]; then
        add_py_hooks "$t/.claude/settings.json" \
            && echo "  câblé : les 6 hooks Python et les autorisations des gates backend dans .claude/settings.json" \
            || echo "  ! échec du câblage jq : déclare les 6 hooks à la main (.claude/skills/patterns/FASTAPI-ADDON.md, § 8)." >&2
    fi

    for f in "${INSTALLED[@]:-}"; do
        if [[ "$f" == "$t/.claude/rules/07-backend.md" ]]; then
            echo "  règle 07-backend.md : chargée dès qu'un fichier Python est touché, sans ligne @ dans CLAUDE.md"
        fi
    done

    local wired=""
    if ! command -v python3 &> /dev/null; then
        echo "  ! python3 absent : fastapi non câblé dans .claude/project.json." >&2
    elif wired="$(python3 -I -B "$KIT_DIR/.claude/hooks/project_config.py" wire "$t" fastapi)"; then
        if [[ "$wired" == *protected_dirs=changed* ]]; then
            echo "  câblé : app et alembic dans .claude/project.json (protected_dirs)"
        fi
    else
        echo "  ! .claude/project.json illisible : fastapi non câblé (lance /kit:doctor)." >&2
    fi

    # protected_dirs est écrit deux fois — .claude/project.json l'applique,
    # CLAUDE.md le déclare — et le kit dit partout de changer les deux ensemble.
    # Câbler le seul project.json laissait une divergence créée par l'installeur
    # lui-même, que /kit:doctor signalait sur une install neuve.
    if $installed_claude && ! grep -q '`alembic/`' "$t/CLAUDE.md"; then
        perl -0pi -e 's{(Recursive delete on: `src/`, `shared/`,)}{$1 `app/`, `alembic/`,}' "$t/CLAUDE.md"
        echo "  câblé : app/ et alembic/ dans la liste protégée de CLAUDE.md"
    elif ! grep -q '`alembic/`' "$t/CLAUDE.md"; then
        echo "  ! CLAUDE.md préexistant : ajoute \`app/\` et \`alembic/\` à ta liste de" >&2
        echo "    dossiers protégés. project.json les a, sa copie déclarée non —" >&2
        echo "    /kit:doctor signale la paire." >&2
    fi
}

# wire_nextjs <target>
# Le composition root de 02-architecture.md (`src/app/layout.tsx`) et
# `data_client.composition_roots` de .claude/project.json sont jumeaux : sans ce
# câblage, /kit:doctor signale composition-roots sur une install neuve.
# `project_config.py wire` ne change la valeur que si elle est encore celle par défaut.
wire_nextjs() {
    local t="$1" wired=""
    if ! command -v python3 &> /dev/null; then
        echo "  ! python3 absent : nextjs non câblé dans .claude/project.json." >&2
    else
        wired="$(python3 -I -B "$KIT_DIR/.claude/hooks/project_config.py" wire "$t" nextjs)" \
            || echo "  ! .claude/project.json illisible : nextjs non câblé (lance /kit:doctor)." >&2
    fi
    if [[ "$wired" == *composition_roots* ]]; then
        echo "  câblé : app/layout.tsx dans .claude/project.json (composition_roots)"
    elif ! grep -q '"app/layout.tsx"' "$t/.claude/project.json" 2>/dev/null; then
        echo "  ! composition_roots déjà personnalisé dans .claude/project.json : mets" >&2
        echo "    data_client.composition_roots à [\"app/layout.tsx\"] à la main." >&2
    fi
}

# wire_supabase <target>
# Une seule chose, et c'est la plus coûteuse à oublier : le client vit en
# `src/lib/supabase.ts` avec cet addon, alors que `.claude/project.json` garde
# `lib/client` par défaut. Non câblé, `enforce-architecture.py` surveille un module
# que personne n'importe : le vrai client passe partout, silencieusement, pendant
# que 01-stack.md affirme que la couche est couverte. /kit:doctor le signale en
# DIVERGENCE data-client — autant ne pas le créer.
#
# `project_config.py wire` ne change data_client que s'il est encore à la valeur
# par défaut : un projet qui a déjà ses propres valeurs les garde.
wire_supabase() {
    local t="$1" f installed_claude=false
    for f in "${INSTALLED[@]:-}"; do
        [[ "$f" == "$t/CLAUDE.md" ]] && installed_claude=true
    done

    local wired=""
    if ! command -v python3 &> /dev/null; then
        echo "  ! python3 absent : supabase non câblé dans .claude/project.json." >&2
    else
        wired="$(python3 -I -B "$KIT_DIR/.claude/hooks/project_config.py" wire "$t" supabase)" \
            || echo "  ! .claude/project.json illisible : supabase non câblé (lance /kit:doctor)." >&2
    fi
    if [[ "$wired" == *data_client=changed* ]]; then
        echo "  câblé : lib/supabase dans .claude/project.json (data_client)"
        # Les templates du kit restent tels quels (prompts du kit) : ils disent de lire
        # data_client.module dans .claude/project.json. Seule la règle du projet change.
        [[ -f "$t/.claude/rules/05-testing.md" ]] && perl -pi -e \
            's{`lib/client\.ts`}{`lib/supabase.ts`}' "$t/.claude/rules/05-testing.md"
    elif ! grep -q '"lib/supabase"' "$t/.claude/project.json" 2>/dev/null; then
        echo "  ! data_client déjà personnalisé dans .claude/project.json : mets" >&2
        echo "    data_client.module à \"lib/supabase\" à la main si c'est le client." >&2
    fi
    [[ "$wired" == *protected_dirs=changed* ]] && echo "  câblé : supabase dans .claude/project.json (protected_dirs)"

    # `supabase/` porte les migrations et les edge functions : un rm -rf dessus
    # coûte le schéma. Les deux copies de la liste bougent ensemble, sinon
    # l'installeur fabrique lui-même la divergence que /kit:doctor signale.
    if $installed_claude && ! grep -q '`supabase/`' "$t/CLAUDE.md"; then
        perl -0pi -e 's{(Recursive delete on: `src/`, `shared/`,)}{$1 `supabase/`,}' "$t/CLAUDE.md"
        echo "  câblé : supabase/ dans la liste protégée de CLAUDE.md"
    elif ! grep -q '`supabase/`' "$t/CLAUDE.md"; then
        echo "  ! CLAUDE.md préexistant : ajoute \`supabase/\` à ta liste de dossiers" >&2
        echo "    protégés. project.json l'a, sa copie déclarée non — /kit:doctor" >&2
        echo "    signale la paire." >&2
    fi
}

# ensure_gitignore <target>
# `.claude/` est versionné — les règles, hooks, agents et commandes SONT le kit.
# Ce que les hooks y ÉCRIVENT à l'exécution ne l'est pas : c'est par session et
# par machine. Le kit connaît cette liste (elle est dans son propre .gitignore) et
# ne la livrait pas : le message de fin ne citait que `.claude/worktrees/`, et les
# six autres arrivaient sans un mot.
#
# Idempotent : le marqueur suffit à ne jamais écrire deux fois. Ajoute seulement,
# ne réécrit ni ne réordonne — un .gitignore existant appartient au projet.
GITIGNORE_MARK="# === LoopKit — état de session ==="
# L'ancien libellé sert encore de clé : un projet installé avant le renommage
# porte celui-là, et sans cette ligne il recevrait un SECOND bloc identique.
GITIGNORE_MARK_LEGACY="# === Claude Workflow Kit — état de session ==="
ensure_gitignore() {
    local gi="$1/.gitignore"
    if [[ -f "$gi" ]] && grep -qF -e "$GITIGNORE_MARK" -e "$GITIGNORE_MARK_LEGACY" "$gi"; then
        # A block written by an older kit lacks the names added since: append
        # only the missing lines, never the block twice.
        local line
        for line in .claude/.restart-ready .claude/.token-delegate .claude/.token-context .claude/.token-restart-request 'docs/work/*/handoff.md' handoff-codex.md \
            .claude/.kit-health.jsonl .claude/settings.local.json __pycache__/ .ruff_cache/ \
            '*.pem' '*.key' 'credentials.*' .pr-shots/ 'docs/work/*/pr-body.md' .claude/kit-backup/ .claude/.loop-record.json .claude/.loop-record.lock \
            'docs/work/*/codex-last-message.txt' '**/e2e/.auth/' '**/playwright-report/' '**/test-results/'; do
            if ! grep -qxF "$line" "$gi"; then
                # An unterminated last line would swallow the first one appended.
                [[ -s "$gi" && -n "$(tail -c 1 "$gi")" ]] && printf '\n' >> "$gi"
                printf '%s\n' "$line" >> "$gi"
                GITIGNORE_FILLED=$((GITIGNORE_FILLED + 1))
            fi
        done
        return
    fi
    [[ -f "$gi" ]] && printf '\n' >> "$gi"
    printf '%s\n' "$GITIGNORE_MARK" >> "$gi"
    # Heredoc protégé : les backticks des commentaires ci-dessous sont du texte, jamais exécutés.
    cat >> "$gi" <<'EOF'
# Écrit à l'exécution par les hooks et le status line. Jamais versionné :
# committer ça, c'est expédier à toute l'équipe les seuils de contexte et les
# marqueurs TDD d'un seul poste.
.claude/worktrees/
.claude/.hook-timings.log
.claude/.kit-health.jsonl
.claude/settings.local.json
__pycache__/
.ruff_cache/
.claude/.eslint-queue
.claude/.eslint-queue.*
.claude/.token-delegate
.claude/.token-warning
.claude/.token-stop-agents
.claude/.token-context
.claude/.token-restart-request
.claude/.restart-ready
.claude/.codex-ready
.claude/.quota-warning
.claude/.tdd-red/
.claude/.loop-record.json
.claude/.loop-record.lock
# Les sauvegardes du code du kit qu'install.sh a remplacé : à toi de les supprimer.
.claude/kit-backup/
# Le handoff d'une session interrompue : local, périmé dès qu'on reprend.
# handoff-codex.md et .codex-ready sont les noms d'avant 0.2.
docs/work/*/handoff.md
handoff-codex.md
# Le dernier message de Codex (codex-handoff.sh) : réécrit à chaque run, jamais versionné.
docs/work/*/codex-last-message.txt
# Captures d'écran de PR (e2e-tester) : publiées sur la branche pr-assets, jamais ici.
.pr-shots/
# Session enregistrée et rapports de Playwright : des cookies et des traces, jamais versionnés.
**/e2e/.auth/
**/playwright-report/
**/test-results/
# Le corps de PR de /loop:ship : écrit une fois, périmé après la PR, et non suivi il bloque `git worktree remove`.
docs/work/*/pr-body.md
# Clés et identifiants : protect-files.sh refuse de les lire, git add les refuse
# aussi ; ignorés ici pour qu'un `git add .` ne les liste même pas.
*.pem
*.key
credentials.*
# .claude/.tdd-unfrozen n'est délibérément PAS ignoré : toute la raison d'être de
# la liste d'exceptions TDD est d'être visible en review (.claude/rules/05-testing.md).
EOF
    GITIGNORE_TOUCHED=1
}

# La cible du CD est une decision, pas un defaut. Trois chemins :
#   --deploy=<x>        explicite, scriptable, valide contre les fichiers presents
#   terminal, sans flag on demande
#   script, sans flag   `none`, et le workflow echoue tant que personne n'a choisi
# Deux options qui se contredisent ne se departagent pas en silence. Avant, la
# combinaison passait a exit 0 en ignorant --deploy, et le message de fin
# conseillait de relancer avec --deploy — exactement ce que l'utilisateur venait
# de faire.
if $NO_CI && [[ -n "$DEPLOY_TARGET" ]]; then
    echo "erreur: --no-ci et --deploy=$DEPLOY_TARGET se contredisent." >&2
    echo "       --no-ci n'installe aucun workflow, donc aucune cible de CD." >&2
    echo "       Garde l'un des deux." >&2
    exit 1
fi

NEXT_PROJECT=false
if $WITH_NEXTJS || [[ -n "$TARGET" && -e "$TARGET/$(addon_marker nextjs)" ]]; then
    NEXT_PROJECT=true
fi
if $NEXT_PROJECT && [[ -n "$DEPLOY_TARGET" ]]; then
    echo "erreur: --nextjs et --deploy=$DEPLOY_TARGET : le CD d'une app Next n'est pas couvert par le kit." >&2
    echo "       Un projet --nextjs reçoit le CI (.github/workflows/ci.yml), jamais de deploy.yml." >&2
    echo "       Relance sans --deploy." >&2
    exit 1
fi

# La cible est validee des qu'elle est donnee, quoi qu'il arrive ensuite. Sous
# --no-ci, la validation etait court-circuitee et une faute de frappe passait.
if [[ -n "$DEPLOY_TARGET" ]] && ! deploy_is_valid "$DEPLOY_TARGET"; then
    echo "erreur: cible de deploiement inconnue '$DEPLOY_TARGET'." >&2
    echo "       connues : ${DEPLOY_TARGETS[*]}" >&2
    exit 1
fi

if $NO_CI; then
    :   # explicite : rien a demander, rien a installer cote GitHub
elif [[ -z "$DEPLOY_TARGET" && -t 0 ]]; then
    # La premiere question est celle du remote, pas celle de l'hebergeur. Un
    # projet sans depot distant n'a pas un CD a choisir, il n'a pas de CI du
    # tout — et lui en poser la question, c'est lui faire choisir entre deux
    # fichiers morts.
    echo
    echo "Ce projet a-t-il un depot GitHub distant ?"
    echo "  non  = projet local. Aucun workflow installe : ils n'y tourneraient"
    echo "         jamais. Les six gates restent tenues par /loop:ship, comme avant."
    read -r -p "  [O/n] : " answer
    case "${answer:-o}" in
        [nN]*) NO_CI=true ;;
    esac
fi

if $NO_CI || $NEXT_PROJECT; then
    DEPLOY_TARGET=""
elif [[ -n "$DEPLOY_TARGET" ]]; then
    :   # deja validee plus haut
elif [[ -t 0 ]]; then
    echo
    echo "Cible du deploiement (CD) — .github/workflows/deploy.yml"
    echo "  Le CI, lui, est installe tel quel dans tous les cas."
    echo "  Chaque cible listera les secrets GitHub a creer, dans le fichier."
    echo "  'none' = pas encore de prod : le workflow echouera expres."
    echo
    PS3="Ton choix : "
    # `select` sort de la boucle sur EOF (Ctrl-D) en laissant `choice` non
    # defini. Sans le garde qui suit, DEPLOY_TARGET restait vide et l'install
    # continuait jusqu'a produire un deploy.yml sans step Publish.
    select choice in "${DEPLOY_TARGETS[@]}"; do
        if [[ -n "${choice:-}" ]]; then
            DEPLOY_TARGET="$choice"
            break
        fi
        echo "  Reponds par un numero." >&2
    done
    if [[ -z "$DEPLOY_TARGET" ]]; then
        echo >&2
        echo "erreur: aucune cible choisie — installation interrompue." >&2
        echo "       relance avec --deploy=<cible> ou --no-ci." >&2
        exit 1
    fi
    echo
else
    DEPLOY_TARGET="none"
fi

# Le pre-push local est optionnel : demande seulement dans un terminal, non par
# defaut. Une fin d'entree (Ctrl-D) vaut non, sans faire echouer `set -e`.
if ! $WITH_LEFTHOOK && [[ -t 0 ]]; then
    echo
    echo "Installer un hook pre-push local (lefthook) ? Il relance typecheck, lint"
    echo "et test:run avant chaque push."
    read -r -p "  [o/N] : " answer || answer=""
    case "$answer" in
        [oOyY]*) WITH_LEFTHOOK=true ;;
    esac
fi

echo "Installation du kit dans : $TARGET"

KIT_WAS_HERE=false
if [[ -e "$TARGET/.claude/hooks/hook-lib.sh" ]]; then
    KIT_WAS_HERE=true
fi
migrate_config "$TARGET"
# Les addons d'un run précédent, lus avant toute copie (leur marqueur est un prompt copié).
ADDONS_BEFORE=()
for a in supabase fastapi nextjs; do
    if [[ -e "$TARGET/$(addon_marker "$a")" ]]; then ADDONS_BEFORE+=("$a"); fi
done
retire_prompts
# Première installation : un manifeste vide avant toute copie, pour qu'un run interrompu ne
# passe jamais pour une installation ancienne, où la présence du kit suffit comme preuve.
if ! $KIT_WAS_HERE && [[ ! -e "$TARGET/.claude/kit-manifest" && ! -L "$TARGET/.claude/kit-manifest" ]]; then
    mkdir -p "$TARGET/.claude"
    : >"$TARGET/.claude/kit-manifest"
fi
copy_tree "$KIT_DIR/.claude" "$TARGET/.claude"
install_settings "$TARGET/.claude/settings.json" "$WITH_REACT_TS"
if $WITH_REACT_TS; then
    printf '%s\n' 'react-ts' > "$TARGET/.claude/INSTALL_PROFILE"
else
    printf '%s\n' 'core' > "$TARGET/.claude/INSTALL_PROFILE"
fi
copy_file "$KIT_DIR/CLAUDE.md" "$TARGET/CLAUDE.md"
copy_file "$KIT_DIR/AGENTS.md" "$TARGET/AGENTS.md"
copy_kit "$KIT_DIR/codex-handoff.sh" "$TARGET/codex-handoff.sh"
copy_kit "$KIT_DIR/workflow.py" "$TARGET/workflow.py"
copy_kit "$KIT_DIR/workflow.sh" "$TARGET/workflow.sh"
copy_file "$KIT_DIR/docs/Claude_Workflows.md" "$TARGET/docs/Claude_Workflows.md"
# La checklist d'adaptation part avec le kit : c'est elle que le message de fin
# et le README désignent, et sans elle le projet cible n'a aucune trace de ce
# qu'il reste à remplir.
copy_file "$KIT_DIR/docs/ADAPTATION.md" "$TARGET/docs/ADAPTATION.md"
# La methode de mesure part avec kit-measure.py, qui la cite.
copy_file "$KIT_DIR/docs/measuring-the-loop.md" "$TARGET/docs/measuring-the-loop.md"

# Le ledger des faits externes deja etablis. Il est FROID par construction :
# .claude/rules/01-stack.md le nomme, /loop:research et doc-researcher le lisent, et
# aucune session ne le paie. Sans cette copie, 01-stack.md pointe dans le vide
# et /kit:doctor (settled-ledger) le signale des la premiere execution.
copy_file "$KIT_DIR/docs/research-cache/settled.md" "$TARGET/docs/research-cache/settled.md"
# patterns/motion.md et patterns/gsap.md renvoient à ces deux caches pour les versions et les licences.
copy_file "$KIT_DIR/docs/research-cache/motion.md" "$TARGET/docs/research-cache/motion.md"
copy_file "$KIT_DIR/docs/research-cache/gsap.md" "$TARGET/docs/research-cache/gsap.md"

# Le miroir serveur des gates. ci.yml est livre tel quel : il ne depend que des
# six scripts declares par 00-project.md, jamais de la forme du code.
# deploy.yml, lui, est ASSEMBLE — squelette + le step Publish de la cible
# choisie. Sur `none`, ce step est un `exit 1` : un CD non configure qui
# "reussit" a ne rien deployer est pire que pas de CD.
# Le contrat est dans .claude/skills/templates/ci.md.
if $NO_CI; then
    echo "  Aucun workflow GitHub (--no-ci ou projet local)."
else
    CI_SOURCE="$KIT_DIR/templates/github/ci.yml"
    if $NEXT_PROJECT; then CI_SOURCE="$KIT_DIR/addons/nextjs/github/ci.yml"; fi
    copy_file "$CI_SOURCE" "$TARGET/.github/workflows/ci.yml"
    copy_file "$KIT_DIR/templates/github/dependabot.yml" "$TARGET/.github/dependabot.yml"
    copy_file "$KIT_DIR/templates/github/CODEOWNERS" "$TARGET/.github/CODEOWNERS"
    if $NEXT_PROJECT; then
        echo "  Next.js : pas de deploy.yml (CD hors périmètre du kit)."
    else
        install_deploy "$DEPLOY_TARGET"
    fi
fi

if $WITH_LEFTHOOK; then
    copy_file "$KIT_DIR/templates/lefthook.yml" "$TARGET/lefthook.yml"
    echo "  lefthook: pnpm add -D lefthook && pnpm exec lefthook install"
fi

if $WITH_SUPABASE; then
    echo "Addon Supabase inclus."
    ADDON="$KIT_DIR/addons/supabase"
    copy_override "$ADDON/rules/01-stack.md" "$TARGET/.claude/rules/01-stack.md"
    copy_override "$ADDON/rules/06-database.md" "$TARGET/.claude/rules/06-database.md"
    prompt_source "$ADDON/commands/database/migration.md" .claude/commands/database/migration.md
    for f in "$ADDON/skills/patterns/"*.md; do
        prompt_source "$f" ".claude/skills/patterns/$(basename "$f")"
    done
    for f in "$ADDON/skills/templates/"*.md; do
        prompt_source "$f" ".claude/skills/templates/$(basename "$f")"
    done
    # Le layer _shared/ des edge functions : du code, pas de la doc.
    copy_tree "$ADDON/functions" "$TARGET/supabase/functions"
    prompt_source "$ADDON/README.md" "$(addon_marker supabase)"
fi

if $WITH_FASTAPI; then
    echo "Addon FastAPI inclus."
    ADDON="$KIT_DIR/addons/fastapi"
    copy_override "$ADDON/rules/06-database.md" "$TARGET/.claude/rules/06-database.md"
    prompt_source "$ADDON/commands/database/migration.md" .claude/commands/database/migration.md
    copy_file "$ADDON/rules/07-backend.md" "$TARGET/.claude/rules/07-backend.md"
    # Le rationnel va dans guides/, jamais chargé au démarrage — même partage que
    # le coeur du kit : un piège reste dans la règle, une rétrospective part ici.
    prompt_source "$ADDON/guides/07-backend.md" .claude/guides/07-backend.md
    for f in "$ADDON/commands/backend/"*.md; do
        prompt_source "$f" ".claude/commands/backend/$(basename "$f")"
    done
    prompt_source "$ADDON/commands/refactor/clean-python.md" .claude/commands/refactor/clean-python.md
    for f in "$ADDON/skills/patterns/"*.md; do
        prompt_source "$f" ".claude/skills/patterns/$(basename "$f")"
    done
    prompt_source "$ADDON/skills/templates/endpoint.md" .claude/skills/templates/endpoint.md
    # Extensions explicites, jamais `*` : le glob nu ramasse aussi le
    # `__pycache__/` que laisse le moindre import des hooks Python, et copy_file
    # fait un `cp` sans -r — il échoue sur un dossier. Un run d'install qui casse
    # là laisse le projet à moitié câblé.
    for f in "$ADDON/hooks/"*.py "$ADDON/hooks/"*.sh; do
        [[ -f "$f" ]] || continue
        # Les tests des hooks de l'addon tournent dans le kit, pas dans le projet.
        [[ "$(basename "$f")" == test_* ]] && continue
        copy_kit "$f" "$TARGET/.claude/hooks/$(basename "$f")"
    done
    prompt_source "$ADDON/README.md" "$(addon_marker fastapi)"

    if $WITH_SUPABASE; then
        echo "  ! Les deux addons écrivent 06-database.md et database/migration.md :" >&2
        echo "    FastAPI a gagné." >&2
        echo "    Fusionne à la main si le projet utilise vraiment les deux." >&2
    fi
fi

if $WITH_NEXTJS; then
    echo "Addon Next.js inclus."
    ADDON="$KIT_DIR/addons/nextjs"
    copy_override "$ADDON/rules/01-stack.md" "$TARGET/.claude/rules/01-stack.md"
    copy_override "$ADDON/rules/02-architecture.md" "$TARGET/.claude/rules/02-architecture.md"
    copy_override "$ADDON/rules/04-state.md" "$TARGET/.claude/rules/04-state.md"
    for f in "$ADDON/skills/patterns/"*.md; do
        prompt_source "$f" ".claude/skills/patterns/$(basename "$f")"
    done
    for f in "$ADDON/skills/templates/"*.md; do
        prompt_source "$f" ".claude/skills/templates/$(basename "$f")"
    done
    prompt_source "$ADDON/README.md" "$(addon_marker nextjs)"
fi

resolve_prompt_winners
flush_prompts
write_manifest
seed_overlays
# Le câblage des addons vient après les prompts : wire_supabase réécrit des templates copiés ici.
if $WITH_SUPABASE; then wire_supabase "$TARGET"; fi
if $WITH_FASTAPI; then wire_fastapi "$TARGET"; fi
if $WITH_NEXTJS; then wire_nextjs "$TARGET"; fi

chmod +x "$TARGET/.claude/hooks/"*.sh "$TARGET/.claude/hooks/"*.py 2>/dev/null || true
chmod +x "$TARGET/.claude/scripts/"*.sh 2>/dev/null || true
chmod +x "$TARGET/codex-handoff.sh" 2>/dev/null || true
chmod +x "$TARGET/workflow.py" "$TARGET/workflow.sh" 2>/dev/null || true

GITIGNORE_TOUCHED=0
GITIGNORE_FILLED=0
ensure_gitignore "$TARGET"

echo
KIT_CODE_LIST=()
PROMPTS_ADAPTED=()
for rel in "${KIT_OVERWRITTEN[@]:-}"; do
    case "$rel" in
        "") ;;
        .claude/agents/* | .claude/commands/* | .claude/skills/* | .claude/guides/*) PROMPTS_ADAPTED+=("$rel") ;;
        *) KIT_CODE_LIST+=("$rel") ;;
    esac
done
if [[ ${#KIT_CODE_LIST[@]} -gt 0 ]]; then
    echo "kit code: ${#KIT_CODE_LIST[@]} fichier(s) remplacé(s) par la version du kit ; l'ancienne version est dans $KIT_BACKUP/ :"
    printf '  %s\n' "${KIT_CODE_LIST[@]}"
    echo
else
    echo "kit code: up to date (aucun fichier du kit à remplacer)."
    echo
fi
if [[ ${#RETIRED_DONE[@]} -gt 0 ]]; then
    echo "prompts retirés : ${#RETIRED_DONE[@]} prompt(s) que le kit ne livre plus, supprimé(s) ; ta copie est dans $KIT_BACKUP/ :"
    printf '  %s\n' "${RETIRED_DONE[@]}"
    echo "  Pour garder ta version, reprends-la de la sauvegarde sous un autre nom."
    for rel in "${RETIRED_DONE[@]}"; do
        if [[ -e "$TARGET/.claude/overlays/${rel#.claude/}" ]]; then
            echo "  Overlay gardé, plus lu par le kit : .claude/overlays/${rel#.claude/}"
        fi
    done
    echo
fi
if [[ ${#RETIRED_LEFT[@]} -gt 0 ]]; then
    echo "prompts retirés du kit mais laissés dans ton projet, à trier à la main :"
    printf '  %s\n' "${RETIRED_LEFT[@]}"
    echo
fi
for entry in "${RETIRED_RULES[@]}"; do
    rel=".claude/rules/${entry%% *}"
    [[ -e "$TARGET/$rel" || -L "$TARGET/$rel" ]] || continue
    echo "règle retirée du kit : $rel. Ton fichier n'a pas été touché. À faire à la main :"
    echo "  1. reprends dans CLAUDE.md la ligne de CLAUDE.md.new qui la remplace (${entry#* }), avec ce que tu avais changé ;"
    echo "  2. enlève @$rel de CLAUDE.md, puis supprime le fichier."
    echo
done
# Une ligne @ charge la règle à chaque session, même avec un en-tête `paths:` : dit, jamais réécrit.
rel=.claude/rules/07-backend.md
if $WITH_FASTAPI && grep -Fq "@$rel" "$TARGET/CLAUDE.md"; then
    n=0
    echo "règle chargée à la demande : $rel ne se charge plus que lorsqu'un fichier Python est touché. Tes fichiers n'ont pas été touchés. À faire à la main :"
    if ! awk 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } /^paths:/ { found = 1 } END { exit !found }' "$TARGET/$rel"; then
        n=$((n + 1))
        echo "  $n. reprends l'en-tête \`paths:\` de $rel.new (ses premières lignes, d'un --- à l'autre) tout en haut de ta règle ;"
    fi
    n=$((n + 1))
    echo "  $n. enlève seulement @$rel de CLAUDE.md, garde le reste de la ligne ;"
    if [[ -f "$TARGET/AGENTS.md.new" ]] && ! grep -Fq 07-backend.md "$TARGET/AGENTS.md"; then
        n=$((n + 1))
        echo "  $n. reprends dans AGENTS.md la ligne qui nomme 07-backend.md, depuis AGENTS.md.new."
    fi
    echo "  D'ici là, la règle se charge à chaque session, comme avant."
    echo
fi
if [[ ${#PROMPT_KEPT[@]} -gt 0 ]]; then
    echo "prompts laissés en place (deux addons installés, aucun choisi par ce run) : ton fichier est gardé tel quel."
    printf '  %s\n' "${PROMPT_KEPT[@]}"
    echo
fi
if [[ ${#PROMPTS_ADAPTED[@]} -gt 0 ]]; then
    echo "prompts adaptés : ${#PROMPTS_ADAPTED[@]} prompt(s) du kit remplacé(s) ; ta copie est dans $KIT_BACKUP/."
    echo "  Porte leurs valeurs dans .claude/overlays/ avec /kit:init (étape Port) :"
    printf '  %s\n' "${PROMPTS_ADAPTED[@]}"
    echo
fi
if [[ ${#SKIPPED[@]} -gt 0 ]]; then
    echo "Déjà présents — écrits en .new, à fusionner à la main :"
    printf '  %s\n' "${SKIPPED[@]}"
    echo
fi

if [[ "$GITIGNORE_TOUCHED" -eq 1 ]]; then
    echo "  .gitignore : bloc « état de session » ajouté (29 chemins : état écrit par les hooks, clés et identifiants, session et rapports de test)."
    echo
elif [[ "$GITIGNORE_FILLED" -gt 0 ]]; then
    echo "  .gitignore : $GITIGNORE_FILLED chemins ajoutés au bloc existant."
    echo
fi
# Une ligne d'ignore n'agit pas sur un fichier déjà suivi. Avertir seulement : l'index appartient au projet.
AUTH_TRACKED=()
while IFS= read -r -d '' f; do AUTH_TRACKED+=("$f"); done \
    < <(git -C "$TARGET" ls-files -z -- ':(glob)**/e2e/.auth/**' 2>/dev/null || true)
if [[ ${#AUTH_TRACKED[@]} -gt 0 ]]; then
    echo "  ATTENTION : git suit déjà des fichiers de session de test, malgré le .gitignore :"
    printf '    %s\n' "${AUTH_TRACKED[@]}"
    echo "  Ils partent dans chaque clone. Retire-les du suivi (git rm --cached) et ferme les sessions qu'ils"
    echo "  contiennent : l'historique les garde."
    echo
fi
# Un projet qui ignore `.claude/` entier n'a aucun kit dans une worktree nue : /loop:tracks forke
# alors par kit-track.py, qui y copie le kit. Avertir seulement — le .gitignore appartient au projet.
if [[ -f "$TARGET/.gitignore" ]] \
    && grep -qE '^[[:space:]]*(/|\*\*/)?\.claude(/|/\*|/\*\*)?[[:space:]]*$' "$TARGET/.gitignore"; then
    echo "  ATTENTION : le .gitignore ignore .claude/ lui-même. Un git worktree add nu n'aurait ni hooks,"
    echo "  ni scripts, ni règles : il est refusé. Mode kit local : chaque piste se forke par"
    echo "  python3 .claude/scripts/kit-track.py fork <slug> (copie le kit, .claude/guides/10-worktrees.md)."
    echo "  Ou versionne .claude/ (le bloc « état de session » garde .claude/worktrees/ et les fichiers de session ignorés)."
    echo
fi

if $NO_CI && $NEXT_PROJECT; then
    cat <<'EOF'
Pas de CI : aucun workflow installé. Les six rôles de gate n'ont pas bougé
d'un pouce — c'est /loop:ship qui les tient, avant chaque commit, comme avant.
Le CI n'a jamais été qu'une SECONDE copie, pour ce que /loop:ship ne peut pas
couvrir : une machine qui n'est pas la tienne.

Le jour où tu pousses sur un dépôt distant :
  ./install.sh <ce projet> --nextjs
Il écrira le workflow ci.yml Next.js sans toucher au reste (le code du kit est
remplacé après sauvegarde dans .claude/kit-backup/, tout le reste part en .new).

EOF
elif $NO_CI; then
    cat <<'EOF'
Pas de CI : aucun workflow installé. Les six rôles de gate n'ont pas bougé
d'un pouce — c'est /loop:ship qui les tient, avant chaque commit, comme avant.
Le CI n'a jamais été qu'une SECONDE copie, pour ce que /loop:ship ne peut pas
couvrir : une machine qui n'est pas la tienne.

Le jour où tu pousses sur un dépôt distant :
  ./install.sh <ce projet> --deploy=<cible>
Il écrira les workflows sans toucher au reste (le code du kit est remplacé après
sauvegarde dans .claude/kit-backup/, tout le reste part en .new).

EOF
elif $NEXT_PROJECT; then
    cat <<'EOF'
CI — .github/workflows/ci.yml part opérationnel, version Next.js (les six rôles
de gate : build = next build, lint = la CLI ESLint). Pas de deploy.yml : le CD
d'une app Next n'est pas couvert par le kit.
Contrat : .claude/skills/templates/ci.md.

EOF
else
    cat <<'EOF'
CI/CD — .github/workflows/ci.yml part opérationnel (les six rôles de gate,
miroir serveur de /loop:ship). deploy.yml a été assemblé pour la cible choisie ;
sur `none` son étape Publish échoue exprès tant que tu n'en as pas nommé une.
Déclare le local ET la prod dans CLAUDE.md, section Environment.
Contrat : .claude/skills/templates/ci.md.

EOF
fi

cat <<'EOF'
Adapte maintenant le kit depuis le projet cible :

  /kit:init

La commande inspecte ce qu'elle peut prouver, pose des questions fermées pour
les choix, conserve tout marqueur qu'elle ne peut pas résoudre, puis lance
/kit:doctor. Sa source ordonnée est docs/ADAPTATION.md.

Puis, avant la première feature — ce n'est pas un FILL, c'est un prérequis :
scaffolder src/lib/result.ts, src/lib/errors.ts et src/lib/queryClient.ts
depuis .claude/skills/templates/lib-core.md. Tous les patterns les importent,
et les defauts de React Query (staleTime, retry) ne sont nulle part ailleurs.

Addon installé ? Son câblage n'est PAS automatique :
  .claude/skills/patterns/SUPABASE-ADDON.md  (data_client et protected_dirs
  de .claude/project.json sont câblés automatiquement ; restent
  à faire : la section Backend de 02-architecture.md, les FILL de 01-stack.md,
  le gate edge-function de 00-project.md. Puis vérifier le layer copié :
  cd supabase/functions && deno check _shared/**/*.ts)
  .claude/skills/patterns/NEXTJS-ADDON.md    (les règles 01, 02, 04 et composition_roots
  sont câblés automatiquement sur une install neuve ; restent à faire :
  create-next-app --src-dir, src/lib/client.ts avec server-only, les commandes de
  00-project.md ; si une région Query : src/lib/getQueryClient.ts remplace
  src/lib/queryClient.ts et porte désormais ses defaultOptions (staleTime, gcTime,
  retry, mutations.retry) : getBrowserQueryClient(userId) pour Providers,
  getQueryClient pour les Server Components seulement ; les hooks (passe 2) et la CI
  (passe 3) ne couvrent pas encore Next)
  .claude/skills/patterns/FASTAPI-ADDON.md   (les hooks et protected_dirs sont
  câblés automatiquement sur une install neuve, et 07-backend.md se charge dès
  qu'un fichier Python est touché ; restent à faire : 01-stack.md, 00-project.md, 02-architecture.md, EXTERNAL_CLIENTS,
  et surtout les gates backend dans la section extra-gates de
  .claude/overlays/commands/loop/ship.md, et les lignes 07-backend.md dans les
  sections extra-checks de .claude/overlays/guides/review/correctness.md et de
  .claude/overlays/guides/review/security.md ; les prompts eux-mêmes sont au kit)

Lanceur supervisé recommandé :
  ./workflow.sh
  À 90% il checkpoint, à 95% il arrête les nouveaux agents, à 97% il relance
  Claude sur le handoff. Une limite d'usage passe à Codex si l'étape est sûre
  hors réseau (codex_safe: yes), sinon il s'arrête sur le checkpoint.

Relais manuel :
  /handoff:codex <artefact> puis ./codex-handoff.sh <handoff>

Détail : docs/ADAPTATION.md.
EOF
