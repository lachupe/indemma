---
id: "MAPEDIT.1476"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1476 — Three bridge models short of 2.5 m clearance over the room below now that the roadway is measured (5549, 12156, 12637)

## Request

Request: follow-up of FEAT.672 (branch claude/feat-673-672-walkable-2c0312). A bridge model's walk height was the highest
vertex near its middle, about 0.3 m under the real roadway on the stone arch and the Last Bridge (people's feet sank into
the road). Now the roadway is measured (data/props/imported_pieces.json `walk`, tools/meshy_kit/bridge_walk.py) and those
models stand lower, nearer the room drawn below. The Laptop stabilization session, 2026-12-19: "The measured roadway is
the truth"; land FEAT.672 as is and fit these here.
Rooms / stable keys: 5549 The Last Bridge (opening_last_bridge) over 5774; 12156 Bridge over a Small Stream
(br1219_stone_arch, mume:5651772) over 12533; 12637 The Crumbled Bridge (br1219_ruined_stone, mume:6180989) over 12826.
Expected result: over each room below, nothing of the model within FIGURE_HALF of its middle comes lower than CLEARANCE
(2.5 m) over its floor (tests/bridge_deck_crowd_smoke.gd check_under, decided by Fable 2026-11-22).

Measured 2026-12-19 on the laptop (bridge_deck_crowd_smoke, check_under only):

| room | room below | main | FEAT.672 branch | rule |
|---|---|---|---|---|
| 5549 The Last Bridge | 5774 | clear | 2.46 m (0.94/0.55 from its middle) | 2.5 m |
| 12156 Bridge over a Small Stream | 12533 | 2.34 m | 2.05 m | 2.5 m |
| 12637 The Crumbled Bridge | 12826 | 1.66 m | 2.37 m | 2.5 m |

5549: its model_scale is the user's own fit (2026-11-22, "shorter and a little askew over the Mitheithel"); do not change it.
Prefer setting 5774 down by a hand statement (as MAPEDIT.1147 / HS.697 did); if that cannot be done, ask the user.
12156 and 12637: a refit in data/props/bridges.json (model_scale, model_yaw) or the room below set down; never a swap
(ADR 0332).

## Acceptance

- bridge_deck_crowd_smoke's check_under is clear for 5549, 12156 and 12637; the decks' ends still meet their banks.

## Validation

Capture rooms: 5549, 5774, 12156, 12533, 12637, 12826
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

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. deck minus floor below: 12156 4.0, 12637 3.5, 5549 4.4 (deck thickness not subtracted) Owed: a picture after the next bake (run tests/bridge_deck_crowd_smoke.gd (check_under) instead of a picture).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
