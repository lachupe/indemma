---
id: "FIX.859"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing", "worker FIX.859"]
landed: "a4b8f7e515bd 2026-12-24"
landed_work: "a4b8f7e515bd"
review: {"reviewer": "fresh reviewer of the staircase hole", "model": "opus", "day": "2026-12-24", "sha": "3412b878cded", "verdict": "land", "check": ["land_holes_smoke"], "source": "<storage>/topics/bugfixing-1223/review-859.md, second look", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "a4b8f7e515bd 2026-12-24"}
requests: []
dropped_requests: ["FIX.795"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.859 — Natural Staircase 105603: the cavern below shows through a wide gap in the floor, its stair to 105602 not drawn from above
## Goal and scope

Found in the FIX.795 ways trial (2026-12-03, storage caves/fix795-trial5: retake shell-stairs-down, probe 105603-way-down and -orbit-close).
105603 Natural Staircase ("natural, dust-covered steps ... between the cavern below and a narrow opening in the ceiling") stands right
over 105602 Underground Camp Site (both ways at [2.4, 4.2], stairs, shell, 105603's down `shell_linked`). From 105603:
- a wide flat olive area, much wider than the stair's 3.7 x 2.4 opening, shows the cavern below; the camp's ring of flat stones lies on it
  and reads as floating rubble;
- no stair is seen going down into it, only the two arrows. The stair is 105602's (the linked column), and nothing of it is drawn from the
  upper room. This is the user's "No connection between up and down" (FIX.795) for a stacked pair: B2 step 2, the pair drawn as one
  object, or the upper end drawing the top of the flight, as a side passage's landing does.
- Open question: whether the wide gap is the shell's hollow of 105602 reaching past 105603's floor (a ledge over a cavern: the words
  allow it) or a cut that is too big. The shell's cut and 105603's floor plate are to be measured first.

Fact and owner: way.vertical (bake/steps/bake_ways.gd) for the pair; the cave shell's floor and cut (bake/cave_shell) for the gap.

## Acceptance

- From 105603 the way down reads as a stair going down into the cavern: its top steps are drawn at the opening.
- No floor gap wider than the way's opening, unless the room's own words make it a ledge over the cavern below, and then with an edge.

## Validation

`#cam way down` views (FEAT.499) of 105603 and 105602 on a trial bake.

Named checks: a new test: test_stacked_way_down_drawn.py (to be written by the fix: a way down between stacked rooms draws the top steps at the upper room's opening, and no floor gap is wider than the opening).

## Capture

Capture rooms: 105603, 105602
Look from above at the way down from 105603 into the cavern.
## State 2026-12-17 (old bugs batch 17): needs a picture of today's main

The pair's records changed since the 12-03 trial: today's bake (ways.json.gz, 2026-12-17) has 105603 down and 105602 up as one shell
pair at [2.4, 4.2] (`branch` shell, `shell_cut`, `shell_linked`, the down end `column` 105602), stairs 1.8 x 3.4 with an opening of
3.7 x 2.4 (opening_off [-2.0, -1.2, 1.7, 1.2]); FIX.795's later slices (the mouth, one height per pair) landed. Whether the wide gap and
the missing top of the flight remain cannot be read from the records. Views of today's main wanted: `#cam way down` in 105603 Natural
Staircase, an orbit close over 105603's way down (the 12-03 probes 105603-way-down and -orbit-close), and `#cam way up` in 105602
Underground Camp Site. Then: a gap wider than the opening, or no steps drawn at the top, keeps this open (measure the shell's cut against
105603's floor plate first, as the record says).

## Note 2026-12-24

Pictures of main 4dcbcb31f4 looked at 2026-12-24 (storage/rented/results/pictures-bugfixing-c-1224-1224-031912-526599/pics/r105603-way-down.png, r105603-close.png, r105602-way-up.png). STILL THERE: beside the arrow down the floor of 105603 has a round hole wider than a stair, no top step in it, and through it flat green ground shows instead of the cavern. From 105602 the steps climb towards the opening, and black shows beyond it. Where the green comes from is not measured. Next: measure the shell's cut against the floor plate, find which surface is green, and draw the top steps at the upper opening. It touches the bake.

## Independent review 2026-12-24 · 3412b878cded · fresh reviewer of the staircase hole

- reviewer: fresh reviewer of the staircase hole
- model: opus
- day: 2026-12-24
- sha: 3412b878cded
- verdict: land
- check: land_holes_smoke
- source: <storage>/topics/bugfixing-1223/review-859.md, second look
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Request link 2026-12-24

FIX.795 is only quoted as the trial in which this was found; the hole over the staircase is this ticket's own find (requests none. dropped FIX.795, which held requests of its own that are not settled there)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
