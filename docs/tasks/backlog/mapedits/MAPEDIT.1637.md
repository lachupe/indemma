---
id: "MAPEDIT.1637"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Fornost reshaping"
verification: {"visual": "Inspect the gate through courtyard and 10 by 30 m hall, with tower stacks aligned"}
topic_plan: "self"
fast_check: "test_specs_apply.py"
deep_check: "Compare solved footprints and doorway runs"
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
stage: "in-progress"
branch: "mapedit/fornost-castle-29"
worktree: "mume3d-fornost-minas"
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "Fornost reshaping", "machine": "archalpha", "worktree": "mume3d-fornost-minas", "branch": "mapedit/fornost-castle-29", "started": "2026-12-29T13:57:38Z"}
---

# MAPEDIT.1637 — Fornost — reshape Minas Brethil inside its walls

## Request

Request: “Ok, reshape Minas Brethil properly and check lids unpacking in all the new rooms and houses in Fornost as well. Fix issues as you go, work in parallel.” “And prepare your work for handing over, we need this in the coming release”
Rooms: 24 Minas rooms in storage/fornost-castle29/castle.md.
Expected result: continuous gate axis and full square court.

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.
These three lines are sufficient to file a request. Fill the remaining fields when
processing it; expand into a separate design only when the change needs one.

## Acceptance

- Keep the 24 rooms, exits and approach. Widen the court to 16 m square, align the tower stacks and size the Hall of Ancient Tales to 10 by 30 m.

## Validation

Capture rooms: 3764, 3769, 3773, 3777, 3779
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
