---
id: "MAPEDIT.60"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.60"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.60 — The quarry cave 8566 (cave:mume:8635837) an instance

## Request

Request: the user, 2026-10-17, at 8567 Dried Out Lake, exit north ("quarry") to 8566: "8566 This cave needs to be an instance. Otherwise it produces this strange cave entrance."
Rooms / stable keys: cave:mume:8635837 (found.json: anchor 8567, rooms 8566, a miniature drawn as a tall rock lump with a narrow arched slot); entered from 8567 (north)
Expected result: the cave is an instance: its portal a cave mouth in the rocky wall north of 8567 ("To the north you see a rocky wall"), seated on the ground (ModelFooting), the room out of the world frame, its inside not laid out

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json: space cave:mume:8635837 display portal; spec tools/place_by_hand/mapedit60_quarry_cave.json
Undo: drop the line tagged (tools/place_by_hand.py, mapedit60-quarry-cave)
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
Status / next action / blockers: hand entry applied on height/rules-build (worker B); needs the next bake (worker A) to take the room out of the world frame; the user's eye pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Handoff (map-edit batch, 2026-10-23)

Updated: 2026-10-23 (CEST), branch mapedit/batch-1023 (worktree mume3d-mapedit-1023; batch MAPEDIT.32, 49, 50, 51, 53, 58, 60, 65, 78)
What changed: Nothing new written: space:dark-cave-5 (8566) is an instance on main (tools/place_by_hand/mapedit60_quarry_cave.json).
Checks: check: 8567 north / 8566 south "do not meet": the instance's Portal, as wanted; no arrows.
Proof (desktop, base origin/main 21552769d, layers identical to the branch): space_dump --all --against 10 differences, all MAPEDIT.78's (space:inside-the-gate and space:watchtower gone with their Portals; 7574, 7576, 7578, 115998, 116009, 115999 moved); room_fingerprint --around (44 rooms of the nine places) 9 of 3455 differ, all MAPEDIT.78's (the six rooms and 7570, 7572, 7573 beside them).
Found refresh: not needed
Visual acceptance: not inspected; the user should look at the cave mouth in the rocky wall north of Dried Out Lake 8567.
Next action: the user's look in the game.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
