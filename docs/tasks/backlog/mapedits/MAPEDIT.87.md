---
id: "MAPEDIT.87"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.87"
owner: "unassigned"
closed: "2026-11-08"
---

# MAPEDIT.87 — Hand-built features: one drawn-check per kind (falls, gate leaves, wrecks)

## Request

Request: Test coverage, filed with the map edits on the user's ask (2026-10-21). Folding the seven hand-edit tests into tests/hand_edits_hold_smoke.gd (5afaf7a4f) dropped their checks that specific hand-built pieces are drawn: the Glanduin falls, door leaves, the Buckland gate leaf, the Gulf wreck ship, the Havens lighthouse stacking.
Rooms / stable keys: Every hand entry of these kinds in the shipped layers (no room list in the test).
Expected result: If wanted, one rule per kind of hand feature, read from the layers: every hand fall has a drawn fall, every hand gate a gate leaf, every hand wreck its ship. No per-room pins (tests guard rules, not map state).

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

**2026-10-24 audit:** not a map edit but test coverage; falls part goes with FEAT.91 package 5's check; gate leaves and wrecks still wanted.

Triage 2026-11-07 (map-edit coordinator): not a map edit (test coverage), superseded.
