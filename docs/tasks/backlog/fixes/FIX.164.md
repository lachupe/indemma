---
id: "FIX.164"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.164"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.164 — falls_hand_smoke red on main: 116235's Descent reaches 0.00..0.00 from 14975's floor
## Goal and scope

`tests/falls_hand_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache falls_hand_smoke`), the same failure both times:

```
ERROR: FAIL 116235's Descent reaches from 14975's floor 52.09 to 116235's 61.60: 0.00..0.00
test_support: FAIL, exit 1 (failed is set; 17 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/falls_hand_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/falls_hand_smoke.log` (the rerun), aza desktop.
Not in the aza desktop verifier's last whole-map runs (the test or this variant is newer than 2026-10-09, or it is a capture-tier variant), so no last green here.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- falls_hand_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/falls_hand_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh falls_hand_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Verdict (2026-10-14, mume-da/reds-ways): stale expectation, superseded by cec1a42fe (merged in 11487c32d, facing-ways).**
cec1a42fe took the hand place of the Stair Falls' stone steps out of readings.json and wrote in both rooms' hand notes
(the user, 2026-10-11: "Why is the stair facing in wrong direction?") that the facing rule stands one narrow flight in
14975 climbing to 116235's floor, and that 116235's way down is the arrow alone at the corner facing 14975. The test
still asked 116235's Descent to reach both floors (it has no mesh: 0.00..0.00). Now 14975's Ascent reaches both floors
as before, and 116235's way down is checked as the arrow alone, facing 14975, nothing built. No code changed.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: a119cdac0 on mume-da/reds-ways (from origin/main 64dd9ba9b)
Implemented: tests/falls_hand_smoke.gd: 116235's way down checked as the arrow alone facing 14975 (cec1a42fe)
Validation: falls_hand_smoke alone on adra.xml: before FAIL (1 failure, 17 checks), after ok (17 checks); quick gate on 9eec09290: "quick_gate: PASSED in 381 s" (exit 0; stairs, exit_lines, catacomb_entrance, falls_hand, discovery_city_edges, facing_ways, way_placement, elevation, architecture). The earlier gate on b90a8fe8b with town_sides, buildings, exit_directions and vertical_ways named: those four red, town_sides on 110069 alone, the other three the reds FIX.131 (6894), FIX.162 and FIX.180 (the Bear Market and General 113256) already file, none from this branch
Next action: none; the coordinator lands the branch
Blockers / unverified: the map is /home/aza/mume/adra.xml of 2026-09-20; not checked on the ThinkPad's map
