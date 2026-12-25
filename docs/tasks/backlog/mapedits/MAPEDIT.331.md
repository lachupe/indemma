---
id: "MAPEDIT.331"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.331 — Above a Waterfall (8469): on the valley's west side with 8470 and 8471; the waterfall is the river falling, one unbroken river

## Request

Request: The user, 2026-11-04, in game (the river try copy): "Above waterfall room should be also on the western side of the valley, together with 8470 and then 8471. If needed add 8470 to the instance of 8471. Waterfall should be the river falling, not some water from above. The river should be uninterrupted." Seen: 8469 stands on a rock block east of the valley with a DEATH-marked drop beside it; the river runs in a separate gorge to the west; the water at the fall looks like water coming from above, not the river going over the edge.
Rooms / stable keys: 8469 Above a Waterfall (exits west, down; text: the water runs in from the west and cascades over the rock ledge), 8470, 8471 (8471's instance). Earlier, done: MAPEDIT.74 already asked "8470/8471 not one west of 8469" and is marked done, so this is back (find what undid it: a later bake, a hand entry dropped, or the layout); also MAPEDIT.45, 75, 36, 52.
Expected result: 8469, 8470 and 8471 together on the west side of the valley, 8470 in 8471's instance if that is what keeps them together; the river runs in from the west through 8469 and falls over the ledge as one unbroken course (falls are the river dropping, FEAT.137 landmark falls as bake invariants), with the pool below it joining the river downstream.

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

Triage 2026-11-07 (map-edit coordinator): open work for the map-edit coordinator's batches.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): read, not edited. The hand lines of MAPEDIT.74 hold (8470 at 456,-52, 8469 at 457,-52, the pool 8467 at 457,-53, 8471 the instance space:tunnel-through-a-mountain fronted by 8470 south) and RV.1 runs through those cells; which "valley" the user means as west is not readable without the drawn land (the Deep Valley 8463 stands east at 458,-52; the river's gorge west). Left 2026-11-19: needs code and a picture-backed round: the river falling over the ledge as one course (FEAT.137 landmark falls) is code, and moving 8469/8470 west needs a preview picture of the valley first. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Yes, but 8469 is still somehow standing NORTH OF THE VALLEY. It has to be literally south, next to its room below it

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/pack-1119 gone (2026-12-01); back to the open pool.

## Status 2026-12-23

Checked in the baked data of today: it looks met. later words (MAPEDIT.1119, 12-01/02: move it one west of 8467) applied: 8469 (455.8,-52.9) on the row of 8467 (457,-52.9), no longer north of it. tests/test_specs_apply.py (hand line only); hand_edits_hold_smoke Owed: a picture after the next bake (none).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
