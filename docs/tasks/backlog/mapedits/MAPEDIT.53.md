---
id: "MAPEDIT.53"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.53"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.53 — Layout batch A: Dangerous Climb (8264, 116255 squeezed, 116256 a whole cell, 116257 the summit alone)

## Request

CORRECTION, the user, 2026-10-17, angry: "8264 and 116255 - first room, squeezed (this is done, correct). 116256 and 116257 - squeezed in the next room (NOT DONE, INCORRECT). And the place where room 116257 currently is FREE, FOR THE TOP OF THE MOUNTAIN. 116256 to 116257 - make it just 1/3 of current height of 116257. Top of the mountain -> at current height of 116257." Done: 116256 (west) and 116257 (east) halves of (446,-51); (447,-51) holds NO room: the summit, land (data/overlays/land_hand.json LH.1, 146.5, the east side steeper; tools/world_bake.py read_hand_summits/stamp_hand_summits, self-check case); heights 8264 101, 116255 106, 116256 111, 116257 116 (hand pins and exact rises, the generated rises vetoed, HS.2-HS.4 at 5). Baked: 100.7, 105.9, 111.25, 116.6; the summit cell's coarse land 137.8 (bands blend it to its room neighbours).
Request: the user, 2026-10-17 (layout batch L1, the Dangerous Climb): "starting from the bottom squeeze two rooms into one, leave the last room for the top only ... Make the steps less steep. Add the top in the last room."
Rooms / stable keys: 8264 mume:10426586, 116255 mume:11075568, 116256 mume:7900035, 116257 At the Top mume:2780839; 8265 Trail north of 8264
Expected result: 8264 and 116255 halves of cell (445,-51); 116256 a whole cell (446,-51); 116257 alone in (447,-51), the summit; the rise spread evenly from 8264 about 104 to 116257 about 146.5 (steps of 14.2, HS.2-HS.4 stand)

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: the layout batch (MAPEDIT.53-58), worktree height-step4, one found refresh, one bake, one gate (step4.md)
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json (positions and sizes of the four rooms), data/world/terrain_facts_hand.json (height pins 8264 at 104, 116257 at 146.5); spec tools/place_by_hand/layout_batch.json
Undo: drop the lines tagged (tools/place_by_hand.py, layout-batch) for these rooms and the two pins; the old lines (noc-mapedit38) are in git history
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

## 2026-10-18: second correction (the top room at the top), height/bake5

The user, 2026-10-18, verbatim: "Another issue :( i am sorry, but i misread the dangerous climb descriptions. It seems i used mgoto to the top and read and pasted descriptions of the lower rooms, not the top one. So, the last room of the dangerous climb must be at the top. Can you edit it again? It is like this - 3 rooms space for the peak, current height is ok and 4 rooms. We probably want full top room and full room below the top, the first two share room. Biggest jump in height should happen between top, third and second rooms."

| cell | rooms | height wanted | baked (bake5, grid 8b6c3956) |
|---|---|---|---|
| (445,-51) | 8264 west half, 116255 east half (the first two share the room) | 8264 at the trail (~101-104), 116255 a small step above (~106-110) | 8264 100.94, 116255 106.31 (trail 8265 north 105.06) |
| (446,-51) | 116256 the whole cell ("full room below the top") | a big step up from 116255 (~125-128) | 116256 127.0 |
| (447,-51) | 116257 At the Top the whole cell ("full top room") | the peak at the summit's height (~146.5); LH.1 is the room's own height | 116257 146.5; its cell's land 147.4 at most, the cells round it lower (east 139.8, south 131.1, west 135.1): a peak |

Rises: 8264 -> 116255 5.4, 116255 -> 116256 20.7, 116256 -> 116257 19.5 (all three the surface's steep walks, climbs). All 15 hand statements held.
Edits: data/overlays/spaces.json (mume:7900035 at [446,-51] size 1x1, mume:2780839 at [447,-51] size 1x1); data/world/terrain_facts_hand.json
(pins 116256 127, 116257 146.5; rises 116255->116256 21, 116256->116257 19.5); data/overlays/heights_hand.json (HS.3 by 20, HS.4 by 18,
new HS.23 `at` 116257 146.5, HS.24 `at` 116256 127); data/overlays/land_hand.json LH.1 removed (the summit is the room).
Undo: mume:7900035 at [446.0,-51.0,0.0] size [0.5,1.0] and mume:2780839 at [446.5,-51.0,0.0] size [0.5,1.0]; pins 111 and 116; rises 5
and 5; HS.3/HS.4 by 5, HS.23/HS.24 dropped; LH.1 back ({"id": "LH.1", "at": [447, -51], "height": 146.5, "radius": 1.2, "steep":
{"toward": 0, "radius": 0.8}}, its reason in git history at 7efe0761e).
Found refresh: completed on height/bake5 (0 entries; the positions are the hand layer's). Visual acceptance: not inspected (the user's eye).
Ways: the pairs are the ways5 code's (not checked in the game here).

## Handoff (map-edit batch, 2026-10-23)

Updated: 2026-10-23 (CEST), branch mapedit/batch-1023 (worktree mume3d-mapedit-1023; batch MAPEDIT.32, 49, 50, 51, 53, 58, 60, 65, 78)
What changed: Nothing new written: the second correction (2026-10-18) is on main (tools/place_by_hand/layout_batch.json): 8264 and 116255 halves of (445,-51), 116256 the whole (446,-51), 116257 At the Top the whole (447,-51).
Checks: check: the four ups/downs of the climb are side by side, climbs by the grid's way forms with the rises the user asked for ("biggest jump in height between top, third and second rooms"); nothing else.
Proof (desktop, base origin/main 21552769d, layers identical to the branch): space_dump --all --against 10 differences, all MAPEDIT.78's (space:inside-the-gate and space:watchtower gone with their Portals; 7574, 7576, 7578, 115998, 116009, 115999 moved); room_fingerprint --around (44 rooms of the nine places) 9 of 3455 differ, all MAPEDIT.78's (the six rooms and 7570, 7572, 7573 beside them).
Found refresh: not needed
Visual acceptance: not inspected; the user should look at the climb's steps and the top room at the peak.
Next action: the user's look in the game.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
