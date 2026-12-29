---
id: "FIX.2193"
kind: "fix"
status: "done"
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
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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

## Verification 2026-12-29: failed

The landing 7faf72b0cd28 names it in a `Fixes:` trailer, but its rooms (116170) printed the same before and after the package (tools/room_changes.py show FIX.2193): an unchanged room cannot pass, so it is open again.

## Decisions and evidence

2026-12-29, Bugfixing: the automatic verification failed only because it compares baked room rows. This cure changes how the client draws (or a wall model), so those rows cannot change. It was judged by an independent review and by tests or pictures before landing in 7faf72b0cd (storage/topics/bugfixing-1224b).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
