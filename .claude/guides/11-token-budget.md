# Token budget — rationale

Read when changing `.claude/rules/11-token-budget.md`, or when auditing where a
session's time and tokens actually went. Not loaded at session start.

## Dead time is not free, and sleeping is how it gets created

Measured on this kit's reference project: one agent launched five children and
waited for them with `python3 -c "import time; time.sleep(285)"`, sixteen times.
It lived 43 minutes and spent **35 of them asleep**, doing 13 network calls in
the remainder. It was the single longest agent of the session, and it was the
one doing the least.

The failure mode is subtle because the transcript looks busy: the agent narrates
*"Four of five in. Waiting"*, then *"Still actively working"*, and neither line is
a lie from its point of view. Only the timestamps show that nothing happened for
five minutes.

That measurement is the whole reason the rule has no exception. An agent that
polls is not visibly broken — it has to be caught on the clock.

## Measure before optimising the loop

Method, tools and the three wrong hypotheses that motivated it:
**`docs/measuring-the-loop.md`**. Start from `.claude/hooks/hook-timings-report.sh`
and a pass over the session transcript.

It is out of the rules on purpose — it is read once when you audit the loop, not
in the session where you fix one line, and a token-budget rule that costs context
every turn would be a poor advertisement.

## Why the two threshold families are kept apart

The status line's four markers measure **context-window** use. `workflow.py`'s
one threshold (90) is parsed out of the CLI's *subscription* usage and lands in
`.quota-warning`. It shares a number with the context thresholds (90) and means an unrelated
thing — which is exactly how a report ends up claiming the context is full when
the quota is.

The supervisor clears all five markers (the four context ones and `.quota-warning`) at the start of every `claude` launch and
reads `.restart-ready` alone. `.token-warning` and `.token-stop-agents` are
advisory: "start no new subagent at 95%" is a rule you honour, not one a process
enforces.

One hook detail worth keeping out of the rule: `token-statusline.py` clears
`.restart-ready` on a **hysteresis at 90**, not at its own 97, so a `/compact` does
not leave a stale handoff order behind.

## Why effort is set per agent, and at the call for gates

The measured spend (`docs/measurements/token-baseline.md`) is mostly the main
session; output is about 5 % of tokens, so effort moves cost less than the model
and far less than context size. It is set anyway, because it is free to set and
the defaults were unchosen. Producers carry a fixed `effort:` in frontmatter:
`test-writer` high (a wrong test freezes), the rest medium. Gates carry none: a
fixed effort in frontmatter would override the call, and the call is where the
profile is known — medium in `economy`/`standard`, high in `critical`. A Claude
Code too old for the parameter runs the gate at its default: nothing breaks, but
`critical` loses its extra effort. `/kit:doctor` `agent-efforts` keeps the
frontmatter and the table in step.
