---
id: "FIX.2193"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "both rose rows of the garden stand free of the thicket"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "4febf7c23a23 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6c844bdb73fd", "verdict": "land", "check": ["side_fill_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-130.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "4febf7c23a23 2026-12-29"}
stage: "live"
stage_note: "Missing to close: a review of what landed (it judged 6c844bdb73fd, the work is 4febf7c23a23) \u00b7 planned: scenario \u00b7 both rose rows of the garden stand free of the thicket"
---

# FIX.2193 — Rose Garden 116170: the south row of roses is buried in the thicket on the garden's side

## Goal and scope

Found by the graphics session in the post-bake pictures of 0.5.1, 2026-12-28.
The garden has two rows of five wild roses (FEAT.736). The north row stands free. The south row stands inside the thicket that closes the garden's south side, and only a few blooms show. Room text: “There are rows of rose bushes, mostly grouped by colour.”
Outcome: both rows can be seen as rows. Keep the shared natural growth across cells (ADR 0498).
Capture rooms: 116170

## Acceptance

- Both rows read as rose rows from orbit 25 0.62 34, with grass around them.
- A room's planted pieces and a side's growth do not stand in one another, by a rule and not by moving these ten roses alone. Count other rooms with the same overlap first.

## Decisions and evidence

<storage>/trees794/eight/c_rose.jpg and post/garden_wide.jpg. FIX.2051 is confirmed by the same picture: grass between the rows, no crops across the fence.

## Independent review 2026-12-28 · 193ec101726b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 193ec101726b
- verdict: hold
- check: side_fill_smoke
- source: storage/topics/bugfixing-1224b/review-independent-127.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 6c844bdb73fd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6c844bdb73fd
- verdict: land
- check: side_fill_smoke
- source: storage/topics/bugfixing-1224b/review-independent-130.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
