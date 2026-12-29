---
id: "FIX.1559"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "the floors solve on the landed inputs gives forest 17534-17538 at 31.85, room 96 at 28.80, river 266 at 31.75", "judgement": "a look after the next bake at the falls 265-266 and 266-267, the north bank 715, steps 96-95 and 96-97"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_shores"
deep_check: "the next bake's step 5 and a look at room 266 and its neighbours"
implementers: ["Bake", "d869c508-761f-535d-9205-e0d6efccbc04", "fixer agent a3f194ec"]
review: {"reviewer": "review agent ad986c13, solved it again on the real inputs", "model": "Opus", "day": "2026-12-23", "sha": "035a4d331c", "verdict": "land", "check": ["test_shores.py"], "source": "<storage>/bake-review-1221/checks/morning/REVIEW-NEXT-FINAL.md", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1559 — A river lifts the forest beside room 96 by almost 4 units: a bank must not raise land that a walked way places
## Goal and scope

Request: the study of why forest 17534-17538 and room 96 rise in the next group's land (2026-12-23): river 266 now shares a side with miniature room 17534 and its bank rule lifts a land room whose story floor the solve no longer uses.
Outcome: in the plane solve (bake/planes/room_planes.py, the bank loop) a land room whose space a walked way in places is not lifted by a river's bank; the river steps under it. The sea branch stays. Excluded: the hill face 542 to 539 and 7627-7628 (see the note).
Depends on: none
Constraints: ADR 0033 (rivers drop where they overflow, banks are not raised into aqueducts), FIX.295 (the river steps down), FIX.798 step 4 (a walked way in places its miniature).

Fact and owner: no new fact; the bank rule stays the plane solve's (bake/planes/room_planes.py).

## Acceptance

- The floors solve on the landed inputs gives forest 17534-17538 at 31.85, room 96 at 28.80, 95 and 97 at 25.79, river 266 at 31.75; 35 rooms move over 0.01 against the group without the cure (measured with the real code).
- tests.test_shores BankUnderAWalkedWay: a river beside an entered miniature steps under the land, which keeps its way in's height; the same land with no way in keeps its bank; the first fails without the cure.
- Steps 96-95 and 96-97 stand at 3.02 and 3.01, not 4.58; the way in cap 4.6 holds.

## Validation

tests/test_shores.py (BankUnderAWalkedWay), test_way_in_walk, test_miniature_levels, test_height_grid, test_set_in_sides. Follow-up: a look after the next bake (judgement), see Handoff.

## Decisions and evidence

Cause: with the new shared-side limit river 266 (36.0) shares a side with miniature room 17534, and the bank loop lifted it to 0.3 over the water, measured against its story floor (38.09, 2.09 over) which the solve no longer uses because a walked way places the miniature (`entered`, FIX.798 step 4). The way in 96 to 17534 (cap 4.6) then dragged 96 up and the walk caps 95 and 97. The land really solves 4.15 under the river. Cure: no bank for a land room whose space is in `entered` (land_room spaces only, never None); the river steps under it (ADR 0033). It drops 8 of 2963 bank rows.
Numbers (solver on landed inputs, new limit): forest 35.79 to 31.85, 96 31.22 to 28.80, 95 and 97 26.64 to 25.79, 266 35.66 to 31.75, falls 265-266 0.3 to 4.25 and 266-267 7.4 to 3.52; 35 rooms over 0.01, 14 over 0.3, 7 over 1.
A look after the bake must check: the two falls at 266 (4.25 then 3.52), its north bank 715 (36.30, about 4.5 over the water, no exit), steps 96-95 and 96-97 (3.02, 3.01).

## Handoff / resume

Updated: 2026-12-23
Commit: branch fix/bank-under-walked-way-1223
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the bank loop's exception, the test, one line in docs/current/bake-pipeline.md.
Validation: focused tests pass; the harness on the landed inputs gives the numbers above. No bake, no gate.
Next action: land, then look after the next bake.
Blockers / unverified: no bake and no picture: how the falls at 266 and its north bank 715 look; the steps after step 5 with the cure.

## Beside this ticket, not cured here

Hill face 542 to 539 presses the trail: 542 is held at 18.59, so 539 is pressed to 16.64 (story 25.42) and pulls 540, 97, 95 down; the landed steep 96 (3.06) comes from it; whether 542 or the face is wrong is not studied. 7627-7628 grows from 3.04 to 4.81 over the 4.6 cap under the new limit, and 7624-7625 from 2.44 to 3.56; both untouched by this cure.

## Independent review 2026-12-23 · 035a4d331c · review agent ad986c13, solved it again on the real inputs

- reviewer: review agent ad986c13, solved it again on the real inputs
- model: Opus
- day: 2026-12-23
- sha: 035a4d331c
- verdict: land
- check: test_shores.py
- source: <storage>/bake-review-1221/checks/morning/REVIEW-NEXT-FINAL.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Audit against git 2026-12-27

Checked against git: 94a54c8496 (fix/bank-under-walked-way-1223) is part of origin/main da3e28cd31, so the stage baking was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bake, who can pick it up again for what is left. Its last stage note was: package bake1223

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
