---
id: "FIX.2510"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_cave_shell_corners.py: no bare strip at the wall foot"}
topic_plan: "self"
fast_check: "test_cave_shell_corners.py"
deep_check: "landing gate"
track: "Bugfixing"
landed: "6a35a76aabbb 2027-01-01"
landed_work: "6a35a76aabbb"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of reviews 392-407", "model": "Fable 5.2", "day": "2027-01-01", "sha": "5d0854601c", "verdict": "land", "check": ["test_cave_shell_corners.py"], "remaining": "Review 401: views after the bake (built sides in caves) are owed; the changed look is the user's to see.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "6a35a76aabbb 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2510 — A thin strip of flat cave land shows at the wall foot where a cave meets a cut-out room (5110 north and east)
## Goal and scope

Request: seen 2027-01-01 by Bugfixing in the pictures of 5110.
Outcome: the wall foot between a cave and a cut-out room shows no bare strip of flat land.

## Acceptance

- 5110 north and east show the floor up to the wall foot, no strip.
- The number of such strips on the whole map before and after is named here.

## Validation

Test: test_cave_shell_corners.py; after the bake a picture of 5110 north and east.

## Decisions and evidence

In work on fix/cave-folds-0101.

## Handoff / resume

Updated: 2027-01-01 (CET)
Next action: review, then the next bake

## Validation

Capture rooms: 5110

## Independent review 2027-01-01 · 5d0854601c · independent reviewer of reviews 392-407

- reviewer: independent reviewer of reviews 392-407
- model: Fable 5.2
- day: 2027-01-01
- sha: 5d0854601c
- verdict: land
- check: test_cave_shell_corners.py
- remaining: Review 401: views after the bake (built sides in caves) are owed; the changed look is the user's to see.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
