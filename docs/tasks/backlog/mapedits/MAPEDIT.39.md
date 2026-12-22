---
id: "MAPEDIT.39"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.39"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.39 — The house 108320 with 108301 as one instance over two cells: 108301's and the free cell west of 1358

## Request

Request: the user, 2026-10-16, same view as MAPEDIT.38: "Also the house next to it, sort of: 108320 should be an instance, together with 108301. And can take two room, 108301 and room (space) west of 1358".
Rooms / stable keys: house rooms 108320 and 108301, and room 1358 (the free cell west of it); on adra.xml: A Kitchen 108320 INDOORS 55,-76; A Garden of Herbs and Flowers 108301 FIELD 63,-80 (west to 108320); An Open Courtyard 1358 FIELD 64,-81.
Expected result: one instance (one house) for 108320 and 108301, placed over two cells: 108301's own cell and the free cell west of 1358; its entrances visible and walkable.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: FIX.227, MAPEDIT.6, MAPEDIT.38, MAPEDIT.39, MAPEDIT.40; owner mapedits-1016 (this branch); shared handoff /home/db/.config/Claude/side-session-notes/local_c4a5e84c-09bb-4ee5-9e9b-8673c05f7e45/mapedits-1016-handoff-2026-10-16.md
Map identity: /home/db/mume/adra.xml; the farmhouse rule space patch:mume:8784039 (anchor An Open Courtyard 1358 = mume:8784039 west to Entranceway 1385): 1385, A Kitchen 108320 = mume:3069718, 1361, 1386, 1387, 1388; A Garden of Herbs and Flowers 108301 = mume:6785199
Authoring frame / displayed frame: the farmhouse's own frame (patch:mume:8784039, MMapper cells 54..56,-78..-75) inside; the world outside
Edit / owned layer entries: data/overlays/spaces.json spaces.patch:mume:8784039 (tools/place_by_hand/mapedit39_farmhouse.json): display miniature (the rule's, a quarter scale in the cell 63,-81) -> portal (an instance), `add` 108301, footprint {at: [-16, 8], size: [16, 32]} = the cells 63,-81 (west of 1358) and 63,-80 (the garden's); rooms.mume:6785199 position 56,-76 in the farmhouse's frame, east of the kitchen, as its door east leads. Interpretation: the user's "108320 should be an instance, together with 108301" read as the farmhouse the kitchen is a room of (its six rooms) plus the garden, one house.
Undo: take out the lines tagged `(tools/place_by_hand.py, mapedit39-farmhouse)` from spaces.json and delete tools/place_by_hand/mapedit39_farmhouse.json
Undo restores: the rule's farmhouse miniature (found.json, scale 0.25, cell 63,-81) and the garden a room of the world at 63,-80
Dependencies / unresolved choices: none; the portal's look is the rule's house icon (no model chosen)

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: met headless: the space is a portal of seven rooms with the 2-cell footprint; inside, the kitchen's way east meets the garden. Its ways in from outside are portal ways: 1358 west (the anchor), 1357 west and 108300 south to the garden, drawn by MapLayout's side doors (not separately checked headless)
Focused checks / batch quick gate: tests/gulf_tharbad_mapedits_smoke.gd (new, all five requests) and the batch's one tools/quick_gate.sh with havens_block_smoke, props_smoke, room_sky_smoke, local_spaces_smoke: see the shared handoff for the verdict and log
Found refresh: pending (designated writer, after landing): a hand space entry changed
Visual acceptance: not inspected; the user's look from 1358 and 1357 (docs/revision.md)
Branch / SHA / dirty paths: claude/mapedits-1016-gulf-tharbad (worktree /home/db/mume/mume3d-mapedits-1016)
Status / next action / blockers: needs-verification: the user's look, especially whether the side doors at 1357 and 108300 read as ways into the house

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
