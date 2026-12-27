---
id: "BAKE.230"
kind: "bake"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Seconds and box sizes on the real map, equal heights if changed"}
topic_plan: "self"
fast_check: "tests/test_banks.py"
deep_check: "Replay of the real map's banks and docks"
---

# BAKE.230 — Step 5 may work out docks' banks and the land near water over a box as wide as the map
## Goal and scope

Request: "raw performance of the baking" and "send more tasks to antigravity" (the user, 2026-12-26).
Found by reading, not measured: `bake/water/dock_root.py` `bank_heights()` and `bake/water/banks.py` `near_water()` may do
what BAKE.164 cured in `banks.py` for the bank rule: work on one box round all their points, although the points stand in
a few places far apart.
Measure first on the real map: seconds of each, the box's size and the share of it that is needed. If both together cost
under 1 s, write the numbers here and close the ticket without a change. Else cut the box into runs as BAKE.164 does, with
its helpers and not a second copy, same bytes.
Depends on: BAKE.164 (perf/bake-164-1227 @ 1e405a85b0, handed over).
Fact and owner: none new.

## Acceptance

- The measured seconds and box sizes stand here.
- If changed: byte equal heights on the real map and on made-up lands, and the seconds before and after, side by side.

## Validation

tests/test_banks.py and every other Python test that imports the changed files, directly or through others: the landing
gate does not run them all.

## Decisions and evidence

Replay scripts of BAKE.164: storage/bake-review-1221/bake-164/.

## Handoff / resume

Updated: 2026-12-27
Next action: measure
Blockers / unverified: whether it costs anything
