---
id: "FIX.2059"
kind: "fix"
status: "needs-verification"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["4ffce54857a8ecd467d6eda164406590"]
verification: {"scenario": "a house-titled player is drawn with a body of that race, the same one by name in every room and after a restart"}
topic_plan: "self"
fast_check: "smoke of the player body choice: house and race titles, stability by name"
deep_check: "review of the diff and a look at a house-titled player in play"
implementers: ["Player bodies by race", "a8358f32-4336-57b9-99e6-a54794557bfe"]
landed: "438852bde23d 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "550abd0500", "verdict": "land", "check": ["player_bodies_smoke"], "source": "<storage>/reviews-1227/review-player-bodies.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "438852bde23d 2026-12-27"}
stage: "shots"
stage_note: "landed 2026-12-27; next: python3 tools/verify_tickets.py capture --queue, a verifier's verdicts, apply \u00b7 Missing to close: a review of what landed (it judged 550abd0500, the work is 438852bde23d); the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 a house-titled player is drawn with a body of that race, the same one by name in every room and after a restart"
---

# FIX.2059 — A player is drawn as another race (Kwadir the Broadbeam, a dwarf, stands as an old man); each seen player keeps one model
## Goal and scope

Request (the user, in game, 2026-12-27): "Kwadir here is a player, has to be drawn according to the race of the player. Pick one model for each seen player and try to stick to it."
Outcome: a player is drawn with a body of their own race, and the same player gets the same body each time they are seen.

## Acceptance

- A player whose race is known (`Kwadir the Broadbeam`: a dwarf house) stands as that race, never as a man by default.
- The same player name gives the same model in every room and after a restart, unless their race becomes known later.
- With no known race the choice is still stable by name.

## Validation

A smoke of the choice of a player's body: house and race titles, stability by name. Fails before, passes after.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/4ffce54857a8ecd467d6eda164406590.webp`. The room line was "Kwadir the Broadbeam, wielding a woodsman's axe, is standing here."; an old man in a coat was drawn. The user's own character is a dwarf and a group mate said the user was drawn as a man on their side.

Session log, 2026-12-27 (Live session bugs): In the log: sent at 13:05:31 in Felak Uzbad Khuzdul; Kwadír the Broadbeam is named with his race words on every room display. Log: `<storage>/perf/live-1227-position/all-2026-12-27-125105.log` (both machines).

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · 550abd0500 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 550abd0500
- verdict: land
- check: player_bodies_smoke
- source: <storage>/reviews-1227/review-player-bodies.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
