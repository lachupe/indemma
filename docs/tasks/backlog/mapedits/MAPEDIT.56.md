---
id: "MAPEDIT.56"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.56"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.56 — Layout batch D: Deep Valley 8106-8110 (west rim raised, the valley lowered) (done, L5) -- only the back door 8107 to 8130 remains (needs a door look)

## Request

Request: the user, 2026-10-17 (layout batch L5, K05): Deep Valley 8106-8110: west rim raised (~+20) and the valley rooms lowered so they sit below their surroundings, "sheer cliffs" on the sides without exits. L14 (8107 north hidden door to 8130 Backdoor with a cave mouth / back gate of Goblin-town's kind, "a large notch in the cliff directly to the north, and many boulders")
Rooms / stable keys: 8106 8107 8108 8109 8110 Deep Valley; the rim 7854 Misty Mountains (432,-58), 7847 Steep Hills (432,-59), 7846 (432,-60); 8105 Deep Valley east; 8130 Backdoor (in the Steep Slope miniature)
Expected result: L5: HS.5-HS.8 (heights_hand.json): the west rim at least 10 over 8108 and 8109 (7854, 7847), 7846 at least 6 over 8109, the east rim 8105 at least 4 over 8106; the bake raises the rim about +20 (the valley floor was 114-116, the rim 94-109). L14 NOT DONE: a hand door look (`door_looks`, docs/outdoor-doors.md "Where the look comes from", step 1) is "not built yet"; the way into the Steep Slope miniature is drawn by door_look()/cave_mouth() from the rooms' words and names; a code change, outside this batch

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: the layout batch (MAPEDIT.53-58), worktree height-step4, one found refresh, one bake, one gate (step4.md)
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/heights_hand.json HS.5-HS.8 (L5); nothing for L14
Undo: drop HS.5-HS.8 from data/overlays/heights_hand.json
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
Status / next action / blockers: L5 written; L14 open (needs the door_looks hand entry in MapPresentation.door_look(), or the user choosing another look); bake and the user's eye pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

**2026-10-24 audit:** L5 done (a9daa349e, HS.5-HS.8); remaining L14 back door 8107 -> 8130 goes with FEAT.105's Portals.

**2026-10-24 map-edit pack:** done. L14 was built by MAPEDIT.61 (done, 85cb2d61a): space:inner-caves in
data/overlays/layout_hand.json, an instance entered by 8107's hidden north door to 8130 Backdoor, its Portal Goblin-town's
cave-door model in the cliff notch, 8107's north side rock (tools/place_by_hand/mapedit61_goblin_back_door.json). Nothing
new written.
