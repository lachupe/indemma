---
id: "FIX.2148"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no built room shows a hidden way up before it is found"}
topic_plan: "self"
fast_check: "a smoke over all such rooms, red first"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "db18f0915337 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "3813465dd9e2", "verdict": "land", "check": ["ways_up_down_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-161.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "db18f0915337 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2148 — A hidden way up shows its stair or ladder, and the hole in the ceiling, before it is found
## Goal and scope

Request: found on 28 Dec while curing FIX.2147 (the same fault for ways down).
Outcome: a room whose way up is hidden and not found shows no stair, ladder or rope for it and a whole ceiling; both appear when it is found. By rule, for every built room, inside and outside.
Depends on: FIX.2147 (its KnownWays.hidden_down() and the `shut` mark on the anchor)
Constraints: ADR 0504 (hidden ways are never given away; a way whose own room's words describe it openly is shown); one owner decides whether a way is known.

Fact and owner: KnownWays, fact way.shut_floor from FIX.2147, widened to ways up.

## Acceptance

- No built room draws a stair, ladder, rope or arrow for a hidden way up that is not found; the count over the map is 0 (237 secret ways up, 214 of them from built rooms).
- The ceiling of such a room is whole; it opens when the way is found while the player stands in the room.
- Ways described openly by their room's words stay shown.
- Nothing keeps clear of the hidden place in a way the player can see: live props, figures, trees, hedges, bed stairs.
- Cave shells: cured here or named as FIX.2022's.

## Validation

A smoke over all such rooms, red first; pictures of three rooms (a house, a cave, one outdoors) unfound and found; the landing gate.

## Decisions and evidence

Read from the code by FIX.2147's worker: RoomCeiling (about lines 182 to 185) cuts without asking; up to 83 built indoor ceilings, an upper bound from the map; the stair or ladder is built because the hidden flag is only ever set for down. 28 of the rooms are outdoors, with a stair and no ceiling. Notes: storage/topics/bugfixing-1224b/2147-findings.md.

## Handoff / resume

Updated: 2026-12-28 (CET)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: red smoke
Blockers / unverified: none

## Independent review 2026-12-28 · 88af0e3e7158 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 88af0e3e7158
- verdict: land
- check: ways_up_down_smoke
- remaining: the bake (8t and after); a move sent through the navigator is not tested; pictures after the bake
- source: storage/topics/bugfixing-1224b/review-independent-104.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

Proposal, not built (review 104, worker's note of 28 Dec): DiscoveryController.note_live_visit learns a way only if it was walked or is not KnownWays.hidden_way, so a teleport or flee between two rooms joined by one hidden way no longer marks it found. Cost: a real step the matcher misses no longer finds it either.

## Decisions and evidence

29 Dec: the combined branch integration/bake-1229-1300 fails test_bake_runtime_separate (way.shut_floor decided in src/shared). Bugfixing decides: DiscoveryPolicy.way_hidden owns it, shared code asks through WayKnowledge.way_hidden, the bake records it as an ask of its own kind. Branch fix/2148-hidden-way-owner-1229.

## Independent review 2026-12-29 · 3813465dd9e2 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 3813465dd9e2
- verdict: land
- check: ways_up_down_smoke
- source: storage/topics/bugfixing-1224b/review-independent-161.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
