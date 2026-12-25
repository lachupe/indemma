---
id: "MAPEDIT.322"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.322 — 8555 Mountain Stream is a small L-shaped pond with a hut: make it a stream in a rocky gorge, no hut

## Request

Request: 8555 renders as its own small place, an L-shaped pond with a snowy-roofed hut in it, while MUME says: "floating in the middle of the mountain stream... big rocky walls on both sides... it is impossible to enter on any shore". Read the room text first.
Rooms / stable keys: 8555 Mountain Stream, 8556 Gap in the Mountain
Expected result: A stream in a rocky gorge (rock walls both sides, no shore), without the hut; the stream joins RV.5's course (data/overlays/rivers_hand.json) above and below.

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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_mountain_stream.json: the rules' miniature of the seven stream rooms (8552-8558) at A Creaking Bridge 8537 is rejected, so they stand in the world at their MMapper cells, where the hand stream RV.5 already runs from 8555 to 8556; the hut is only its own room 8558 by the landing. Known: the way down from the bridge 8537 to Mountain River 8552 is 8 cells long (an arrow; nothing nearer is free). Found refresh needed. Undo: drop the spec's line and apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user, in game at 8555 Mountain Stream after pack-1119 landed (picture
`keep/finds/user-pictures/2026-11-20-mountain-stream-8555-broken.webp`, beside the repo): "Ticket 322. I even provided a
screenshot. Everything here is broken. Including north-south connection in 8555".

What the picture shows: the snowy-roofed hut box still stands by the water; the room is a small dark pond in a pit with
plank/stone wall pieces (gate-like side pieces) on its sides, not a stream between rock walls; the panel says
"Drawn: stream · overhang", "Missing: water south"; the stream does not run on through 8555 (north to south), so the
water ends in a pond. The pack's edit (rejecting the miniature at 8537) did not reach the look the request asks for:
a stream in a rocky gorge, rock walls on both sides, no shore, no hut, joined to RV.5 above and below.

Outcome 2026-11-20 (branch mapedit/322-stream, e32dc1cef): what drew each wrong thing and the fix, all reversible, evidence
naming MAPEDIT.322. (1) The north-south break: 8554's floor came out of the height solve at 110.4, 10 over 8553 and 16
over 8555 (94.4), so 8554 was a pond held up in a pit with a 16-unit fall south ("Missing: water south"). HS.692-694
(heights_hand.json, `at`) state 8553 99, 8554 97.5, 8555 96; the stream now falls gently 8552 100.1 -> 99 -> 97.5 -> 96
-> RV.5 (a short cascade in the gap) -> 8556 93.1. (2) The hut: An Old Mountain Hut 8558 (one INDOORS room) stood in
the world at (455,-38), inside the stream's bend, its roofed box over the water. Spec hand-20261119-mountain-stream now
makes it an instance entered east from A Landing 8557, the hut drawn small in the landing's east half (portal at
454.25,-38, 0.5 cell). (3) The plank/stone side pieces: 8554 west was a built wall (side table water/built, the hut
beside it); 8556 south/west were banks. Hand side line mapedit-322-mountain-stream-gorge (sides_hand.json) makes every
closed side of 8552-8556 rock. Undo: drop HS.692-694, the spec's space:an-old-mountain-hut line (apply again) and the
side line. Pictures (preview bake, off screen): before `storage/mapedit-322/before/` (8555/8554/8556/8553, play, wide,
eyes0, eyes180), after `storage/mapedit-322/try1/` (8555/8554/8556/8557): one level stream between rock walls from 8553
round the bend to 8555 and on through the gap to 8556, no hut over the water, the hut by the landing. Left: a pale ledge
about 6 up on 8555's south wall with a small log prop on it (props layer); the long way up from 8554's north towards
the bridge 8537 is drawn as a pale path in the rock (the pack's known 8-cell way). Gate: quick_gate PASSED, props layer
waits for the package's bake (props_bake). Found refresh needed (a new hand space). Visual acceptance: pending.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> No hut over the water and rock walls on the sides now, but 8555 still reads as a flat L-shaped pool in a pit: the pale flat ledge with the log is still on the south side, square-cut grey wall blocks show at the water's edge (down view), and a brown wood-grain rock block stands at the north-west.

Look at: 8555-close, 8555-down: the south ledge and the water's edges

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.322/8555-play-north.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.322/8555-play-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.322/8555-side-north.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.322/8555-side-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.322/8555-up.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.322/8555-down.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.322/8555-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.322/8555-close.png

## fix/bumps-2 2026-11-22 (after the verifier's fail on ef78fe98e)

Looked (fix/bumps-2, pictures shots-ef78 8555-close/-down): the water runs from 8554 round the bend through 8555 and on west into RV.5 (water.json reaches 263-265 at 99/97.5/96), so the L shape is the bend itself; the square-cut blocks are the rock faces of 8555's closed east and south sides (canyon_walls es, side facts up 6), cut on the cell line; the pale ledge with the log is the props layer's (named Left in the 11-20 outcome). Not changed here: needs this ticket's owner (mapedit/322-stream) for the side faces and the props.

Capture rooms: 8555

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Snowy hut box still visible beside the water; 8555 reads as a pond with a pit, panel still lists missing stream/water west

Look at: 8555 side north and overview

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.322/8555-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.322/8555-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.322/8555-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/322-stream gone (2026-12-01); back to the open pool.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. rock on 8555 south/east; water 70.75 vs 8556 70.25; the hut is now the instance door at 8557 (453.25,-44) after MAPEDIT.1309/1312 Owed: a picture after the next bake (look: m322:8555:orbit:0:0.7:60).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
