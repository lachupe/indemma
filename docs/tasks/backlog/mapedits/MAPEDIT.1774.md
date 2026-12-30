---
id: "MAPEDIT.1774"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
requests: ["FIX.2333"]
verification: {"visual": "No wall of one building stands inside the other at 2247/2248 and 18794/18795"}
topic_plan: "self"
fast_check: "tests.test_place_walls"
deep_check: "pictures after a bake"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "in-progress"
branch: "mapedit/next-1230"
worktree: "mume3d-last-mapedits-1229"
stage_note: "after FIX.2333 and FIX.2366"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/next-1230", "started": "2026-12-30T00:14:21Z"}
---

# MAPEDIT.1774 — Two pairs of buildings overlap at a corner: 2247/2248 and 18794/18795

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- No wall of 2247 stands inside 2248, nor the other way round; the same for 18794 and 18795.
- place_walls_census --miniatures reports no overlap_sides for the four rooms.
- Every exit of the four rooms still connects.

## Validation

Capture rooms: <room numbers for manual entries>
Use the reported camera for its room when available. Specify the relevant side and a view of the entire room.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
Fact and owner: <the hand row this edit writes and the tool that owns it, e.g. room.hand_position: tools/place_by_hand.py>
Map identity: <when relevant>
Authoring frame / displayed frame: <when relevant>
Edit / owned layer entries: <before → after; reason/evidence>
Undo: <script/diff/journal and this ticket's touched entries>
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
Status / next action / blockers: <per-ticket result>

Reuse the batch's deduplicated checks, one gate and one handoff/landing. Keep this
ticket's evidence, undo and visual status distinct; headless green alone is not done.

## Note 2026-12-30

Found by the corrected census of overlapping buildings (FIX.2333), measured on the world of wide1229b. In each pair the two buildings' drawn rooms reach 0.156 of a cell (2.5 units) into each other at one corner, 8 sides in all, so a wall of one stands inside a room of the other. The fix moves a room slightly; first check which building can give way and write a before and after table. The user decides nothing here unless a room's place changes visibly. Capture rooms: 2247, 2248, 18794, 18795.

## Validation

Capture rooms: 2247, 2248, 18794, 18795

## Note 2026-12-30

Before and after, middle of each house in cells: 2247 (139.281, -87.0) to (139.281, -86.8125); 2248 (139.0, -87.281) to (138.8125, -87.281); 18794 (339.281, -251.0) to (339.281, -251.1875); 18795 (339.0, -250.719) to (338.8125, -250.719). Overlap 0.156 of a cell before, a gap of 0.031 after, all inside their yard's cell. Branch mapedit/next-1230. The found layer's refresh has 0 open entries (measured with half the shift). Needs a bake; for a later one than FIX.2333, MAPEDIT.1642 and 1789.

## Note 2026-12-30

Landing gate passed on mapedit/next-1230 @ 443d021697 (2 Godot tests, 25 python modules). MAPEDIT.1775 follows on the same branch; one review and one hand-over for both.

## Note 2026-12-30

Reviewed (land with notes) and handed over for the next bake: mapedit/next-1230 @ 443d021697. The found refresh dry run on the final positions has 0 open entries. After the bake: place_walls_census --miniatures without overlap_sides for the four rooms, pictures of 2237 and 18258 with the yard's cart, the camp's props and the houses' doors.

## Note 2026-12-30

The user, 2026-12-30: "Land everything, orga decides when it goes in, i will take a look later". The coordinator sets the time; the ticket stays open for the user's look.
