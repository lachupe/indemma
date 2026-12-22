---
id: "MAPEDIT.48"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.48"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.48 — Angmar citadel: check MAPEDIT.46 against the room descriptions (roofs?), then re-read the place

## Request

Request: the user, 2026-10-18, on the stale Angmar place reading after MAPEDIT.46: "I guess C for angmar. I recall I
asked for change, but I did not read the room descriptions. May be there are no roofs for example?"
Rooms / stable keys: Angmar's citadel, special:mume:12994237 (entrance 12994237) and what MAPEDIT.46 changed: the
keep's Inside a Towering Keep (102812, 102813), Checkpoint 102824, Passages 102825/102835 `sky: roofed`, The Burning
Stakes 102807 and Fountain Court 103000 `sky: open`, MapBuildings.off_streets() lids (Black Hall, Dark Chamber, Ghastly
House). With found.json refreshed after MAPEDIT.46 (mainfix-2026-10-18) the space holds 74 rooms (was 54): keep:mume:9980602
is gone into it, house:mume:11464854 and house:mume:9055211 split out of it (mume:3597226, mume:11022379 left it).
Expected result: (1) each MAPEDIT.46 roof/open line checked against its room's description; any the text does not
support taken back or changed; (2) the place re-read over its rooms as the rules find them then
(`tools/place_reading.py prepare/check/store --space=special:mume:12994237 --place=angmar-12994237`), and the skip in
tests/test_place_reading.py (STALE_READINGS) removed.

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

Parked 2026-10-18: folded into MAPEDIT.66 (the user: Angmar "needs a complete re-do some time later").

**2026-10-24 audit:** closed with MAPEDIT.66 (41c574125).
