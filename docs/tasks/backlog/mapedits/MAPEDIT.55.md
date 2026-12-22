---
id: "MAPEDIT.55"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.55"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.55 — Layout batch C: instances (the tunnel run 8625-8627/116218/116219, the glacier, the Dank Grotto caves, the Smelly Cavern, the fall pit and the pool join the waterfall path)

## Request

Request: the user, 2026-10-17 (layout batch L3, L6, L7, L13, L9; K03, K06, K07, K13, K09): the tunnel run under Trail End, the glacier miniature of 7 rooms, 16244-16246 (Dank Grotto, Cavern Pool, Blackened Cavern; "the user: best candidate"), 16355 and 16354: instances; 8463 and 8468 join the waterfall instance path:hand:waterfall-path. L4 (K04 the fall rooms 8547, 8676, 15272, 15273) needs no layout edit: all four are DEATHTRAP rooms, never drawn, with no floor in heights.json; 15272 is a death room south of 15274 A Sheer Cliff, not the pass
Rooms / stable keys: 8625 mume:5087521, 8626 mume:16091918, 8627 mume:9668276, 116218 mume:14886924, 116219 mume:15135545 (anchor Trail End 123122); the glacier space:mume:2628455 (8584 8585 8593 8597 8598 8600 8660, anchor 8659 east); cave:mume:406831 (16244-16246, anchor 16243); cave:mume:8060490 (16354, 16355, anchor 16356); 8463 mume:1444696, 8468 mume:13560506
Expected result: four instances (portal outside, rooms in a frame of their own, insides not laid out) and two rooms added to the Waterfall Path instance; the old world-frame lines of those rooms out

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: the layout batch (MAPEDIT.53-58), worktree height-step4, one found refresh, one bake, one gate (step4.md)
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json: new space cave:hand:trail-end-tunnel; space:mume:2628455, cave:mume:406831, cave:mume:8060490 display portal; path:hand:waterfall-path with 8463 and 8468; out: the arrow census A088 position lines of the five tunnel rooms and the MAPEDIT.36/45 lines of 8463 and 8468; spec tools/place_by_hand/layout_batch.json
Undo: drop the lines tagged (tools/place_by_hand.py, layout-batch) for these spaces; the removed lines are in git history (re-applying tools/place_by_hand/arrows.json would bring back A088)
Undo restores: <before values; if the journal undoes only the batch, retain a per-ticket inverse>
Dependencies / unresolved choices: <IDs or none>

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: <expected result met, outstanding issue or not checked>
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: written on height/step4 (layout batch); the bake and the user's eye pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

### 2026-10-18 mapedit8
The user, 2026-10-18: "8625 and 8624 belong to the same instance, currently they are split for some reason." Why: tools/place_by_hand/
layout_batch.json gave the Zaugurz Outpost (cave:mume:4037107, MAPEDIT.58 L17 item 13) an explicit room list that held Sloping Tunnel 8624
(mume:3538812), while L3's Tunnel under Trail End took 8625 onward. Done: 8624 moved from the Outpost's list to cave:hand:trail-end-tunnel
(layout_batch.json, reapplied; the Outpost's hand-added crack entrance and MAPEDIT.53's second-correction lines kept in the spec/layer).
Exits: 8624 west 8625 meets (inside the instance, 8624 at (447,-34) on the run's storey); 8624 south to Branching Tunnels 8623 is a way
from this instance into the Outpost's (two instances, a crossing; before, the same crossing lay between 8624 and 8625). Undo: put
mume:3538812 back into the Outpost's rooms and out of the tunnel's, reapply layout_batch.json.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
