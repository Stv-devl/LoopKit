# Unfreeze queue: nextjs-hooks
Token profile: critical

## NX12 (second assertion), .claude/hooks/test-hooks.sh
- Old: Vite (no marker), Write a `*.client-gateway.ts` importing `@/lib/client` → pass ("today's verdicts, unchanged").
- New: Vite (no marker), Write a `*.client-gateway.ts` importing `@/lib/client` → deny, with check 2's reason `Data client imported outside the data layer` and without `client-gateway` in the deny's lead (today's verdict, unchanged).
- Reason: the plan's premise was wrong. Check 2 allows `base.endswith(".gateway.ts")`, and `projects.client-gateway.ts` ends in `-gateway.ts`, so check 2 already denies it on the base. Observed on the red run of 2026-12-08: `NX12: expected pass, got 'deny … Data client imported outside the data layer (features/projects/projects.client-gateway.ts)'`. The case's intent ("Vite keeps today's verdicts") is kept; only the literal was wrong.
- Hunk:
```diff
-    pv_expect NX12 pass "$(nx_write "$v" src/features/projects/projects.client-gateway.ts \
-        "$(printf 'import { client } from "@/lib/client"\n')")"
+    pv_expect NX12 deny "$(nx_write "$v" src/features/projects/projects.client-gateway.ts \
+        "$(printf 'import { client } from "@/lib/client"\n')")" "Data client imported outside the data layer"
```

## Side effect, no case change: NX10 and NX16
They were green on the base (check 2 denies them for the same reason), so their red was never observed. They stay as written: they pin check 5 now that check 4/5 run before check 2. NX20 (`src/lib/client.ts`) is the case only check 5 catches, and it was red.
