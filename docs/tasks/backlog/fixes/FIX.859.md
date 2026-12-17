---
id: "FIX.859"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
