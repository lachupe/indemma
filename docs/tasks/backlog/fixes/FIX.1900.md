---
id: "FIX.1900"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Logs in 12356 lie on dry land"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "4c17cdca1aaa 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer a6bf2aa530808fbf3 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "4c17cdca1aaa", "verdict": "land", "check": ["props_smoke"], "source": "storage/bugfixing-ten-1227/review-1900.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "4c17cdca1aaa 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1900 — Logs drawn as props stand under the water in 12356: the log kind has no rule to lie on dry land
## Goal and scope

Outcome: a log a room names as lying there is drawn on dry land where the room has some, not under the water; seen in 12356.
Exclusion: no bake.

## Acceptance

- In 12356 the logs lie on dry land; a room with no dry land keeps what it has today, and the ticket says what that is.
- Logs the words put in the water stay there.

## Validation

props_smoke with a case for a log beside water

## Decisions and evidence

See Handoff.

2026-12-28. Room 12356's words: "A few fallen trees remain lodged near an eroding slope". The log kind had no rule for dry land, so its place at the north edge stood in the water.
Rule: a log whose words name a bank, shore, beach, ledge, slope or water's edge, and nothing in the water, lies where the game draws no water over its centre or rim (src/runtime/ground/water_quads.gd, the rule of the drawn sheet itself). A named side is kept where it has dry ground, else the nearest dry ground. Kinds and words: data/props/ashore.json. Logs the words put in the water stay there.
A room with no wholly dry place keeps today's place: 105840, its six logs unchanged. A "least wet" rule would need a threshold picked by hand.
Rooms whose words ask for it: 5538, 12356, 16577, 104337, 105839, 105840. Logs that move: both of 12356, one of 104337, both of 105839.
No bake. Not covered: a later reseat of props still does not ask about water. Review: storage/bugfixing-ten-1227/review-1900.md.

## Handoff / resume

Updated: 2026-12-28 CET
Commit: branch fix/bugfixing-ten-nobake-1228
Implemented: the log rule in src/runtime/rooms/prop_land.gd, the drawn water rule in src/runtime/ground/water_quads.gd, kinds and words in data/props/ashore.json
Validation: props_smoke and eight more green. Depth of the drawn water at each log, centre and rim: 12356, 104337, 105839 dry after (up to 1.27 before), 5538 and 16577 dry as before, 105840 unchanged and wet by decision (measured at cb4dded76d; later commits change no placement rule). All drawn water of the world equal to the old code; build time not slower (old and new in turn, best of 6: 1.61 s and 1.50 s). Logs: storage/bugfixing-ten-1227/.
Next action: land
Blockers / unverified: none

## Independent review 2026-12-28 · 4c17cdca1aaa · Opus reviewer a6bf2aa530808fbf3 (independent, read only)

- reviewer: Opus reviewer a6bf2aa530808fbf3 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 4c17cdca1aaa
- verdict: land
- check: props_smoke
- source: storage/bugfixing-ten-1227/review-1900.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
