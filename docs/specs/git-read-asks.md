# Spec: git-read-asks — reads stop asking, and a frozen test accepts a new import
Token profile: critical
Validation: moi

## Objective
A command that only reads git or GitHub runs without asking the user, and adding an import to a frozen
test file no longer needs a workaround, while everything that writes keeps its current verdict.

## Context
About a third of the 57 validations of 2027-01-01 in EcoCrew were reads: a `cd` into the project then a
read-only git call, and `gh api` reads. `docs/specs/auto-mode-trial-fixes.md` kept `gh api` asking on purpose
and left read detection for later, "if measured stops justify it": they now do. In the same pass, the freeze
refused an import-only edit on a frozen test, so three new cases had to use `await import()` in their body.
The profile is `critical` by the user's choice of 2027-01-02: this loosens kit guards.

## Scope
- IN :
  1. **`cd` then a git read.** A `cd` to the project root, one of its subfolders or a registered worktree,
     followed by a read-only git command, passes without a prompt.
  2. **`gh api` in read.** A `gh api` call that is provably a plain GET passes without a prompt. A
     method, a field, an input file, a GraphQL call or any option not known as harmless keeps asking.
  3. **Import added to a frozen test.** A whole static import declaration added to the import head of a frozen file is
     accepted so that new cases can use it. It cannot change what an existing case runs, nor shadow or
     mock what the file imports from the module under test.
  4. Rules, guides and prompts that describe these asks say the same thing as the hooks.
- OUT :
  - Any write, whatever its form: push, PR, merge, `gh api` with a method or a body.
  - A chain that mixes a read and a write: it keeps its current verdict.
  - Any change to an existing case of a frozen file, and the Python freeze unless it has the same defect.
  - The defects of `docs/specs/trial-false-signals.md`.

## Data model
none

## Custom backend
NONE — kit hooks, prompts and guides only.

## Front surface
none

## Acceptance criteria
- [ ] `cd <project root> && git status`, and the same for `log`, `diff`, `show` and `branch --show-current`, from
      the root, a subfolder and a worktree, print no ask.
- [ ] The same `cd` followed by a git write keeps the verdict it has today, and so does a `cd` outside the project.
- [ ] `gh api repos/<owner>/<repo>/rulesets` passes without an ask; the same call with `-X`, `--method`,
      `-f`, `-F`, `--input`, on `graphql`, or chained with a write still asks.
- [ ] A quoted, expanded or otherwise ambiguous form of any of these still asks.
- [ ] On a frozen file, adding an import then a new case that uses it is accepted, in one edit or two.
- [ ] An edit that removes, reorders or rewrites an existing import, shadows or mocks a name of the module under
      test, or touches an existing case is still refused.
- [ ] Every existing case of the guard suites passes unchanged, except those that assert one of the asks this spec
      removes, each named in the plan.

## Business logic to cover
- Recognising a read-only git command after a `cd`, and every shape that must not count as one.
- Recognising a plain GET among the forms of `gh api`.
- Recognising an edit that only adds imports, and the imports that would change existing cases.
