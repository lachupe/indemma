---
id: "MAPEDIT.842"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.842 — 108027 west: a hollow oak trunk lying on the ground, its open ends in two rooms

## Request

Request: the user, 2026-11-16: "108027 is a speacial case - this is a hollow trunk and we need a model of hollow trunk lying on the ground and its opened ends in two rooms this and 3w one to the east"
Rooms / stable keys: 108027 (By a Huge, Fallen Oak Trunk), 109119 (A Narrow Trunk, space:an-oaken-trunk) and the room at the trunk's other end (the user: 3 west, east end).
Expected result: A model of a huge hollow fallen trunk lies on the ground with one open end in 108027 and the other in the room at its far end; no cave mouth. Needs a model request (data/things, the model request file): special-objects session.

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

## Batch 834 (map-edit coordinator, 2026-11-16)

Not fixed in this batch: it needs a model that does not exist. Checked first (2026-11-16): the tree-trunk hull is a living
standing trunk, the fallen-trunk prop is solid and 4-10 m long, nothing in keep/meshy or the kits is a hollow fallen oak.
Model request row `building:hollow-oak-trunk-fallen-span` added to docs/model-requests.md (P2, requested; the paid step is
the user's). The trunk's ends: 108027 By a Huge, Fallen Oak Trunk (east, root end) and 109115 Sloping Ground before the Abyss
(3 cells west); 109119 and 109118 are the rooms inside it. Before the model can stand, the layout must put the two ends on
one row 3 cells apart: 108027 stands in the hand miniature space:a-space-in-the-old-forest-road-2 at (555.19,-80.25), 109115 at
(553,-79). Next: the model (model session), then a hand spec for both (one place for the trunk, ends on one row).

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/batch-834 gone (2026-12-01); back to the open pool.

## Model plan (2026-12-11)

- Thing: `building:hollow-oak-trunk-fallen-span (installed, piece icons_hollow_oak_trunk_fallen_span, 36 m, unplaced)`
- Classification: READY
- Place: map rooms 108027 By a Huge Fallen Oak Trunk and 109115 three cells west, with 109119 A Narrow Trunk (the Old Forest)
- Culture: neutral (the Old Forest, an ancient oak)
- Tone: ancient, huge, wet, dark, quiet
- Existing models checked: request list row building:hollow-oak-trunk-fallen-span (installed, not placed: the layout must first put its two end rooms on one row)
- Verdict: READY: the model exists; the ticket becomes the layout job that lines the end rooms up, then place it.
- Plan: place the existing model named above (place-assets); no row on the request list, no new picture, no Meshy.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. now trunk_outside icons_hollow_oak_trunk_fallen_span (32 m) over 109118/109119 (FEAT.657); 108027 and 109115 carry a log prop toward it; end rooms sit in other frames/places (109115 world, 108027 miniature), so a join is not proven; guard tests/test_cave_shell_trunk.py (reading only) Owed: a picture after the next bake (look: oak:108027:orbit:270:0.7:60 and oak-w:109115:side:east; FEAT.657 owns what is missing).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
