---
id: "MAPEDIT.150"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.150"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.150 — 7436 drawn as an instance, not a miniature

## Request

Request: the user, 2026-10-26, playing main after FIX.301: "7436 is still a miniature, should be an instance."
Rooms / stable keys: 7436 and the miniature it belongs to (read its space from the layout).
Expected result: the place behind 7436 drawn as an instance with a way in read from both rooms' words; no miniature.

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

## Outcome (2026-10-26)

space:cave-4 (Cave 7437) drawn as an instance (display instance, hand), entered south from Cliff 7436 by its hidden door; its way in was a 'window' (the miniature in the cell 412,-67), now a cave mouth model on 7436's south side. Words: 7436 "top of a cliff ... rises sheer from a lake", 7437 "pull yourself through the wet tunnel". Undo: drop space:cave-4 from the spec/layer. Visual: before/after captured, user's look pending.

Batch: MAPEDIT.150-158 + FIX.302, branch claude/mapedit-150-158-bruinen (bde18f40d), spec tools/place_by_hand/mapedit150_158.json; arrows 291 -> 287 (gone: 6981<->6762, 7045<->7505; none new); gate: quick_gate on arch at 38729631b: 14/15 Godot + 31 python passed; red found_fresh_smoke only (the found refresh, the writer's); pictures: https://claude.ai/artifact/Vwm47vTwW14Atz3riGvoVw. Found refresh: needed (layout_hand rooms 13, spaces 2; the designated writer). 

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
