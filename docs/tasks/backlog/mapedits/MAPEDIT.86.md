---
id: "MAPEDIT.86"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.86"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.86 — Chasm patch (patch:mume:7103648): 26 loose horizontal ways

## Request

Request: Found on 2026-10-21 while folding the hand-edit tests: a tried rule, "a hand-placed room's ways to rooms in its frame meet across the sides", failed on 26 loose horizontal ways, all in the Chasm patch. Not a code bug; the map's current state.
Rooms / stable keys: patch:mume:7103648 (the Chasm); the 26 ways are listed by the tried rule (not kept in tests/hand_edits_hold_smoke.gd).
Expected result: Look at the Chasm patch's hand placements; where a way's two rooms should meet across their sides, move them so they do, otherwise leave as is and note why.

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

**2026-10-24 audit:** patch frame removed by FEAT.105; re-census the loose ways after it lands.
