---
id: "FIX.2163"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ten map edits 1227"
verification: {"scenario": "The column's lines have the icons' colour and stand clear of the buttons"}
topic_plan: "self"
fast_check: "hud_lower_right_smoke"
deep_check: "landing gate and a picture"
review: {"reviewer": "independent Sonnet review", "model": "claude-sonnet-5-5", "day": "2026-12-28", "sha": "3f71184b8887", "verdict": "land", "check": ["hud_lower_right_smoke"], "source": "<storage>/mapedits-1227/ten/review-2163.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "baking"
branch: "fix/column-separators-1228@3f71184b888797d2ffe0cf9582ca41b996875b4b"
worktree: "mume3d-icon-separators-1228"
stage_note: "package nb6b-1228"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-icon-separators-1228", "branch": "fix/column-separators-1228@3f71184b888797d2ffe0cf9582ca41b996875b4b", "started": "2026-12-28T11:50:05Z"}
---

# FIX.2163 — The lines between the sections of the vertical button column are hardly visible
## Goal and scope

Request: "Can we add separators to the vertical tool buttons too?" (the user, 2026-12-28, after FIX.2128)
Outcome: the column's two faint lines become the bottom row's bright ones. Sections and order stay: Track, Locate, Scout |
Quests, Achievements, News, Maps, Weather | Who, Where, Whois, Comms.

## Acceptance

- The two lines between the column's three sections have the icons' colour and clear room above and below.
- Every button keeps its size, order and section; the column still ends over the bottom row.

## Validation

- `hud_lower_right_smoke`, and a picture of the right side at 1920x1080.

## Independent review 2026-12-28 · 3f71184b8887 · independent Sonnet review

- reviewer: independent Sonnet review
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: 3f71184b8887
- verdict: land
- check: hud_lower_right_smoke
- source: <storage>/mapedits-1227/ten/review-2163.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80
