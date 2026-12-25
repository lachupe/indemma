---
id: "BAKE.105"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.173"]
owner: "unassigned"
verification: {"measurement": "steps woken by a changed footprint, comment and look in data/props/imported_pieces.json in a normal bake, against all readers of the file before"}
topic_plan: "self"
fast_check: "tests/test_keyed_table.py"
deep_check: "Godot batch of the changed readers, next normal bake with an edited table"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
landed: "e98e9e220e4b 2026-12-23"
landed_work: "e98e9e220e4b"
review: {"reviewer": "Fresh reviewer of the laptop session (final branch)", "model": "opus", "day": "2026-12-22", "sha": "c33611c25b", "verdict": "land", "remaining": "by reading only; the merged branch's Python modules, rehearsal and bake follow", "source": "<storage>/bake-review-1221/checks/night/FINAL-REVIEW.md", "topic": {}, "recorded_by": "unregistered", "landed": "e98e9e220e4b 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.105 — One number in the prop rules wakes eleven bake steps: every reader is keyed by the whole file
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "does bake support jamming the fan-out? What I mean. Small change in the code. One door swings
in the other direction. [...] Code changes -> everyone after just says, OH all changed! and recalculated the whole bake." And 2026-12-17, in PERF.146: "we need a
kind of data adapter for the tables for every step, where they read the table. The adapter has to find the changes and produce a change set for this step".
Outcome: a change in `data/props/rules.json` wakes only the steps that read the changed part, and a woken step redoes only the rooms that hold the changed kind.
The adapter BAKE.117 made for `data/props/imported_pieces.json` (`bake/shared/keyed_table.py`) does the same for the prop rules.

Cause: every reader follows the file as one piece.
- Eight rows of `bake/folders.json` name it whole: props, rooms (3r), edges (3), layout_rooms (3l), way_land (6w), way_seat (8s), edge_land (6e), layout (8).
- The Godot steps 8t, 8f and 8g get it through `src/shared/map/prop_names.gd` (a preload), and nothing records which part they read.
- `keyed_table.TABLES` knows one table, with its rows under one key. The rules have three: `kinds` (206 kinds, 159 KB), `rules` (84 KB, a list with ids), `model_set`.
- A whole-file name in a row wins over the parts a run recorded. Three rows still name `imported_pieces.json` whole (layout_rooms, edge_land, layout), so there
  BAKE.117 has no effect yet. Same repair, same change.

Depends on: none. Related: BAKE.117 (the adapter), BAKE.168 (takes the file out of 8f's key altogether).
Constraints: ADR 0324 (what a step read is recorded by the runner), ADR 0355 (step records), ADR 0140 (workers do not bake); the same bytes in every file.

Fact and owner: the prop rules `data/props/rules.json`; no owner changes.

## Acceptance

- The change of 2026-12-19 (`footprint` of `stone_blocks` from 1.9 to 3.0) wakes none of 3, 3l, 3r, 6e, 6w, 8, 8s and props, which read no footprint.
  8t redoes only the rooms that hold the kind.
- A changed `_comment` (55 KB of the kinds) wakes nothing.
- A changed `place` of a kind still wakes the steps that read it. A read past the adapter is recorded as a read of the whole file, never missed.
- No row of `bake/folders.json` names a table whole that its step reads through the adapter.

## Validation

Fast: `tests/test_keyed_table.py`, with a case for a table of several keys and one for a row that names the file whole. Deeper:
`python3 -m bake.tools.part_wakes_proof` with the footprint change against the record of the next release.

## Decisions and evidence

- Measured in the step logs since 2026-12-14: 30 runs of eleven steps because of this file, 58.9 minutes. 8f 25.8 and 8t 11.2 of them, then 3 (6.7), 3r (3.5) and
  6w (3.3). Most moved nothing: 8f ran 730 s for 0 changed pieces on 2026-12-19. The file had about 20 commits in that week.
- What the readers need (read in the code): 3, 3l, 3r, 6e, 6w, 8 and 8s only the names of the kinds, their `place` and the rule `mural-desc`
  (`bake/room_rules/room_facts/world.py`, `overlay_check.py`, `presentation.py`); props all but the looks (`pieces`,
  `appearances`, `footprint`, `facets`); 8t the looks, `place` and `model_set`; the drawing of 8f none of it.
- Another way, not chosen: two files, one for the rules and one for the looks. Cheaper, but it narrows only this one table, and the user asked for the adapter.
- Notes: `<storage>/bake-review-1221/steps/props.md` sections 10 and 11, `steps/X2-orchestration.md`.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a fresh reader checks the record (ADR 0371), then build
Blockers / unverified: whether 8t can tell a room's kinds apart without a larger change was not looked at

## Also with this ticket: the hand layers' declared fields

FIX.1402 (unwatched layers) declares parts of hand layers as <file>#<part> with their fields typed by hand (bake_inputs.FIELD_PARTS, 8 entries, picked()), and a test compares them with what the readers ask for. When bake/shared/keyed_table.py learns documents with several sections (rules.json needs that anyway), the readers of those parts take the adapter too: it records exactly what was read, so the list, picked() and that test are deleted. Readers: side_hand.sea_cliffs(), side_city.town_edges(), plan_world.load_world(), desolation.record(), road_surfaces, cave_shell space and rooms, land_inputs.palette(), regions.land_of_room(). It changes files of steps 5 and 7, so it rides in a bake that wakes the land anyway.

## Independent review 2026-12-22 · c33611c25b · Fresh reviewer of the laptop session (final branch)

- reviewer: Fresh reviewer of the laptop session (final branch)
- model: opus
- day: 2026-12-22
- sha: c33611c25b
- verdict: land
- remaining: by reading only; the merged branch's Python modules, rehearsal and bake follow
- source: <storage>/bake-review-1221/checks/night/FINAL-REVIEW.md
- recorded_by: unregistered

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
