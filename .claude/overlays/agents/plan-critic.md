# Project overlay: the `plan-critic` agent

## Local rules

- The kit's shell write guard protects against a careless agent, not an adversary (the user's decision, 2026-11-12). Judge a new bypass of it by "would a careless agent plausibly write this?". A deliberate contortion is a known limit, never a blocking finding: record it as Minor. A secret read and the loop record are outside this rule: judge a bypass there at its normal severity.
