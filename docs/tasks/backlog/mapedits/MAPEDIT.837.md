---
id: "MAPEDIT.837"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
landed: "0b5f16233bb8 2026-12-19"
asked_user: "2026-12-24 0b5f16233bb8 f70e54f602cc449f the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.837 — 16947 west: the mill, use the mill model on the border of its two entrance rooms

## Request

Request: the user, 2026-11-15: "16947, west of it is a mill and could use our mill model. It could also sit at the border of its two entrance rooms."
Rooms / stable keys: The mill west of 16947 (tools/entrance_report.py: door 16947:west) and its other entrance room.
Expected result: The mill model stands on the border of its two entrance rooms.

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

## Batch 834 (map-edit coordinator, 2026-11-16/17)

Edit: tools/place_by_hand/hand_20261116_ruined_mill.json: space:ruined-mill front 16946 east, the mill on the border of its two entrance rooms 16946 By an Old Mill and 16947 Dry Streambed, at (439.5,-173), model assets/nature/fantasytown/watermill.glb (the only watermill); 16947 west draws no piece. Doubtful: the kit's colours may be brighter than the muted look.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> Not a mill model is used. A great ruine entrance btw, but not a mill model And the ground is broken.

Capture rooms: 16947

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> a dark ruin-like block, no recognisable mill model; ground patchy

Look at: 16947 west side view low and close

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.837/16947-play-west.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.837/16947-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.837/16947-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/batch-834 gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.797 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): DeepSeek's 'no wheel' is wrong: the building west of the player is the watermill (stone base, timber upper storey, shingle roof) with its paddle wheel on its west wall, seen edge-on (16947-close left edge, 16947-play-west), and the ground around it reads as a smooth dirt pad (16947-close). But the only eye-height picture, 16947-side-west, is dark (mean 26) and pressed against the door, so the mill cannot be seen whole at eye height and the user's 'ground is broken' cannot be checked there; no picture shows where the border of 16946 and 16947 runs
Missing view: room 16947 at eye height facing west from the room's east half, lit, showing the whole mill with its wheel and the ground at its foot; also room 16946 facing east

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
