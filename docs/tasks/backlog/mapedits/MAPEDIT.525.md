---
id: "MAPEDIT.525"
kind: "mapedit"
status: "done"
priority: "P1"
area: "tharbad"
renamed_from: []
owner: "unassigned"
closed: "2026-11-15"
---

# MAPEDIT.525 — Tharbad: 11581 and 11582 stand one room north of their parents 11579 and 11584 (hand placement)

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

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

## Goal and scope

The user, in-game 2026-11-09 (item 10 of storage-notes/coordinator/USER-LOOK-2026-11-09.md): "rooms 11581 and 11582 should stand 1
north of their parent rooms 11579 and 11584". A hand placement spec, tools/place_by_hand/<name>.json, applied with
tools/place_by_hand.py apply; it rides the next package.

## Acceptance

- 11581 stands one cell north of 11579 and 11582 one cell north of 11584, in their frame; `place_by_hand.py check` shows no drift.
- hand_edits_hold_smoke: none newly lost.

## Validation

place_by_hand.py check; hand_edits_hold_smoke; a picture.

## Decisions and evidence

The user's words above.

## Handoff / resume

Updated: 2026-11-10 CET
Commit: branch mapedit/tharbad-eregion-1109 (see the hand-over)
Implemented: tools/place_by_hand/tharbad.json: 11581 at 213,-189 and 11582 at 214,-189 (storey 2, space:tharbad), one north of 11579 (213,-190) and 11584 (214,-190); applied. Undo: drop the two lines (spec tharbad).
Validation: place_by_hand check; hand_edits_hold_smoke; see the hand-over
Next action: user looks at it in game
Blockers / unverified: 11583 (On the Roofs, 217,-188) and the tower roof now stand two cells east of 11582 (the east way of 11582 does not meet); not moved, not asked
