---
id: "FIX.2504"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_cave_shell_corners.py: no fold at the two ends"}
topic_plan: "self"
fast_check: "test_cave_shell_corners.py"
deep_check: "landing gate"
track: "Bugfixing"
landed: "062809018df4 2027-01-01"
landed_work: "6a35a76aabbb"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of reviews 392-407", "model": "Fable 5.2", "day": "2027-01-01", "sha": "5d0854601c", "verdict": "land", "check": ["test_cave_brows.py"], "remaining": "Review 401: views after the bake and the cave shell step's seconds are owed.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "062809018df4 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2504 — Cave walls: two wall ends fold at the brows of the troll caves (storeys -3 and -1)
## Goal and scope

Request: found 2027-01-01 in the survey of all cave storeys for FEAT.931 (see the note below).
Outcome: two wall ends that meet under a brow join without a fold.

## Acceptance

- The two wall ends no longer fold over themselves, and no new fold stands anywhere on the map.
- No wall that was closed before opens.

## Validation

Test: test_cave_shell_corners.py; after the bake a picture of one of the two places.

## Decisions and evidence

In work on fix/cave-folds-0101.

## Handoff / resume

Updated: 2027-01-01 (CET)
Next action: review, then the next bake

## Note 2027-01-01

Found 2027-01-01 during the survey of all cave storeys for FEAT.931: in space:the-troll-caves, storeys -3 and -1, one wall end at a brow folds over itself. It is there on main too, so not from the new ceilings. Low.

## Independent review 2027-01-01 · 5d0854601c · independent reviewer of reviews 392-407

- reviewer: independent reviewer of reviews 392-407
- model: Fable 5.2
- day: 2027-01-01
- sha: 5d0854601c
- verdict: land
- check: test_cave_brows.py
- remaining: Review 401: views after the bake and the cave shell step's seconds are owed.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
