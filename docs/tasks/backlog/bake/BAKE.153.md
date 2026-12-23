---
id: "BAKE.153"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "seconds of each row of step 5 with nothing changed, one room moved, all code moved, against 470 s before, and every file of the land with the same bytes"}
topic_plan: "self"
fast_check: "tests of the touched modules, one at a time"
deep_check: "replay on a kept bake's inputs, rehearsal bake, next normal bake"
implementers: ["Bake workers (1708b84f)"]
review: {"reviewer": "fresh reviewer started by Bake session d869c508", "model": "Opus or Sonnet (report does not say which)", "day": "2026-12-23", "sha": "1fcabf728c", "verdict": "land", "check": ["test_heights_step.py"], "remaining": "LAND as row 5h only; rows 5p and 5j; findings 1 and 2; step 5 on real map", "source": "/home/aza/mume/storage/bake-review-1221/checks/morning/REVIEW-GROUP.md", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04"}
---

# BAKE.153 — The land step (5) is four makers in one run: the heights, the land between the rooms, the rooms' planes and the joins each become a step of their own
## Goal and scope

Request: the user, 2026-12-21: "May be I need to setup separate blocks? Separate outputs?" and "So, can the step take a change detection protected (cheaply) input, only recalculate what is required."
The user, 2026-12-09 (FEAT.586): "Every step is SINGLE, every step is RESUMABLE (...) This is a MUST". On 2026-12-22 the user gave the bake to the Bake session: "Take over, decide what you do."
No new decision: ADR 0458 (one step, one folder, hand-over through the store) applied to the one step that still holds four.

Step 5 is one process that runs seven stages over one object of 53 fields. A kept result inside it can only say "every file this process has read so far, and all code it ran", so it falls when any of them moves:

| Part of step 5 | Seconds when all is read back | What throws it away today |
|---|---|---|
| Heights: read, fit, solve, coarse land, with two trial passes before the real one | 24 | one byte in any of 958 files, among them the murals and 556 reading files, or in one of 115 code files, among them six of the sockets. 25 of the last 37 runs solved everything anew, 105 to 190 s, and the heights came out equal in at least 9 |
| The land between the rooms: stamp, surface, water, files | 72 | 102 code files as one set, socket and house code among them |
| The rooms' planes and their tiles | 149 | 108 code files as one set |
| The joins after the tiles | about 110 | six sets of 102 to 164 code files |

A side kit turned (bake1217n): step 5 ran 364 s, step 7 328 s, for one new piece, whose only news was a folder's name.

Outcome: four rows in `RELEASE_STEPS`, each its own process with its own `in/`, `out/`, log and record, so the runner's own rule (rule 2.1: what a step really opened and ran) decides what wakes. A row whose inputs did not move costs nothing.

| Row | Makes | Hands on, through the store |
|---|---|---|
| `5h` | the height of every room, and the coarse land (three passes inside) | a room's height with its landform and story rows, one piece a room; the coarse grids by block |
| `5` | the land between the rooms: stamp, surface, water | the land in blocks, plates and corridors by room and way, the water by reach |
| `5p` | what a side is, the rooms' planes, the tiles | the laid tiles by block (BAKE.108), planes and side kinds by room |
| `5j` | the passes after the tiles, and the finished files of the land | the files of the world that step 5 writes today, each written here once |

The cuts exist already as tools: the snapshot after the stage `land`, `planes_faces_stage.in_a_process()`, and the join case (`write_join_case()`). What they hand over is a pickle of everything. The new hand-over is values by name.

Order: BAKE.102 first (the land is laid once). Then `5h`, because most bakes pay for it. Then `5p` and `5j`, with BAKE.108 and BAKE.164 inside them.

Not in scope: another way to solve the heights (one solve of the whole map without windows moves 182 rooms by 1/1024 and needs a word), fewer passes (needs a look), BAKE.108's laying of the tiles, BAKE.164's passes by tile.

Fact and owner: none changes. A file of the world keeps one writer (rule 1.3); where two rows change one grid today, the first hands it on as pieces and the last writes the file.

## Acceptance

- Each row runs alone and goes on alone after a stop (`python3 -m bake.step_folders try TAG`), and names only kinds and files it opens (`python3 -m bake.tools.step_contract TAG --run=FOLDER`).
- Every file of the land keeps its bytes, shown on the inputs of a kept bake.
- A changed byte in a file that no height uses (`data/props/murals.json`) runs no height window, and a changed socket script that the heights do not call runs no `5h`. A test on a made-up map holds both.
- No hand-over holds a command line, a folder, a clock or a list of files (rule 2.5).
- The seconds of each row with nothing changed, with one room moved and with all code moved stand here.

## Validation

Fast: the tests of `bake/land`, `bake/surface`, `bake/planes`, `tests/test_bake_recipe.py`, `tests/test_step_folders.py`, `tests/test_bake_rules_page.py`, one module at a time. Deeper: a replay on the inputs of a kept bake, byte for byte; the rehearsal bake; the next normal bake.

## Decisions and evidence

- `<storage>/bake-review-1221/steps/5a-story-solve.md`, `5b-surface.md`, `5c-planes.md`, `5d-joins.md`, `5e-houses-sides-outputs.md`: what each part reads, writes and costs, with the lines.
- ADR 0458 (steps), ADR 0459 (code that ran), ADR 0523 (the land is laid once), ADR 0525 (kept results), `docs/contracts/bake-rules.md` parts 1 to 4.

## Handoff / resume

Updated: 2026-12-22 06:58 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: first BAKE.156 (a height window hangs on its problem only) and BAKE.102 (the land laid once); then the order for the row `5h` is written on their state, because both change what it cuts
Blockers / unverified: BAKE.102

## Independent review 2026-12-23 · 1fcabf728c · fresh reviewer started by Bake session d869c508

- reviewer: fresh reviewer started by Bake session d869c508
- model: Opus or Sonnet (report does not say which)
- day: 2026-12-23
- sha: 1fcabf728c
- verdict: land
- check: test_heights_step.py
- remaining: LAND as row 5h only; rows 5p and 5j; findings 1 and 2; step 5 on real map
- source: /home/aza/mume/storage/bake-review-1221/checks/morning/REVIEW-GROUP.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Review notes 2026-12-23 (REVIEW-GROUP.md)

Independent review at 1fcabf728c: LAND as row 5h only (recorded), check test_heights_step.py. Open: rows 5p and 5j; finding 1 (5h names people, layout_stair, room that nothing it calls reads; 5 names area_mask, terrain_fact, terrain_fact_area, relief read only by 5h's code); finding 2 (no test on a made-up map that a moved mural wakes no height window; tests/test_heights_step.py:196-212 checks only sources); step 5 on the real map from 5h's pieces; seconds in the ticket. Source: checks/morning/REVIEW-GROUP.md.
