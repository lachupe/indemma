---
id: "MAPEDIT.52"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.52"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.52 — Mountain Lake block: the cliff trail 8483-8486 and the waterfall path 8464-8471 two instances, the lakes 8487-8489 whole cells, a river below the spring, the peak 8260 at 2/3

## Request

Request: the user, 2026-10-17: "This is an important one, get it fixed before we move on. ... terrain gets much more complicated because of a few pieces": A "8486, 8483, 8484, 8485 - make them one instance"; B "8487, 8488, 8489 may then take all 3 of their room and let terrain around flow freely"; C "starting from 8278, north of it has some icon of mountainous paths. 8466, 8464, 8467, 8469, 8470, 8471 -> all one instance"; "And below all those rooms, there should be a river flowing! like below 8470"; "Also, i think this peak can [be] like 2/3 of what it is right now 8260. This will also deescalate many moves."
Rooms / stable keys: 8486 mume:2897835, 8483 mume:4287255, 8484, 8485; 8487 mume:7430848, 8488, 8489; 8466 mume:11439557, 8464 mume:2547805, 8467 mume:5553256, 8469 mume:14209402, 8470 mume:12902546, 8471 mume:4003165; anchors 8487 (north side), 8278 mume:1602759 (north side); 8482 mume:8461912; 8260 mume:10740876
Expected result: two instances (path:hand:cliff-trail, path:hand:waterfall-path), their rooms full size at MMapper's relative layout; the lakes whole cells; a river along the south of row -52 from the spring east to the river at 466,-55 (rivers_hand.json RV.1); the peak 8260 at 118.5 (2/3 of its rise over its surroundings)

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json (the old half-cell positions and sizes of 8486, 8483, 8466, 8464, 8467, 8469, 8470, 8471 and 8482, and 8487's size, out; two spaces and 3 positions in), data/overlays/rivers_hand.json (new file, the bake reads it), data/world/terrain_facts_hand.json height pin of 8260; spec tools/place_by_hand/mapedit52_instances.json
Undo: git revert of the commit that holds MAPEDIT.52; the removed MAPEDIT.36/38/45 lines are in the history of data/overlays/spaces.json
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
Status / next action / blockers: written on height/step4 (round 3 priority batch); the 8256-8257 east step (-15.3) did not change with the pin and is the user's next look; the user's eye pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-24 audit:** built in bb5c7f0ef (layout_hand 8486/8487/8464/8470, rivers_hand RV.1, 8260 pin); leftover for the look: the 8256-8257 east step of -15.3.

## 2026-10-25 follow-up: the instance north takes the free cell (branch mapedit/52-instance-north)

The user, 2026-10-25, at 8487 A Mountain Lake (the Misty Mountains), with a screenshot from above: "The instance north could take more space to the actual north. Actually there is like a whole room space."

**Found first.** 8487 (MMapper 452,-53) has the MAPEDIT.45 item 6 hand position [452,-51]; 8488 (6698261) and the third lake are also hand placed at row -51. So in the world frame the lake row is y=-51 (one whole cell each, 1x1), not -53, and 8486 is not in the world (it is in the instance, frame base [452,-52,0]), so cell 452,-52 holds no world room. The front portal was fitted by the rules to 0.438 x 0.438 at [452,-50.719] (found.json), inside the lake cell at its north shore. North of the lake, cell 452,-50, is MMapper's own "Trail" 12871007 (MOUNTAINS, west-east road, 1x1, no exit to the lake and no model): it reads as open ground from above, but it is a room's cell, not an empty one.

**Edit.** `data/overlays/layout_hand.json`, `space:the-cliff-trail`: a `portals` line `"mume:7430848 north": {"at": [452.0, -50.0], "size": [1.0, 1.0]}` (its own fields, no code). No room moved. Undo: drop that line.

| Cell | Before | Now |
|---|---|---|
| 452,-51 (8487 A Mountain Lake) | lake, with the portal block (0.438) at its north end, y -50.94 to -50.5 | lake only, 1x1, unchanged, no block |
| 452,-50 (Trail 12871007) | the trail's cell, open ground, nothing built | the portal's footprint, 1x1, the whole cell (y -50.5 to -49.5), its south edge on the lake's north shore, front to 8487 |
| 451,-51 / 450,-51 (8488, third lake) | lakes | unchanged |
| 451,-50 / 453,-50 (trail rooms) | trail | unchanged |
| 452,-52 (instance frame base, 8486) | inside the instance | unchanged |

Checked against the words: "more space to the actual north" (the block grows from the lake's north end into the cell north of it, nothing grows south or sideways of the lake); "a whole room space" (one cell, 1.0 x 1.0). Caveat: that cell holds the Trail room 12871007, so the footprint covers it; nothing is moved and `geo verify` reports 0 layout warnings, but the trail's own cell is now under the instance's footprint. The user decides whether that is what was meant.

Captures (off screen, shipped layers, 8487 from above): storage/tmp/mapedit-52/before/lake-top.png, after/lake-top.png (zoom 24), after-wide/lake-top-wide.png and after2/lake-top.png (zoom 40). Unbaked, the new footprint shows as a dark water-coloured hole in the land (the land under it is the old bake), larger than the 0.7-cell model block in it; the picture is not representative until the land is re-baked. Found refresh: needed (the portal record in found.json still says 0.438); bake: needed for the land under the new footprint.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
