# Spec: the addon patterns close the four Majors left by the pass 5b audit
Token profile: critical
Validation: moi

Source: the four `major` lines of `docs/work/supabase-stack-minors/follow-ups.md` (2026-12-27). `critical` chosen by the user on 2026-12-28: the pass touches authorization.

## Objective
A project that copies the Supabase and FastAPI patterns no longer inherits a self-promotion to admin, an open team, a parse that exhausts the server's memory, or a chat answer that leaks data through an image.

## Known facts (read 2026-12-28)
- `addons/supabase/skills/templates/migration.md`, "Add NOT NULL column (safe)": the example adds `role` to `public.users`. RLS filters rows, not columns.
- `addons/supabase/skills/patterns/rls.md`: `is_team_member()` and `my_team_ids()` trust `team_members`; no text says who may write that table, and the only INSERT policy shown is `auth.uid() = user_id`.
- `addons/fastapi/skills/patterns/rag-chat.md`, "Prompts": says a model that only emits text "can only be talked into saying something wrong".
- `addons/fastapi/skills/patterns/rag-ingestion.md`, parse pool: a timeout and one process per slot, no memory limit and no check of the expanded size.

## Scope
- IN  :
  1. **Role column.** The migration example no longer uses a privilege column. The Supabase patterns say that RLS does not filter columns, and show how to stop a user from writing a privilege column on their own row (column grants).
  2. **Team membership.** `rls.md` states the write rule for `team_members`: the client only reads; every write goes through a server function that checks the invitation or the caller's right (user's choice). The checklist has a line for it.
  3. **Zip bomb.** The ingestion pattern refuses an archive-based document (xlsx, docx) whose expanded size passes a cap, before it is parsed, and the parse worker has a memory limit.
  4. **Chat image leak.** `rag-chat.md` corrects the sentence and gives the rendering rule: a model's Markdown is displayed without loading any remote image (user's choice). `/backend:security` checks it.
  5. A kit suite check for each of the four, and the matching follow-up lines marked as done.
- OUT : the Minors of the same file (GitHub delivery replay, Realtime sender, refresh route, tab left open, Next.js webhooks and the rest); a domain allow-list for images; a team-admin policy written in RLS; any change to an installed project; reinstalling the kit in the three projects.

## Data model
None in this repo. The patterns' example SQL changes: grants on `public.users`, write access on `public.team_members`.

## Custom backend
NONE in this repo. The FastAPI ingestion example gains a check and a limit; the Supabase pattern describes or shows the server function that adds a member.

## Front surface
none (a rendering rule in a pattern, no screen)

## Acceptance criteria
- [ ] 1. No shown migration example adds a privilege column to a table its users can update; the text says RLS does not filter columns and shows grants that let a user update their profile fields and not their role.
- [ ] 2. The shown grants, run on a real Postgres, refuse a signed-in user's UPDATE of their own `role` and accept an UPDATE of an allowed column; if no Postgres can be used, the PR says so.
- [ ] 3. `rls.md` says who writes `team_members`, shows no client INSERT, UPDATE or DELETE path to it, and its checklist holds the rule; the shown SQL, run the same way, refuses a signed-in user who inserts themselves into a team.
- [ ] 4. The shown ingestion code refuses a small archive whose expanded size passes the cap, without expanding it, and accepts an ordinary xlsx and docx; both are run, not only read.
- [ ] 5. The parse worker's memory limit is shown and seen to stop a parse that passes it, only that document failing; the platforms where it does not apply are named.
- [ ] 6. `rag-chat.md` no longer says that a text-only model can only be wrong; it names the image leak and gives the rule "no remote image", for the renderer the kit's front stack uses, and says what happens to links.
- [ ] 7. `/backend:security` has a check for the chat rendering rule.
- [ ] 8. A kit suite fails when any of the four corrections is removed.
- [ ] 9. All kit suites and kit-lint are green.

## Business logic to cover
- A user updates their own profile, and cannot change their own role.
- A signed-in user who knows a team id cannot join it from the client.
- An archive with a huge expanded size is refused before parsing; an ordinary one passes; on Linux, an archive that lies about its size cannot exhaust the server: what it really expands to is bounded by the worker's memory limit.
- One document that exhausts its worker's memory does not fail the others.
- A chat answer holding a remote image causes no network request.

## Open questions for research
- Do other shown policies, templates or commands (Next.js addon included) add a privilege column, write `team_members` from the client, or render a model's Markdown?
- Which memory limit works for a `spawn` process pool on Linux and in the shown deployment, and how does its failure reach the ingestion status?
- Where does the upload check belong: `file-upload.md`, `rag-ingestion.md`, or both with one owner?
