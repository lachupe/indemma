---
id: "FIX.900"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.900 — Landing tools round 2: land.sh refuses a fresh world with world-pending 4; facts.py check after the script merge
## Goal and scope

Landing tools, round 2 (follow-ups from Fable's review of the wide-1203 lanes; none blocked landing; leftovers item B16):

1. tools/land.sh refuses to land a fresh world whose world-pending is 4 (the invariant at the lander; Fable: "worth a ticket"), with a test.
2. `tools/facts.py check` right after the script merge in tools/land.sh and tools/land_package.sh (two branches can pass the
   unchecked-row ceiling together).
3. publish_pending.sh: `--no-keep` on the `--from=10` call; say "release.sh exit N" when N is not 1.
4. docs/manual/landing.md "Exit:" line: add 6 (disk floor) and 7 (landed, checkout behind); one line in skill indemma-run-batch:
   a land job ending 7 is landed.
5. Keep the gate's queue place during the compile check (shared with the gate-token ticket FIX.899).
6. A test of land_package's exit 7; FIX.740 for a detached shared checkout.

Sources: <storage>/wide-1203/laneA/FABLE-REVIEW.md:72-79 and <storage>/wide-1203/laneB/FABLE-REVIEW.md:73-77; leftovers item B16.
A grep on main finds none of 1-4 done (only a `world-pending` echo at tools/land_package.sh:101); unsure whether the lane sessions did
some, so check each before building.

Fact and owner: tools/land.sh owns the landing invariants; no facts row unless 2 adds one.

## Acceptance

- Each of 1-4 is present or recorded as already done; tests for 1 and 2 are red without the change.
- Lands alone, not in a fix package (R3).

## Validation

Landing-tool tests (tests/ for land*.sh) and a dry landing; no bake.

## Decisions and evidence

Proposed priority P2; S bundle.

## Handoff / resume

Updated: 2026-12-04 (text only, from storage/coordinator/FABLE-LEFTOVERS.md)
Commit: none (record only)
Implemented: nothing
Validation: none
Next action: check each item against main, then one small tools branch.
Blockers / unverified: which items the lane sessions already did.
