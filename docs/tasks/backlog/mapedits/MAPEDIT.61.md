---
id: "MAPEDIT.61"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.61"
owner: "unassigned"
closed: "2026-10-18"
---

# MAPEDIT.61 — 8107 Deep Valley's hidden north door a cave portal with Goblin-town's icon (the Inner Caves)

## Request

Request: the user, 2026-10-17 (rules-build.md item 13, "yes"): 8107 Deep Valley's hidden north exit leads to 8130 Backdoor; show Goblin-town's cave-door icon there, set in the cliff notch ("a large notch in the cliff directly to the north, and many boulders have been piled there"); the rest of the Steep Slope miniature stays.
Rooms / stable keys: 8107 mume:4235360 (Deep Valley, north DOOR); 8130 mume:14491814 Backdoor and the Inner Caves behind it, cave:mume:3585901 (17 rooms 8115-8131: 8115-8119, 8121-8131 and 8120 mume:15912095); 8176 mume:3585901 (Back of Cleft, a room of the Steep Slope miniature patch:mume:12274872) whose down reaches 8131.
Expected result: the Inner Caves are an instance of their own (portal) entered at 8107's north door, drawn with the cave-door model (EntranceModels cave_door) against a rock north side; 8130 and the caves are rooms of that instance, not of the Steep Slope miniature, which keeps its 22 rooms.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: docs/tasks/archive/height-field/fix-avatar-8107.md; worktree fix-avatar, branch height/fix-avatar-8107
Map identity: adra.xml (29,991 rooms)
Authoring frame / displayed frame: cave:mume:3585901 (own frame) / world, the portal north of 8107
Edit / owned layer entries: data/overlays/spaces.json: space cave:mume:3585901 (found: a miniature nested in the Steep Slope, way down from 8176) -> hand: display portal, icon cave, anchor 8107 north to 8130; room mume:4235360 boundaries north rock. Spec tools/place_by_hand/mapedit61_goblin_back_door.json (MUME3D_MAP=/home/aza/mume/adra.xml).
Undo: drop the space line tagged (tools/place_by_hand.py, mapedit61-goblin-back-door) and the room line mume:4235360 {"boundaries": {"north": "rock"}} (it carries no tag: fields have no evidence of their own).
Undo restores: the found cave (miniature "fit under its anchor", inside the Steep Slope, entered by the way down from 8176); 8107 north a boulder in rock by door_looks (readings.json).
Dependencies / unresolved choices: MAPEDIT.50 (Steep Slope miniature). The way down from 8176 into 8131 is a way door into the portal (SpaceEntries), not seen.

Check direction first, then passages, overlaps, frame crossings and miniature
entrances. Keep the source grid separate from float layout, compare arrows and
exemptions before/after, and do not overwrite the game's live overlay. One named
place may be a hand exception; new heuristics/contracts or rebakes are separate scope.

## Result and handoff

Geometry acceptance: met headless: tests/rules_build_smoke.gd check_back_door (portal, anchor 8107 north, entrance 8130, cave_door true, model entrance_cave_door, 8130/8115 in the instance, Steep Slope still a miniature).
Focused checks / batch quick gate: see docs/tasks/archive/height-field/fix-avatar-8107.md
Found refresh: NEEDED, not done here (the hand layer changed; the designated writer refreshes found.json and bakes: the cave leaves the Steep Slope frame).
Visual acceptance: not inspected; the user's eye pending at 8107 after the next bake.
Branch / SHA / dirty paths: height/fix-avatar-8107
Status / next action / blockers: hand entry applied; needs the next found refresh and bake; the user's eye pending.

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

Closed 2026-10-18: the user looked in the game ("done").
