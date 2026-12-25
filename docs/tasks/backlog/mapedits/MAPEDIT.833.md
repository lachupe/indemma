---
id: "MAPEDIT.833"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.833 — Debris Pile 95761 under the causeway: remove the earth spikes that block its east and west connections (keep the north and south earth walls); the causeway columns now stand

## Request

Request: the user, 2026-11-15: "Also, now that there are columns of the causeway - remove the spikes of earth blocking east / west connections between the rooms. only in the room 95761, keep north and south walls of earth." (Seen in the FEAT.120 shot storage/causeway-2026-11-15/after/u95761-eyes.png: two tall earth pyramids stand in the room's east and west openings.)
Rooms / stable keys: The Debris Pile 95761 (exits east 95760, west 95762 Under the Causeway, north and south 119686 A Dark Plunge); the room has hand heights (data/overlays/heights_hand.json, with 12138) and the hand layout lines of MAPEDIT.105 and 571.
Expected result: no earth spike or earth wall in the east and west sides of 95761 (the ways to 95760 and 95762 stand open, the causeway columns visible through them); its north and south earth walls stay. Only this room: no rule change. Likely a hand `boundaries` entry for the two sides (kind none) or a sides_hand line; find first what draws the spikes (the sides' kind from tools/side_kinds.py, or the rock layer).

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: none (single ticket, worker worktree indemma-causeway2, branch mapedit/833-debris-pile)
Map identity: The Debris Pile 95761 (mume:15195059), cell (278,-170), under the Ruined Bridge 12138 (mume:5192758)
Authoring frame / displayed frame: land frame, cells; one fine point is 2 units, a cell 16
Edit / owned layer entries: NONE MADE. Cause found, and no hand layer reaches it (worker, 2026-11-15). The two "earth pyramids" are not side pieces: sides.json lists no east/west side for 95761 (the ways to 95760/95762 are open edges, kind none), and 95761 is in no side_kinds table. They are the bridges' abutments (bake/planes_region.py held_points_step(), "round 5: each bridge end an abutment"): every walked pair with a bridge room (bake/surface_corridors.walked_pairs: 12138-12139 and 12138-12133 are exits between two bridge rooms) holds a strip ABUT_HALF 3.5 either way of the walk, from the deck's end to 2.2 units under the deck, at the deck's height (heights 2.8 against the room's -2.2 floor: the planes.tiles snapshot of the release-keep run first shows them, 06-write is flat). Between two rooms of one continuous viaduct that strip is hidden by the deck where nothing lies under it; in 95761 (a room under the deck, HS.162) it stands as an earth pyramid at each junction, 277|278 (west) and 278|279 (east); the same at 276|277 (95762's west end, the bank). The north and south earth walls are the sides' hedge/shore enclosures (sides.json 95761:north, :south) and are untouched.
Undo: nothing changed.
Undo restores: n/a
Dependencies / unresolved choices: needs a bake code change, outside the map-edit worker's scope (brief: no bake/land/height code). Smallest fix: in held_points_step() skip the abutment when both rooms of the corridor are bridge rooms whose decks touch (a deck continuing into its neighbour has no bank to abut), or, to keep it to this one place, a hand list of joins (a new data key read there). No heights_hand statement (above/at/level/share/set_in/storey/ledge), sides_hand line or layout_hand `boundaries` entry touches held abutment points, so a hand-only edit is not possible; the ratchet is not involved. Either variant is a land bake (planes tiles) and moves every viaduct junction map-wide for the first, 3 junctions here for the second.

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: not met; see Dependencies (cause found, needs a code decision)
Focused checks / batch quick gate: <shared report link; relevant verdicts>
Found refresh: <not needed, pending or completed; designated writer/shared evidence>
Visual acceptance: <not inspected, requested off-screen or user accepted; named view>
Branch / SHA / dirty paths: <shared handoff link or record>
Status / next action / blockers: fixing; needs the small bake change named above, then a preview bake (planes) and eyes captures at 95761 east and west

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: fd47a1e5a (2026-11-15) names it; branch mapedit/833-debris-pile gone; nothing reopened it (ticket cleanup 2026-12-01)
- the branch field was: mapedit/833-debris-pile@2ba8878eb

## Status 2026-12-23

Checked in the baked data of today: it looks met. east/west open kind none; 95760-95762 floor -2.262; inset e=0 w=0, n=1 s=1 Owed: a picture after the next bake (guard tests/test_deck_abutments.py).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
