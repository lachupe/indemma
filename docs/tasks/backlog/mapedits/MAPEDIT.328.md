---
id: "MAPEDIT.328"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.328 — Hobbiton docks (114593): the pier stands dry, 0.7-1.1 over the water, the river bed a cell away

## Request

Request: The user, 2026-11-04: "Pier is dry" (Docks on the Bank of the Water, Hobbiton). Evidence: ../storage/borders-p1/triage-look-1.md (2026-11-04, the user's look at bake 3 of feat/borders-p1; land identical to main, so pre-existing).
Rooms / stable keys: 114593 Docks on the Bank of the Water (floor 0.87); water reaches 127 (level 0.14), 128 (-0.25); the river bed one cell north-east.
Expected result: The pier reaches into the water (the water at its end, the land not between); find whether the river or the pier is misplaced; a rule if it is the reading's pier placement.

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
Outcome 2026-11-07 (batch e3-shire, branch mapedit/1107-e3-shire): the pier is lowered to the water by a height statement HS.640 (data/overlays/heights_hand.json, kind at, room 114593, floor 0.5; was 1.76 in the bake of 2026-11-07, 0.87 at the user's look, with the river's water about 0.14 at its end): it then stands about 0.35 over the water and the planks reach into it; the road east (2433, 1.77) stays 1.3 above, a gangway down. Neither the river nor the pier is misplaced: 114593 (161,-76) and The Water 2465 (161,-75) are neighbours in the layout; the cause is the pier standing at the road's level with the bank between. Not seen: a height statement shows only after the next bake; at that bake check heights.json hand_floors/unmet for 114593 and the pier's way east (steep path), and raise or drop HS.640 if the gangway is too steep. Undo: drop HS.640 and bake again. Visual acceptance: pending.
Outcome 2026-11-07 round 2 (batch e3-shire, branch mapedit/1107-e3-shire; replaces the line above, whose 0.5 was wrong): the water beside the pier, 2465, is reach 129 at level 1.2227 in the bake of 2026-11-07 (the 0.14 was an older reach id), so HS.640 = 0.5 would have sunk the pier 0.7 under it; HS.640 is now 1.5234 (water + the dock rule's 0.3, float16 up: the planks 0.3 over the water, 0.24 under the road 2433, a short gangway). Cause: 114593 is a room of the hand miniature space:road-to-the-hill, so it is `realised` and water_bake's dock rule skips it (not in water.json docks): FIX.388 (a dock in a realised hand space escapes the dock rule). Left: the water reaching under the pier and the bank between (FIX.388, needs a bake); HS.640 may be ignored for a realised room (check heights.json hand_floors at the bake). Undo: drop HS.640. Visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.388 covers it; this place is in its note of 2026-12-21.

## Outcome 2026-12-24: met

Its cause was FIX.388, whose fix is on main (package nb1233 or before, checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
