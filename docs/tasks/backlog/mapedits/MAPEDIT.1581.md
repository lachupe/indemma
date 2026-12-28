---
id: "MAPEDIT.1581"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {}
---

# MAPEDIT.1581 — Grey Havens street fit, windows, Valinor stair and tree clearances

## Request

Request: <the user's words or a faithful short description>
Rooms / stable keys: <IDs and names; relevant adjacent rooms>
Expected result: <what should change in geometry/presentation>

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- <The requested change and how to see it, including nearby geometry that must remain correct.>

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
## Goal and scope

User on 28 December 2026 after the nb5 street review. “Please go on and fix these issues in both towns. Narrow Well Passage, add windows and detail to the blank facades, fix the staircase and tree roots. Leave props for the next pass. Make decisions yourself and push this topic.”

## Acceptance

- Harlond 1670 has a 5 m wide strip. Bring its walls closer towards an arm span while preserving both exits. Give the long blank walls facing Crab Alley and Ropemaker’s Street residential windows and architectural detail. Vary repeated fronts in Forlond. Keep the existing Elven kit.
- Connect the existing spiral at Valinor Street 1642 visually to the wall and Watchtower 1703, with both directions still usable.
- Preserve shade and pull exposed roots off the travel line in Crab Lane and Shaded Lane. Do not add furnishings or introduce the withdrawn models.

## Validation

Capture rooms: 1670, 1688, 1657, 1615, 1643, 1642, 1703, 1684, 1775, 1759, 1746, 1744

Compare against the 12 views in the knowledge study street-review directory. Measure narrow clearances and staircase continuity. Check neighbouring rooms.

## Handoff / resume

Codex owns feat/havens-street-fit-1228.
