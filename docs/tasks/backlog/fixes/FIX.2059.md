---
id: "FIX.2059"
kind: "fix"
status: "done"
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
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2059 — A player is drawn as another race (Kwarin the Broadbeam, a dwarf, stands as an old man); each seen player keeps one model
## Goal and scope

Request (the user, in game, 2026-12-27): "Kwarin here is a player, has to be drawn according to the race of the player. Pick one model for each seen player and try to stick to it."
Outcome: a player is drawn with a body of their own race, and the same player gets the same body each time they are seen.

## Acceptance

- A player whose race is known (`Kwarin the Broadbeam`: a dwarf house) stands as that race, never as a man by default.
- The same player name gives the same model in every room and after a restart, unless their race becomes known later.
- With no known race the choice is still stable by name.

## Validation

A smoke of the choice of a player's body: house and race titles, stability by name. Fails before, passes after.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/4ffce54857a8ecd467d6eda164406590.webp`. The room line was "Kwarin the Broadbeam, wielding a woodsman's axe, is standing here."; an old man in a coat was drawn. The user's own character is a dwarf and a group mate said the user was drawn as a man on their side.

Session log, 2026-12-27 (Live session bugs): In the log: sent at 13:05:31 in Felak Uzbad Khuzdul; Kwarín the Broadbeam is named with his race words on every room display. Log: `<storage>/perf/live-1227-position/all-2026-12-27-125105.log` (both machines).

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

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
