---
id: "FIX.169"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.169"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.169 — instance_cache_smoke red on main: the node count does not come back every round (43881 -> 43894)
## Goal and scope

`tests/instance_cache_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache instance_cache_smoke`), the same failure both times:

```
ERROR: the node count comes back every round: 43881 ([43885, 43885, 43885, 43894, 43894, 43894, 43894, 43894, 43894, 43894])
test_support: FAIL, exit 1 (failed is set; 83 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/instance_cache_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/instance_cache_smoke.log` (the rerun), aza desktop.
Not in the aza desktop verifier's last whole-map runs (the test or this variant is newer than 2026-10-09, or it is a capture-tier variant), so no last green here.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- instance_cache_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/instance_cache_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh instance_cache_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Verdict (2026-10-14, mume-da/reds-hud): test artefact, not a leak of the game.** A probe listing every node's path
after each round of in_and_out found all the added nodes (4 at round 0, 13 from round 1) under /root/FreshWindow, the
test's own comparison window (fresh_digest()): PlaceCover/{Twigs,Stones,Leaves,Mud} and MapFiller/Chunk_25_-1x/Filler_*.
Since the place cover (a23e7a58c, Y.12) and the forest band (857810d60, TODO 2.13) every MapWindow has a PlaceCover and
a MapFiller that go on laying pieces in the frames after settle_now(), hidden or not; the comparison window, left in the
tree, grew under the counts. Nothing under the game's window was added. node_count() now leaves out the fresh window's
nodes, as it already left out the reach's.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 7b1eeadbd
Implemented: tests/instance_cache_smoke.gd node_count() less nodes_under(fresh)
Validation: --cases=in_and_out,bounded green (22 checks, 28883 every round); full run: see the gate at handoff
Next action: none
Blockers / unverified: none
