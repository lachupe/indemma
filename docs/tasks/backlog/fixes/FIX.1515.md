---
id: "FIX.1515"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "In play during loading the strip stands under the status strip and covers no button or log line"}
topic_plan: "self"
fast_check: "tests/startup_in_game_smoke.gd"
deep_check: "tests/start_service_window_fit_smoke.gd"
landed: "7b5b5bfcce8b 2026-12-24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "a Sonnet worker led by the Bugfixing session, which wrote the last commits", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["startup_in_game_smoke"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "7b5b5bfcce8b 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1515 — In play the loading strip stands at the top centre, a slim line under the status strip
## Goal and scope

Request: the UX review of 2026-12-21 and the pictures of FIX.1399: in play the loading strip ("Settling · 80 % · you can move") lies over the
Escape and Flee buttons and touches the last tell. Asked "should the loading strip go at the top centre, just under the status strip, as a
slim line?", the user answered on 2026-12-22: "well, ok" (relayed by the session "Wrapping up", which put the question).

Outcome: while the character is in play the strip is a slim line at the top centre, right under the status strip, and covers no button and
no text of the log. Its words, percent, seconds and Details stay.
Taken as meant, not said by the user: only the form in play moves. Before a character is in, the line stays at the bottom edge, where the
user asked for it (FEAT.220, ADR 0227).
Constraints: ADR 0227 item 3 (its place in play over the action block is replaced by this answer; record that with the build), ui-style 8.7.

Fact and owner: LoadingPanel.place() and in_play() (src/runtime/hud/loading_panel.gd). No row today; local to the panel. It also reports its
band to the windows (WindowPlace.set_bottom_band()): at the top it takes no band at the bottom any more, and windows must not lie under it.

## Acceptance

- In play the strip stands under the status strip, centred, at 1920x1080 and 1280x720, over nothing that can be clicked or read.
- The fight bar, Escape, Flee, the quick buttons and the newest log lines are free from the first second in play.
- With the status strip hidden or longer than usual the strip still fits under the top edge and beside the minimap.
- Before play nothing moves.

## Validation

`tests/startup_in_game_smoke.gd`, `tests/start_service_window_fit_smoke.gd`; one picture in play during loading, for the user.

## Decisions and evidence

- Pictures of the fault: <storage>/topics/ux-review-1221/pictures/alt-1920x1080/bottom-bars-fight.png and alt-1280x720.
- `docs/current/ui-style.md` 8.7 describes today's place and changes with the build.

## Handoff / resume

Updated: 2026-12-22 (CET)
Commit: none
Implemented: nothing; the user was asked for the place only, and it is not built in this round
Next action: build in a later round

## Independent review 2026-12-23 · 642968fd0485 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 642968fd0485
- verdict: land
- check: startup_in_game_smoke
- source: <storage>/topics/bugfixing-1223/review-hud.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: startup_in_game_smoke
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
