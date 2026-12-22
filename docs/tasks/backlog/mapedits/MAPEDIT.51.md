---
id: "MAPEDIT.51"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.51"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.51 — The Dry Cave 8112 (cave:mume:14647630) an instance

## Request

Request: the user, 2026-10-17: "The cave 8112 should be an instance"
Rooms / stable keys: cave:mume:14647630 Dry Cave 8112, Sleeping Cave 8113, Back of Cave 8114; entered from 8109 Deep Valley (south)
Expected result: the cave is an instance: a portal outside, its own frame inside (display portal)

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json: space cave:mume:14647630 display portal; spec tools/place_by_hand/mapedit51_dry_cave.json
Undo: drop the line tagged (tools/place_by_hand.py, mapedit51-dry-cave)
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
Status / next action / blockers: written on height/step4 round 3; the user's eye pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Handoff (map-edit batch, 2026-10-23)

Updated: 2026-10-23 (CEST), branch mapedit/batch-1023 (worktree mume3d-mapedit-1023; batch MAPEDIT.32, 49, 50, 51, 53, 58, 60, 65, 78)
What changed: Nothing new written: space:dry-cave-2 (8112, 8113, 8114) is an instance on main (tools/place_by_hand/mapedit51_dry_cave.json).
Checks: check: 8109 south / 8112 north "do not meet": the way through the instance's Portal, as an instance has it; no arrows.
Proof (desktop, base origin/main 21552769d, layers identical to the branch): space_dump --all --against 10 differences, all MAPEDIT.78's (space:inside-the-gate and space:watchtower gone with their Portals; 7574, 7576, 7578, 115998, 116009, 115999 moved); room_fingerprint --around (44 rooms of the nine places) 9 of 3455 differ, all MAPEDIT.78's (the six rooms and 7570, 7572, 7573 beside them).
Found refresh: not needed
Visual acceptance: not inspected; the user should look at the cave's Portal south of Deep Valley 8109 and the cave inside.
Next action: the user's look in the game.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
