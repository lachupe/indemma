---
id: "FEAT.826"
kind: "feature"
status: "done"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "unassigned"
requests: ["eec032499407429dd674c6ab39065688"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "ticket smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Clock and places", "Clock card", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "db76000026b1 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "5978a0df9f56", "verdict": "land", "check": ["map_clock_smoke"], "source": "<storage>/reviews-1227/review-map-clock.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "db76000026b1 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.826 — The game clock and moon stand beside the minimap, with a card on click: day and night times, months, moon phase
## Goal and scope

Request (the user, in game, 2026-12-27): "the time and clock should be a bit out of the minimap, i guess. I cannot click on it or get a tooltip, map is behind and activates. I want info when i click on it - day and night times (mume helpfile, or table for months), moon phase"
Outcome: the clock stands clear of the map, takes the mouse itself and opens a small card.

## Acceptance

- The clock and moon stand outside the minimap's map area; hover gives a tooltip; a click opens the card and never reaches the map.
- The card says the date and hour, dawn and dusk of this month, the table of all months, the moon's phase and when it rises, as far as the client knows them.

## Validation

A smoke for the place, the click and the card.

## Decisions and evidence

No picture was sent. Owner: src/runtime/hud/map_clock.gd. The user decided on 2026-12-27 that time and moon stay with the minimap (FEAT.801).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · 5978a0df9f56 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 5978a0df9f56
- verdict: land
- check: map_clock_smoke
- source: <storage>/reviews-1227/review-map-clock.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
