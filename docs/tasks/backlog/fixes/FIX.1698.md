---
id: "FIX.1698"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit track"
verification: {"scenario": "No sky shows through the north wall of sentry house 93651 from user camera or inside looking north"}
topic_plan: "self"
fast_check: "wall piece gap check on 93651 north wall"
deep_check: "rented picture of 93651 looking north and user camera"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1697"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "3c50e5ac8308", "verdict": "hold", "check": ["test_side_kits.py"], "remaining": "The blue band is cured with FIX.1697. The two slots in wall.glb and wall-half.glb stay: the look is the user's decision.", "source": "storage/topics/bugfixing-1224b/review-independent-1697.md", "holders": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1698 — Sentry house 93651: sky shows through gaps in the north wall
## Goal and scope

Request: found by the review of FIX.1685's pictures, not a user report.
Outcome: in room 93651 (Inside a Small Stone Building) sky shows over the lower north wall and through one stone. Find out whether it is the same cause as FIX.1697 (short foot) or another (a wall piece that does not reach, or a missing piece); fix it.
Depends on: FIX.1685.
Constraints: no archway; hidden ways stay hidden.

Fact and owner: no new fact; owner to be found (wall pieces of the room kit).

## Acceptance

- No sky is seen through the north wall of 93651 from the user's camera and from inside looking north.

## Validation

One rented picture run of 93651 looking north and from the user's camera, opened and described; the ceiling checked.

## Decisions and evidence

Seen in the cure pictures of FIX.1685 only as read by the review; whether it exists on the base is not checked.

## Handoff / resume

Updated: 2026-12-25
Commit: none
Implemented: nothing yet
Validation: none
Next action: Take a picture of the base and the branch looking north, then trace the gap to its piece.
Blockers / unverified: cause unproved

## Independent review 2026-12-26 · 3c50e5ac8308 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 3c50e5ac8308
- verdict: hold
- check: test_side_kits.py
- remaining: The blue band is cured with FIX.1697. The two slots in wall.glb and wall-half.glb stay: the look is the user's decision.
- source: storage/topics/bugfixing-1224b/review-independent-1697.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
