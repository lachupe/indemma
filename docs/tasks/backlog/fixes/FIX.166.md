---
id: "FIX.166"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.166"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.166 — ground_edges_smoke red on main: six room|room seams between open grounds; cliff 875 east not said alike

## Closing evidence

Closed 2026-10-25 by proof (1acbc52a1); the look was not done. Triage 2026-10-29 (critic-tickets D1-5).

## Goal and scope

`tests/ground_edges_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache ground_edges_smoke`), the same failure both times:

```
ERROR: No seam between open grounds within 2.0: room|room (6)
ERROR: The two rooms of every cliff say the same cliff with the same stretch: 1 do not ["875 east"]
test_support: FAIL, exit 1 (failed is set; 42 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/ground_edges_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/ground_edges_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- ground_edges_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/ground_edges_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh ground_edges_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `423026b05` (Merge grey-mountains-bake: one bake for all (2026-10-09)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-ground): both lines are 423026b05's, one a stale expectation, one a real bug.**

- *The six room|room seams* are all ways up or down drawn as ledges (RoomFacts.climb_side()) with steps of 1.47-1.56:
  7781|7848 and 8241|8244 east, 8483|8482 and 8688|8687 north (Misty Mountains), 20945|20946 east and 20970|20971 north
  (the Hornbeam woods); `by: hand` ("the overlay's climb says path") or `by: description`. GroundEdges.room_join()
  keeps a ledge's face from both rooms by design (R.3, docs/ledge-design.md); before the one bake for all no ledge had a
  step under SEAM_GAP. FIX.125 P1 (c3f282dda) and P4 (6d6ecf326), landed in 423026b05, made the readings' and the
  hand's ways in the open such ledges. Stale expectation: the seam count now leaves out an edge a ledge is drawn on
  (counted and printed as "ledges' faces kept", 6), every other seam still fails.
- *Cliff 875 east*: A Bridge over the Tributary (875, floor 1.86) answered a cliff over River Lhun (104347, -0.74),
  while the river answered none: MapElevation.across() from a room of water looks along its river, under the deck to
  A Small Delta (104453), so the river's step does not name 875. The bake raised the deck's floor over CLIFF_LEAST
  above the water. Real bug in GroundEdges.cliff_side(), whose contract is that both rooms answer alike: it now asks the
  face from the room across too and is a cliff only where each finds the other (734 cliff sides, was 735).

Closed 2026-10-25 by test: ground_edges_smoke (no seam between open grounds, ledges counted apart; both rooms of a cliff say the same cliff), map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: fb5f5daa0 on mume-da/reds-ground (tools/found_gd/ground/ground_edges.gd, tests/ground_edges_smoke.gd)
Implemented: cliff_side() asks MapElevation.across() of both rooms; ground_edges_smoke leaves ledges' faces out of
the seam count, citing c3f282dda / 6d6ecf326 / 423026b05.
Validation: ground_edges_smoke red before (seams room|room 6, 875 east unpaired), green after (rc 0; 0 seams, 6
ledges kept, 734 cliff sides); terrain_smoke and cliff_face_smoke in the branch's gate.
Next action: look at A Bridge over the Tributary (875) from the east: its side over River Lhun is no longer cut as a
cliff's top (terrain.gdshader's cliff_sides), the deck's side stands on its cell's line as before the bake.
Blockers / unverified: nothing rendered.
