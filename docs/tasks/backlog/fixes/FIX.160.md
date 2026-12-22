---
id: "FIX.160"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.160"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.160 — catacomb_entrance_smoke red on main: the catacomb (13328, 13332) is not the way down; 3965's prop out of bounds
## Goal and scope

`tests/catacomb_entrance_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache catacomb_entrance_smoke`), the same failure both times:

```
ERROR: 3965: within the room, clear of its sides, no taller than 3.9: [P: (-6.353849, -0.013637, -6.613184), S: (4.528011, 0.355455, 4.826466)]
ERROR: 13328: the catacomb is the way down
ERROR: 13332: the catacomb is the way down
ERROR: 5586: the catacomb is the way down
ERROR: most of the eleven stand at a ruin's size, one walks into (2.5 tall or more): 7
test_support: FAIL, exit 1 (failed is set; 47 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/catacomb_entrance_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/catacomb_entrance_smoke.log` (the rerun), aza desktop.
Not in the aza desktop verifier's last whole-map runs (the test or this variant is newer than 2026-10-09, or it is a capture-tier variant), so no last green here.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- catacomb_entrance_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/catacomb_entrance_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh catacomb_entrance_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Verdict (2026-10-14, mume-da/reds-ways): a real bug (13328, 13332, 5586) and a stale measure (3965).**
Bisected in a scratch worktree (first-parent, from aab2b91b5 where the catacomb landed):
- 13328, 13332, 5586 "the catacomb is the way down": since 11487c32d (facing-ways) RoomLayout.placed_ways() made the
  upper end of a facing pair of stairs or slopes the arrow alone, though the room's `way_models` stands the ruined
  catacomb as its way down (the user, 2026-10-10). Fixed: a way whose room's `way_models` names a model for it (the eleven
  catacombs, and one moria_marble_stair up) is drawn in the room: where the facing ways would leave it the arrow alone,
  it is only turned to its partner, as a climbed way is (placed_by "facing"); a facing flight up and the partner's
  flight are unchanged.
- 3965 "within the room ... no taller than 3.9" (first bad 6d314e630, arrows-apply, A077's slot miniature): Inside the
  Fallen Walls stands in a miniature at 0.09 of a cell; its view keeps a height scale of 1 and draws its walls and way
  at the room's scale, so the ruin is 0.36 tall in the view's units and 3.9 in its own. The test reads heights in the
  room's own units (scale_of() in a miniature).

Closed 2026-10-25 by test: catacomb_entrance_smoke (the catacomb is the way down for 13328, 13332, 5586; 3965 in bounds), map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: a99b25ad5 and 9eec09290 (the rule without an upward edge) on mume-da/reds-ways (from origin/main 64dd9ba9b)
Implemented: tools/found_gd/layout/room_layout.gd (a way a hand stood a model on is turned to its partner, never the arrow alone); tests/catacomb_entrance_smoke.gd (heights in the room's units)
Validation: catacomb_entrance_smoke alone on adra.xml: before FAIL (5 failures, 47 checks), after ok (56 checks); quick gate on 9eec09290: "quick_gate: PASSED in 381 s" (exit 0; stairs, exit_lines, catacomb_entrance, falls_hand, discovery_city_edges, facing_ways, way_placement, elevation, architecture). The earlier gate on b90a8fe8b with town_sides, buildings, exit_directions and vertical_ways named: those four red, town_sides on 110069 alone, the other three the reds FIX.131 (6894), FIX.162 and FIX.180 (the Bear Market and General 113256) already file, none from this branch
Next action: look at the ruins of 13328, 13332 and 5586 (now turned to the partner they lead down to) and 3965's in Fornost's slot miniature; then done
Blockers / unverified: the map is /home/aza/mume/adra.xml of 2026-09-20; not checked on the ThinkPad's map
