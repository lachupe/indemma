---
id: "FIX.2159"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "With Discovery on, no row of the window names an unfound way; found, the row is there"}
topic_plan: "self"
fast_check: "the smoke"
deep_check: "the smoke over all hidden ways of the map"
landed: "b896d1c7234b 2026-12-28"
landed_work: "e4b5771269a6"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1b3a1ecfb6bd", "verdict": "land", "check": ["dossier_hidden_ways_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-111.md", "landed": "b896d1c7234b 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2159 — The room details window names a hidden way up or down before it is found
## Goal and scope

Request: found by the review of FIX.2148, 2026-12-28.
Outcome: the room details window (RoomDossier, src/runtime/features/room_dossier.gd ways()) says nothing about a way the player has not found.
Constraints: ADR 0504.
Fact and owner: way.shut_floor's question, KnownWays.hidden_way

## Acceptance

- No row of the window (Way, Arrow, Road, Door, and the other sections) names or hints at an unfound hidden way; once found, the row is there.
- Every section of the dossier is read for the same leak, counted over the map's hidden ways, all six directions.

## Validation

A smoke over the hidden ways of the map with Discovery on, found and unfound.

## Decisions and evidence

- 2026-12-28: ways() asks BakedRooms.visible only for "Way up" and "Way down"; the window is opened from map_explorer.gd.

## Handoff / resume

Next action: red smoke, then ask KnownWays.
Blockers / unverified: none

## Independent review 2026-12-28 · e4a24a2b2902 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: e4a24a2b2902
- verdict: hold
- check: dossier_hidden_ways_smoke
- remaining: Placement and Props still name rooms behind hidden ways; the smoke must read every section
- source: storage/topics/bugfixing-1224b/review-independent-107.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 85b10b337868 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 85b10b337868
- verdict: land
- check: dossier_hidden_ways_smoke
- source: storage/topics/bugfixing-1224b/review-independent-108.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- answers: review 107: one filter for all sections, the smoke reads every section and both ends
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 85b10b337868 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 85b10b337868
- verdict: land
- check: dossier_hidden_ways_smoke
- source: storage/topics/bugfixing-1224b/review-independent-108.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: dossier_hidden_ways_smoke
- source: storage/topics/bugfixing-1224b/review-independent-111.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
