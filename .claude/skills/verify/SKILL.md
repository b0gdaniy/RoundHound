---
name: verify
description: Prove that a change to RoundHound works end to end. Use after any edit here, before saying the work is done.
---

# Verify RoundHound

1. Run `bash scripts/check.sh`. It covers the Python model, the static detector on `src/` (regex fallback when Slither is absent), the forge build and all tests. It does not cover the Slither plugin path.
2. After a change to the tests, handlers or `FixedPoint.sol`, run `bash scripts/check.sh --full`: the mutation oracle runs on a temporary copy.
3. Exercise the bug: `ROUNDHOUND_BUGGY=true forge test --match-test invariant_` must fail with all three invariants red.
4. `test_exploit_replay` must show a positive profit on the vulnerable pool and none on the fixed one.
5. Report the commands and their output. A red check is reported as red, with the reason.

Do not: run `mutation/run_mutations.sh` on the real tree while other edits are open (it rewrites `src/` and restores it), or deploy anything.
