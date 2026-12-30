---
topic: claude-code-skill-compaction
checked: 2026-12-30
stability: volatile
sources:
  - https://code.claude.com/docs/en/skills
  - this machine's session transcripts, Claude Code 2.1.334 to 2.1.358
  - live probes on Claude Code 2.1.358, 2026-12-30
---

**Check again after every Claude Code upgrade:** the behaviour changed between two patch versions, and it differs from the documentation.

## 1. The documented rule
After a compaction, each invoked skill or command keeps its first 5,000 tokens, within 25,000 tokens for all of them, the most recent first.

## 2. What was observed
- Transcripts: long commands were re-attached cut at 20,000 characters up to 2.1.341, and in full from 2.1.345. Some versions from 2.1.334 on show both.
- Probe A, 2.1.358: one process, two commands of 38,000 and 24,000 characters holding 66 markers, then a manual `/compact`. All 66 markers were still visible, 6 of them in the summary.
- Probe B, 2.1.358: the session was resumed by `claude -p --resume` in a new process before `/compact`. No command came back.

## 3. Method
Numbered markers are spread through each command. After `/compact`, the session lists the ones it still sees, with no tool allowed.

## 4. Limits
- One run per probe. Automatic compaction was not probed, only the manual one.
- Probe B was not repeated in an interactive session.
- A guide opened with Read is a different case and was not probed. This is why a loop pointer asks whether the guide is "still in your context", not whether it was read once.
