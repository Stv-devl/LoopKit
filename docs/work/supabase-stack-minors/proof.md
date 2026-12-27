# Proof: supabase-stack-minors
Token profile: critical
Run: 2026-12-26, one-off, outside the repository, not wired in CI. Written and run by the author of the texts.

## How
The shown blocks are extracted as written, then run; the same tests run on the blocks of `97f6a41`.
Harness, not kit: models and helpers the skills do not show, fake model provider, fake vector store.

| Environment | Versions |
| --- | --- |
| React | React 19, TanStack Query 5, Vitest 4, MSW 2, jsdom |
| Deno 2.6.3 | the addon's `check`, `fmt` and `test` tasks, plus the shown webhook and cron handlers |
| SQL | Supabase Postgres 17.6 (throwaway container) |
| FastAPI | FastAPI 0.168.5, SQLAlchemy 2, asyncpg, bcrypt 5.1, on that same Postgres |

## Results
| Surface | New texts | Old texts |
| --- | --- | --- |
| React: login mutation, restore, other tab, persisted store | 12 passed | 7 of 12 fail |
| Deno: shown handlers, body limit, failure label, drain | 22 passed | not run |
| Deno: the shipped functions and their tests | 31 passed | the first auth case seen red before the fix |
| FastAPI: chat, ingestion, login, reset, body limit, progress, keys | 38 passed after the review fixes | 12 of the first 31 fail |
| Kit cases SM1 to SM12, A100, IN119, IN120, D23, WT25 | green | each case seen red |

- IN120 was first seen red on an install whose `Server roots:` line was not filled, not on the old rule: with that rule it
  stayed green until review round 1 made it require the composition root. An untouched `--supabase` install has one doctor
  divergence, `server-roots`; the case fills that line by hand, as step 1 of the addon README asks.

- The addon's `lint` task, so its whole `gate`, is red on Deno 2.6.3: 3 import errors, the same 3 on `97f6a41`. Not fixed
  here, listed in `follow-ups.md`.
- Three login tests were green on the old code, which was right: inactive user, 429, one hash check. Each fails once its
  guard is removed.
- The body limit is set by the harness as the text shows it, so it is green on both sides. FastAPI 0.128 takes
  `max_body_size` and ignores it silently (seen).
- MSW answers 500 when an `expect` fails in a handler; a pending query is not dehydrated by default: both run.

## SQL
- A new table and `service_role` without a grant: permission denied.
- An UPDATE policy without `WITH CHECK` whose `USING` is wider than ownership lets a member take a shared row over.
- 500 rows, two policies: `is_team_member` is called 1000 times, `my_team_ids` once.
- A row inserted between backfill and constraint breaks the old order, not the new one.
- A plain `CREATE INDEX` takes a `ShareLock`: writes wait, reads go on.
- The purge jobs run as the table owner, delete done rows only; `service_role` still cannot DELETE.
- Private channel policies: a member sends and receives, a stranger does neither, another topic gives zero rows and no error.

## Defects this run found, fixed in the texts
| Defect | Fix |
| --- | --- |
| The channel policy cast a piece of the topic to `uuid`: another feature's topic made it fail | compare with the topics built from `my_team_ids()` |
| `my_team_ids()` was named, never shown | shown in `rls.md` with its grants |
| "An older FastAPI raises at startup or ignores it" | it ignores it |
| An e-mail holding a lone surrogate answered 500: pydantic refuses it, then FastAPI's 422 cannot encode the input it repeats | refused before pydantic's check, 422 |
| One body limit sized for uploads on the whole app | 1 MB on the app, the large one on the upload route; the route's value wins (run) |

## Not proved
- The realtime policies ran on stand-ins for `realtime.messages`, `realtime.topic()` and `auth.uid()`, not on the hosted service.
- What the Supabase gateway does with a valid `apikey` beside a forged bearer: no source, and the text says so.
- The Next examples were read against the documentation, not built. `upgrade <current>:head --sql` comes from Alembic's page.
- The React proof keeps one type error: a test-first hook refused the throwaway `auth.mapper.ts`.
- One type error stays in the Deno proof's own test file, none in the shown code.
- `uv audit` on a dependency group, a real model provider, a real vector store, several workers.
