# Proof: addon-security-majors
Token profile: critical
Run: 2026-12-28, one-off, outside the repository, not wired in CI. Written and run by the author of the texts.

## How
The shown blocks are extracted as written, by their first line, then run. Harness, not kit: `teams`, the `users` table with
its own-row policies, three users, `extraction.py` and `cleaning.py` (real parsers, minimal code), the test documents.

| Environment | Versions |
| --- | --- |
| SQL | Supabase Postgres 17.6 (image 17.6.1.158, throwaway container, no published port, removed after) |
| Python 3.12, Linux | openpyxl 3.1.5, python-docx 1.2.0, PyMuPDF 2.3, defusedxml, `spawn` pool |
| React | React 19.3, react-markdown 10.1.0, rendered to HTML; the component type-checks in strict mode |

## Role and membership: 30 of 30
| Case | Result |
| --- | --- |
| Before: table-wide UPDATE grant and "update own" policy, a user sets their own `role` | accepted, she is admin (the defect) |
| `REVOKE UPDATE (role)` alone under that grant | still accepted (the trap) |
| After: UPDATE of own `role`, alone or beside `full_name` | 42501 |
| After: INSERT as `admin`, upsert of `role` | 42501 |
| After: UPDATE of own `full_name` | 1 row; another user's profile: 0 rows |
| After: the server sets a role; `anon` reads | accepted; 42501 |
| Client INSERT, UPDATE, DELETE on `team_members` | 42501 each |
| Client SELECT on `team_members` | own row only, out of two |
| Client on `team_invitations`; client or `anon` calling `accept_team_invitation` | 42501 |
| Server, valid invitation, email in another case | member added |
| Server, used twice, expired, unknown, another address | NULL, no row |
| Server, an admin accepts an invitation to their own team | stays admin |
| Two calls at the same time, the first still open | the second gets NULL, one membership |

## Archives and memory: 17 of 17
| Case | Result |
| --- | --- |
| Ordinary xlsx, docx, pdf under the 2 GiB limit | read; peak 93 MB used, 803 MB of address space |
| xlsx of 1.3 MB declaring 300 MB | `ArchiveTooLargeError`, peak still 93 MB |
| 10,001 empty entries | `ArchiveTooLargeError` |
| docx of 6.9 MB holding 1.5 GB and declaring 806 KB, wrong CRC, then a matching one | `MemoryError` both times; peak 1.1 GB used, 1,964 MB of address space; the next document is read |
| 3 GiB allocated in Python | `MemoryError` |
| PyMuPDF past the limit | `FzErrorSystem: malloc failed` in the worker, received as `TypeError` (its exception cannot be pickled) |
| After each of the last two | the worker is killed, the parse beside it finishes, the next call works |

## Chat answer: 9 of 9
Inline image, reference image, raw `<img>` inline and as a block, link, reference link, autolink, image inside a link: no
`img` and no `a` element, the link's text kept, raw HTML shown as escaped text. The default renderer gives an `img` or an
`a` for six of these eight. Headings, lists, code and quotes: identical to the default.

## Suite: each correction removed, 20 of 20 red under its own case
On scratch copies: the `users` REVOKE, its column GRANT, `role` back in that GRANT, `role` back in the migration example;
REVOKE and RLS of both team tables, a client INSERT grant, a client policy for all verbs, the REVOKE EXECUTE; the size
comparison, its `raise`, the guard call, `setrlimit`, `initializer=`, the kill on any failure; `disallowedElements`, the two
audit lines. SM7 and every ASM case of that first set are red on the texts of 451693e, except five that forbid a text nobody
had written: ASM1 "table-wide write" and "privilege column granted", ASM1b "column REVOKE shown", ASM2 "client call", ASM4b
"raw HTML". The fix batch adds two more of that kind: ASM1 "grant on all tables" and "new column claim".

## After the review's fix batch (2026-12-29): SQL 21 of 21, Python 16 of 16
Changed blocks extracted again from the final texts, new harness, same image and library versions.
The Python run used one ordinary or crafted document per case; the PyMuPDF and matching-CRC cases above were not repeated.

| Case | Result |
| --- | --- |
| Before: 8 KB xlsx, one 1 MB string in 300 cells, no text cap | 300 million characters returned, API process +572 MB (the defect) |
| After: the same file three times | `ExtractedTextTooLargeError` each time, API process +0 MB; the next document is read |
| Ordinary xlsx, docx, pdf; honest bomb, 10,001 entries, lying docx, 3 GiB allocation | as in the first run |
| Before: member removed, second invitation left | accepting it makes them a member again (the defect) |
| After: their pending invitations deleted first, then the member | NULL, 0 memberships; another team's or person's invitation still works |
| Own-row read of `team_members`, 300,000 rows | index used, 0.1 ms, 4 buffers; without the index, sequential scan, 14 ms, 2,501 buffers |
| A column added to `users` later | readable at once on the own row, UPDATE 42501; with a column-level SELECT grant, 42501 on read too |
| Role, membership and invitation refusals | 42501 each, as in the first run |

Suite, on scratch copies, unedited copy green: 18 one-line edits, each red under a case of its own family (the eleven of the
review, two of them with a variant, and the corrections of this batch).

## Not proved
- The edge function around `accept_team_invitation` is described, not shown, so not run: its authentication and its
  `email_confirmed_at` check rest on the text.
- No browser: the answer was rendered to HTML, the Content-Security-Policy was not run.
- The memory limit was run on Linux only. An archive that lies and stays under the limit when expanded is not refused.
