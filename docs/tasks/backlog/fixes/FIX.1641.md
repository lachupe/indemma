---
id: "FIX.1641"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No black slit at 105603's opening"}
topic_plan: "self"
fast_check: "a test of the shell mesh's edges"
deep_check: "bake"
landed: "a07fda0a1914 2026-12-25"
landed_work: "d2efcd3de754"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "10db8eed05", "verdict": "land", "check": ["cave_formation_loose_smoke"], "remaining": "picture of 5614", "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "a07fda0a1914 2026-12-25", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1641 — Dark slits in the rock at the rim of a cave shell's way down (105603)

## Goal and scope

At eye height in 105603 a few small black slits show at the rim of the opening of the way down, between the shell's floor and the
lining. They are gaps in the baked shell (`bake/cave_shell/ways.py`), partly seen before FIX.859; that fix cuts the land that covered
the rest. Up to 24 shell rooms with such an opening may have them.

## Acceptance

- No black slit at the rim of the opening of 105603's way down, at eye height and from above.
- The rim is closed by the rule of the shell, for every room with such an opening.

## Validation

Capture rooms: 105603, 38167, 5614

Focused check: a test of the shell mesh: no open edge between floor and lining at an opening. Needs a bake.

## Decisions and evidence

Pictures: `storage/rented/results/fix-859-staircase-hole-b-1224-1224-120007-921484/pics/` (r105603-waydown, r105603-eyes). Review:
`storage/topics/bugfixing-1223/review-859.md`. The room list: `b6-859-findings.md` in the same folder.

## Judged 2026-12-25 by the session that ran the worker

Bugfixing read the diff and compared the pictures (storage/topics/bugfixing-1224b/1641-before-after.png): the black patches round the way down of 105603 were loose stones drawn in the shader's dark root tone. They now carry the cave rock's grain: pixel values at the patches rise from 1-6 to 7-36, the floor beside them is unchanged, and so is 38167's view. cave_formation_loose_smoke passes, red without the fix. Would land after the gate; an independent review is still missing. No bake.

## Independent review 2026-12-25 · 10db8eed05 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 10db8eed05
- verdict: land
- check: cave_formation_loose_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1641.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 10db8eed05 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 10db8eed05
- verdict: land
- check: cave_formation_loose_smoke
- remaining: picture of 5614
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
