- [correctness] addons/fastapi/hooks/tdd-freeze-tests-py.py:219 — the comment credits 07-backend.md with text now in patterns/pytest-backend.md; the comment hook refuses the edit of a Python comment (minor, C3, open)
- [correctness] .claude/hooks/english-comments.py:90 — the comment names 11-token-budget.md, the text is in guides/11-token-budget.md; same refusal (minor, C3, open)
- [db] addons/supabase/skills/patterns/rls.md:231 — supabase db advisors without --linked reads the local database (minor, found by the round 1 fix batch, file outside this pass, open)

Round 1 Minors D2, D3, D4, S1, S2, C2, C4, T1, T2, T3 and the rag-ingestion.md part of C3: fixed in the round 1 batch.
- [db] addons/supabase/commands/database/migration.md:96 — step 5 runs db advisors --linked without saying it is right only after db push (minor) — fixed after round 2
- [correctness] .claude/hooks/kit-doctor.py:889 — a real row beside a leftover FILL note is ignored and the message asks for the row already there (minor) — fixed after round 2
