---
id: "MAPEDIT.329"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close it", "day": "2026-12-22", "source": "the map-edit session, asked whether the Old Castle is fine like this", "recorded_by": "f2e52c7c-4b4f-5760-984a-1531eee40cce"}
closed: "2026-12-22"
---

# MAPEDIT.329 — Fornost (a-space-in-fornost-1): the castle's plate floats over a hill cut vertically by the hand hold LH.6; ease the hill to it

## Request

Request: The user, 2026-11-04, Fornost from Sloping Path to the Old Castle 3985: "broken, but fun": the castle's place floats as a slab over a hill cut vertically, the tower on a separate rock. Evidence: ../storage/borders-p1/triage-look-1.md (2026-11-04, the user's look at bake 3 of feat/borders-p1; land identical to main, so pre-existing).
Rooms / stable keys: a-space-in-fornost-1 (3985 and its 52 rooms; land hold land_hand.json LH.6 at 12.1, FIX.330); the door 3985 east 1.32 over the land outside.
Expected result: The hill eases to the plate over 1.5 cells or more instead of a vertical cut; the tower stands on the hill; the east door meets the land. Keep the drama the user liked where it doesn't break walking.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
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
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.
Outcome 2026-11-07 (batch e3-shire, branch mapedit/1107-e3-shire): no edit written; Left: the easing of the castle hill, because a blind change would not meet the ticket and a land change cannot be seen without a land bake. Findings from the baked land (heights.bin, 2026-11-07) and the layers: the ruins' miniature plate (space:a-space-in-fornost-1) covers cell x 215.5..216.5 at about 12.4; the Old Castle instance stands 12 by 12 units in the middle of cell (217,-28), where LH.6 (20 high, radius 1.2, steep east 0.6) has its peak; the land climbs 11.6 at x=216.5 to 17.6 at 217.0 (6 in half a cell: the vertical cut) and 17.9 at 217.5; east of 217.5 is the town's plate (218,-28) at about 13.9, where the cliff into the town is wanted. So there is exactly one free cell between the plate's edge and the town's edge, and the tower stands on it: an ease over 1.5 cells or more cannot be made by moving the hill. Options for the land-shapes track (P1.8), each needing a bake and a look: (a) lower LH.6 to about 15.5 and widen it to radius 1.6 (the slope over the plate's neighbour about 3 per cell, the cliff into the town kept, less drama); (b) keep the peak and ease the ruins' plate's own north and south neighbours (cells (217,-27) and (217,-29)) as a ramp so the hill is reached along its length; (c) draw the castle's cell as a shoulder with the tower on its own rock, as now. The east door (3985 east, 1.32 over the outside land) is the openings track. Undo: none (nothing written). Visual acceptance: pending.

Outcome 2026-11-28 (Cities Icons, branch feat/fornost-icons, with MAPEDIT.1107 step 2, ADR 0155): the castle's plate is gone: the Old
Castle is a gem (gem.fornost-old-castle) whose bed is the hill top, held flat at 20 (LH.6's height) by the bake, the tower and gate standing
on it, the ditch dug in front. The hill eases from it to the north (116754) and south (116642: the bed's approach from 116642 is a
walked slope); west to the ruins it falls about 10 over 5 units (the ruins' bed ends at 216.25), a steep face, not an ease over 1.5 cells:
the cell between the ruins and the town allows no more (3934: "the cliff that towers above you to the west"); east into the town the
cliff stays (3851). The east door of 3985 is inside the ruins instance now (MAPEDIT.1107 step 1). Not seen until the coordinator's bake.
Undo: drop gem.fornost-old-castle. Visual acceptance: pending.

## Verdict on the s1128h pictures (2026-11-28, Cities Icons; storage/tmp/shots-fornost-1128/a and b)

FAIL: back to fixing. The tower now stands on the hill (116704-eyes90: the tower and its crenellated wall on the crag),
but the hill still does not ease: it is a flat-topped block with a vertical west face into the ruins (116642-play) and a
raw earth face beside the town gate on the east (3373-eyes0). Expected: the hill falls to its neighbours over 1.5 cells
or more; ADR 0151/0155 keep the castle's bed at the hill's height, so the slope belongs on the land around it (LH.6's
radius and `steep`), not under the castle.

## Round 4 (2026-11-28, Cities Icons)

The user: "old castle is on the same height as fornost now? The lore says clearly, that it is on granite hill/rock". Asked
how high, the user chose "About 15 m above" the town. The castle's bed and LH.6 are now 26 (the town's ground is about 11).
LH.6's peak moved 3 east to the bed's centre (217.1875,-28): package s1128k's release verify had read the summit at 19 in the
castle's dike under a 20 bed ("LH.6 summit under gem.fornost-old-castle at 19.00, its bed 20.00"), because the castle moved
east and the summit's point stayed. The steep west and east sides are owned rock cliffs by FIX.688.

## Verdict on the s1128l pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1128l)

PASS, to the user. The Old Castle stands on a grey granite crag well above the town (fornost/116704-eyes90, gates/3373-eyes0:
grey rock, not earth, behind the town gate); its sides are owned rock cliffs (FIX.688), the tower and wall on top. The rock is
steep on every side rather than a walkable west slope: at 15 m over the ruins in half a cell that is a cliff, as the user's
choice of height and "granite hill/rock" make it. For the user to judge live: the crag's flat top and its blocky outline
from above (fornost/116642-play).

## Round 5 (2026-11-29, Cities Icons)

The user, on the s1128l result: "Uff, fornost itself is still rather empty. The old castle stands like on the edge, almost
falling into. The city. It is also too high up the hill, may be lik half or even 1/3 of it". Asked, the user chose half the
rise (about 8 m over the town). So:
- the castle and LH.6 are at 19;
- the castle is centred on its hilltop again (no offset), with LH.6's peak at the cell centre under it;
- the town icon gets three roofless pale houses and fallen blocks round its square and barracks.

## Verdict on the s1128m pictures (2026-11-29, Cities Icons; storage/tmp/shots-s1128m/cities)

PASS, to the user. The Old Castle centred on its rock at 19 (about 8 over the town, the user's "half"), its gate and wall reading from 3373-eyes0 and 116642-eyes90; Fornost town filled with roofless houses and fallen blocks (116704-eyes90).

## Closing note (2026-11-29, Cities Icons)

Waiting on the user's look. Known and left as is: the castle rock's west face drops about 9 m to the ruins over a few metres as a rock cliff (FIX.688's owned face); the ruins' inside job is a separate topic, not started.

## Root cause (2026-12-02)

Covered by FIX.792 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `user` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: (none)
- the branch field was: fix/guardpost-and-116725

Audit 2026-12-17: still open: the Fornost castle was reworked (rock crag, FIX.688, rounds 4 and 5, PASS pictures), but the user's look on the final result is still awaited and FIX.792 (root-cause, done) says close this map edit when its verification on this room passes; no recorded verdict. Open, waits on the user's look.

## Note 2026-12-22

2026-12-22: accepted by the user as it stands in 0.3.0 (picture from 116704 looking east). Known and accepted: the rock's west face stays a cliff of about 9 m to the ruins, not the ease over 1.5 cells the ticket asked for; one cell between ruins and town leaves no room for it.

## Closed by the user, 2026-12-22

> Close it

Source: the map-edit session, asked whether the Old Castle is fine like this. Recorded by f2e52c7c-4b4f-5760-984a-1531eee40cce.
