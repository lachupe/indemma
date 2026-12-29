---
id: "MAPEDIT.1319"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Ten map edits 1227"
implementers: ["5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "7c9c9544-631c-59f0-8b4a-404938212f80", "Mapedit orphans", "Mapedits", "Ten map edits 1227", "db435289-2b2c-4487-84a3-18a69660c81f"]
stage: "in-progress"
branch: "mapedit/last-1229"
worktree: "mume3d-last-mapedits-1229"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-last-mapedits-1229", "branch": "mapedit/last-1229", "started": "2026-12-29T14:49:57Z"}
---

# MAPEDIT.1319 — Overlapping miniatures: Hobbiton square inside road-to-the-hill and a-mill-yard; white-square 2463; shepherdess-home vs majestic-trees 580/619

## Request

Request: found by the B6 miniature census (tools/place_walls_census.py --miniatures, class overlap_sides; caves/b6-miniature-walls):
two in-place miniatures' realised cells overlap, so one miniature's own sides stand inside the other's yard (the "land fences inside
Hobbiton's road" of BLOCKS.md B6 are these, not the land pass).
Rooms / stable keys: hobbitonsquare 2427, 2428, 2432 inside road-to-the-hill and a-mill-yard; 2463 (white-square); 580 / 619
(shepherdess-home vs majestic-trees). 9 sides in all.
Expected result: each miniature's cells are its own (layout/found), no miniature's sides inside another's footprint; overlap_sides 0.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Edit and acceptance

Batch / shared handoff: <IDs or link; owner/worktree>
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

Worker me-1201d, 2026-12-01: found by the B6 census (miniatures' cells overlapping): block B6's own work, left for the Caves session.

## Root cause (2026-12-02)

Covered by FIX.793 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Status 2026-12-23

Looked into today; it waits on FIX.793 (one course per closed stretch). REFUTED as met: place_walls_census --miniatures on today's bake still reports overlap_sides for hobbitonsquare in a-mill-yard and road-to-the-hill, white-square 2463, majestic-trees in shepherdess-home

## Aligned with House kit 2026-12-24

Mapedits does it on top of House kit's landed branch.

## 2026-12-27

Released: waits on FIX.793, which House kit owns. No work of its own here.

## Note 2026-12-29

FIX.793 is closed; this overlap is now worked in FIX.2333, after the bake of 2026-12-29.
