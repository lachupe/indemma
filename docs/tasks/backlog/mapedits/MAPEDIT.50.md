---
id: "MAPEDIT.50"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.50"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.50 — A Steep Slope (8165-8193) a miniature of 22 rooms at MMapper's relative positions north-east of 8186

## Request

Request: the user, 2026-10-17: "Whole area after going up from 8186 is completely broken. It is an instance or alike, but exits leads in strange ways. May be it should be a miniature in just a few rooms instead?" (the coordinator's reading: a miniature of all 22 rooms at about scale 0.5)
Rooms / stable keys: patch:mume:12274872 A Steep Slope, rooms 8165-8180 and 8188-8193; entries 8186 up 8189, 8180 east 8181, 8176 down 8131
Expected result: a miniature (display miniature, scale 0.5, footprint in the free cells north-east of 8186) with every room at MMapper's relative position on storey 0, none sharing a spot; its ups short climbs by the grid form rule; its entries short

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json: space patch:mume:12274872 (display miniature, scale, footprint) and 22 room positions in its frame; spec tools/place_by_hand/mapedit50_steep_slope.json
Undo: drop the lines tagged (tools/place_by_hand.py, mapedit50-steep-slope)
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
What changed: Written: On Top of a Mountain 8172 (mume:16104795) one spot of the miniature (a hand size of 1x1 in the space's frame). found.json's old squeeze kept it 1.5 spots deep, over Small Valley 8165 and On Top of a Mountain 8171 (the space's two shared-cell warnings), against the request's "none sharing a spot". The spec's watch ids made integers (check crashed on 8180.0). Undo: drop the size line of mume:16104795.
Checks: check 13 -> 11, the two warnings gone, 8171/8172 meet. Left: the ups side by side (8167-8172, 8173-8193, 8189-8192: the request's "short climbs by the grid form rule"); 8191 up 8171 (diagonal) and 8192 up 8171 (two spots), MMapper's own odd ups (8171 stood over 8191 on z 2), no layout of 22 rooms on one storey meets them without breaking a level exit; the ways in: 8186 up to 8189, 8180 east to 8181, 8176 down to the cave 8131 (an instance). NOT in the game yet: space_dump --all still draws found.json's rectangles for the slope (8172 at (434.375,-56.25), 0.75x1.5, before and after), so this line and the record's earlier 22 lines wait for the designated writer's found refresh.
Proof (desktop, base origin/main 21552769d, layers identical to the branch): space_dump --all --against 10 differences, all MAPEDIT.78's (space:inside-the-gate and space:watchtower gone with their Portals; 7574, 7576, 7578, 115998, 116009, 115999 moved); room_fingerprint --around (44 rooms of the nine places) 9 of 3455 differ, all MAPEDIT.78's (the six rooms and 7570, 7572, 7573 beside them).
Found refresh: needed (designated writer) for the slope's hand lines
Visual acceptance: not inspected; the user should look at after the found refresh: the 22 rooms at MMapper's relative spots north-east of 8186, none sharing a spot.
Next action: the user's look in the game.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
