---
id: "FIX.2118"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ten map edits 1227"
verification: {"test": "status_line_smoke, stat_peek_smoke: two lines one over the other; the numbers in the Stat reply"}
topic_plan: "self"
fast_check: "tests/status_line_smoke.gd"
deep_check: "tests/bottom_bars_smoke.gd"
stage: "in-progress"
branch: "fix/xp-tp-lines-1227"
worktree: "mume3d-xp-tp-lines-1227"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-xp-tp-lines-1227", "branch": "fix/xp-tp-lines-1227", "started": "2026-12-27T20:49:29Z"}
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
review: {"reviewer": "independent Sonnet review", "model": "claude-sonnet-5-5", "day": "2026-12-27", "sha": "e077a3ee49", "verdict": "land", "check": ["status_line_smoke", "bottom_bars_smoke", "stat_peek_smoke"], "source": "<storage>/mapedits-1227/ten/review-3.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
---

# FIX.2118 — XP and TP stand as two lines one over the other in the status corner, without numbers
## Goal and scope

Request: the user, 2026-12-27: "Did we update the xp and tps panels in stat panel? draw two lines over over the other, no numbers. numbers show up when stat is pressed", and earlier the same day (FEAT.812): "I did not like the xp and tps lines being in one line btw"
Outcome: the XP line stands over the TP line, both the row's full width, with no numbers on them. The rest of FEAT.812 stays there; this takes its part 3.
Depends on: none
Constraints: ADR 0491 (windows keep room and controls in view)

Fact and owner: no new fact; the layout is src/runtime/hud/status_corner.gd's

## Acceptance

- XP and TP are two lines, one over the other, equally wide, between the figures and the settings.
- No number stands on or beside them.
- Pressing Stat shows MUME's reply, whose line "Needed: N xp, N tp" has the numbers.

## Validation

status_line_smoke, bottom_bars_smoke, stat_peek_smoke, hud_corners_smoke, hud_lower_right_smoke; a picture for the user.

## Decisions and evidence

The numbers already show at the press of Stat (stat_peek_smoke, FEAT.479). The hover text of each line keeps its exact numbers.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: branch fix/xp-tp-lines-1227
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the two lines
Validation: pending
Next action: tests, picture, review
Blockers / unverified: none

## Independent review 2026-12-27 · e077a3ee49 · independent Sonnet review

- reviewer: independent Sonnet review
- model: claude-sonnet-5-5
- day: 2026-12-27
- sha: e077a3ee49
- verdict: land
- check: status_line_smoke, bottom_bars_smoke, stat_peek_smoke
- source: <storage>/mapedits-1227/ten/review-3.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80
