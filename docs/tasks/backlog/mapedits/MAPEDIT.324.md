---
id: "MAPEDIT.324"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.324 — Chieftain's lodge (13764): an instance, not a miniature; bridge over a stream; earth drips into the rooms

## Request

Request: The user, 2026-11-04: "This whole miniature may be an instance instead. Its too big for one room. Also there is a bridge with the stream below it. In chieftains rooms the earth drips in the room as well. So it does not work well even on main."
Rooms / stable keys: space:chieftain-s-lodge: 13764 (held), 13763 (built).
Expected result: The lodge becomes an instance (its own space, entered through its door) instead of a miniature in one room; the bridge stands over its stream; no land shows through the lodge's floor or walls. Was FIX.366 cause A (13764 -0.47).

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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the Dunland village miniature space:a-space-in-dunland-1 (eight rooms with the Chieftain's Lodge 13763, Secret Cache 13764 and the Wooden Bridge 13767) is drawn as an instance (display instance), so no land shows through the lodge. Spec tools/place_by_hand/hand_20261119_dunland_lodge.json (applied --force over the arrows batch's display; members unchanged). Undo: drop the entry, apply again, and put the arrows entry's display miniature back. Left 2026-11-19: needs code: the bridge standing over its stream inside an instance needs the instance's own water (FEAT.231). Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Both rooms are still a miniature

Capture rooms: 13764

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the lodge now stands as an instance (own space in fog) with a wooden bridge over a narrow blue stream, so 'still a miniature' looks fixed; but the room is an open, roofless stone box beside a pumpkin patch and no earth dripping into the rooms can be seen.

Look at: room 13764 and its neighbour from inside: the dripping earth, and whether the lodge reads as a lodge rather than an open stone pen

Pictures:

## Status 2026-12-23

Checked in the baked data of today: it looks met. space:a-space-in-dunland-1 is display instance, rooms at full 1x1, front 13696 west; inner rules miniature turned down after the rejection (FIX.593). tests/local_spaces_smoke.gd. Bridge stream seen by the 12-01 verifier, not re-checked. Owed: a picture after the next bake (picture 13764 from inside).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
