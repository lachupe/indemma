---
id: "MAPEDIT.65"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.48 (height/step4 before renumbering to MAPEDIT.65)"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.65 — Tower Hills chimney: 113725 Natural Chimney and 113726 Small Shelf a miniature behind 113001's west exit, 113727 High Flat Ledge squeezed into 112996


Renumbered 2026-10-18: MAPEDIT.48 on height/step4 until main gave MAPEDIT.48 to the Angmar check; the evidence strings in data/overlays/spaces.json, heights_hand.json and tools/place_by_hand/tower_hills_chimney.json still say MAPEDIT.48 (left so the found layers stay as baked).
## Request

Request: the user, 2026-10-17, walking the height-field re-bake at the Tower Hills: "in reality" 113001 Rocky Deadend has the entrance (its west exit) to 113725 Natural Chimney as a miniature or instance; 113725 has 113726 Small Shelf layered on top of it (up/down); 113727 High, Flat ledge is a ledged room squeezed into 112996 Ridge Overlooking the Tower Hills (its west exit leads there), raised as a ledge.
Rooms / stable keys: 113725 mume:2414803, 113726 mume:1895895, 113727 fp:c3c011f25da3, 112996 mume:1372783, anchor 113001 mume:8612779; neighbours 112994, 1032, 947 (the storey-0 rooms the story's drop put them on: 'enormous elevation boost').
Expected result: the chimney is a miniature behind 113001's west exit with the shelf over it; 113727 is the east half of 112996's cell, raised 2.5 or more over it by a height statement; 112994, 1032 and 947 stand on their land, no boost.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json (house:hand:tower-hills-chimney, positions and sizes of 113727 and 112996), data/overlays/heights_hand.json HS.1; spec tools/place_by_hand/tower_hills_chimney.json
Undo: take the lines tagged (tools/place_by_hand.py, tower-hills-chimney) out of spaces.json (apply the spec with its rooms and spaces emptied) and HS.1 out of heights_hand.json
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
Status / next action / blockers: written on branch height/step4 in round 3 of the height-field re-bake; the user's eye on the chimney is pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Handoff (map-edit batch, 2026-10-23)

Updated: 2026-10-23 (CEST), branch mapedit/batch-1023 (worktree mume3d-mapedit-1023; batch MAPEDIT.32, 49, 50, 51, 53, 58, 60, 65, 78)
What changed: Nothing new written: on main (tools/place_by_hand/tower_hills_chimney.json, its evidence still says MAPEDIT.48): space:natural-chimney a miniature behind 113001's west exit, 113726 on its storey 1; 113727 the east half of 112996's cell, raised by heights_hand.json HS.1.
Checks: check: 4 "do not meet": 113001 west / 113725 east (the miniature drawn inside 113001's west part, entered by its door, as the user's "entrance ... as a miniature"); 113726 west / 113727 east (the shelf on the miniature's storey 1 beside the raised ledge: the ledge's height, not a storey, carries it). Left as the user's words have it.
Proof (desktop, base origin/main 21552769d, layers identical to the branch): space_dump --all --against 10 differences, all MAPEDIT.78's (space:inside-the-gate and space:watchtower gone with their Portals; 7574, 7576, 7578, 115998, 116009, 115999 moved); room_fingerprint --around (44 rooms of the nine places) 9 of 3455 differ, all MAPEDIT.78's (the six rooms and 7570, 7572, 7573 beside them).
Found refresh: not needed
Visual acceptance: not inspected; the user should look at the chimney miniature, the shelf over it and the raised ledge beside it.
Next action: the user's look in the game.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
