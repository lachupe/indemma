---
id: "MAPEDIT.49"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.49"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.49 — Stone bridge 8088: the ledge 8207 in the west half of the bridge's cell, 8194 south and 8195 east of it

## Request

Request: the user, 2026-10-17, at 8207 Ledge (the stone bridge 8088 A Sloping Bridge): "The ledge is located in a wrong place. If possible let it sit under the bridge, where the empty river cell flows. Like for a half room on the west side. The room 8194 should be south of the bridge and 8195 east of it."
Rooms / stable keys: 8207 Ledge mume:12433394, 8194 On a River mume:10872380, 8195 On a River mume:7851910; bridge 8088 mume:11731763, 8080, 8087, 8199 Near a Fork
Expected result: 8194 at [439,-53], 8195 at [440,-53], 8207 the west half of the bridge's cell [439,-52] (rect 438.5..439, -52.5..-51.5) on storey 0 under the deck; no shared cell; the river flows from 8080 south under the deck to 8194.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: data/overlays/spaces.json positions of 8194 (new), 8195 (439,-53 -> 440,-53), 8207 (438,-52,-1 half-height -> 438.75,-52,0 west half); spec tools/place_by_hand/mapedit49_bridge_ledge.json
Undo: drop the lines tagged (tools/place_by_hand.py, mapedit49-bridge-ledge); MAPEDIT.45's earlier lines for 8195 and 8207 were replaced (see git history)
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
Status / next action / blockers: written on height/step4 round 3; geometry_check lists the three rooms moved; the user's eye pending

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Handoff (map-edit batch, 2026-10-23)

Updated: 2026-10-23 (CEST), branch mapedit/batch-1023 (worktree mume3d-mapedit-1023; batch MAPEDIT.32, 49, 50, 51, 53, 58, 60, 65, 78)
What changed: Nothing new written: the record's lines (tools/place_by_hand/mapedit49_bridge_ledge.json) are on main: 8194 at (439,-53), 8195 at (440,-53), 8207 the west half of the bridge's cell (438.75,-52) on storey 0.
Checks: check: 6 exits do not meet, all the underpass the user asked for: 8080 south to 8194 and back cross the bridge's cell (the river under the deck), 8088 down to 8207, 8207 up/down to 8088 and 8194, 8194 up to 8207 (the ledge side by side with the deck and the river, not stacked: the user put it "under the bridge ... a half room on the west side" and 8194 south of the bridge). Left as the user's words have it.
Proof (desktop, base origin/main 21552769d, layers identical to the branch): space_dump --all --against 10 differences, all MAPEDIT.78's (space:inside-the-gate and space:watchtower gone with their Portals; 7574, 7576, 7578, 115998, 116009, 115999 moved); room_fingerprint --around (44 rooms of the nine places) 9 of 3455 differ, all MAPEDIT.78's (the six rooms and 7570, 7572, 7573 beside them).
Found refresh: not needed
Visual acceptance: not inspected; the user should look at the ledge under the west half of the deck, 8194 south and 8195 east of the bridge.
Next action: the user's look in the game.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main.
