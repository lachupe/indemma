---
id: "FIX.2128"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ten map edits 1227"
verification: {"scenario": "The strip's dividers have the icons' colour and stand clear of the buttons on both sides"}
topic_plan: "self"
fast_check: "hud_lower_right_smoke"
deep_check: "landing gate and a picture"
review: {"reviewer": "Review FIX.2123 release buttons", "model": "claude-sonnet-5-5", "day": "2026-12-28", "sha": "048d7525ac08", "verdict": "land", "check": ["hud_lower_right_smoke"], "source": "<storage>/mapedits-1227/ten/review-2128.md", "topic": {}, "recorded_by": "7c9c9544-631c-59f0-8b4a-404938212f80"}
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "baking"
branch: "fix/icon-separators-1228@048d7525ac0888ce9a777126027603a73c357f86"
worktree: "mume3d-icon-separators-1228"
stage_note: "package nb4a-1228"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-icon-separators-1228", "branch": "fix/icon-separators-1228@048d7525ac0888ce9a777126027603a73c357f86", "started": "2026-12-28T01:11:44Z"}
---

# FIX.2128 — The lines between the lower-right icon groups do not read as separators
## Goal and scope

Request: "group them with a separator" (the user, 2026-12-27, FIX.2123). The first picture of the landed lines showed them hardly visible.
Outcome: each line takes the icons' ink and has a gap on both sides; order and grouping of the icons stay.
Depends on: none (follows FIX.2123)
Constraints: colours and gaps come from HudStyle and follow a theme change

Fact and owner: none; the look of the strip, src/runtime/hud/system_buttons.gd:group_divider

## Acceptance

- The two lines between the icon groups at the lower right have the icons' colour and clear room on both sides, so three groups are seen at a glance.
- The row keeps its place in the corner and every icon keeps its size.

## Validation

- `hud_lower_right_smoke`: the line's colour and the gap on both sides.
- A picture of the lower-right corner at 1920x1080.

## Decisions and evidence

- Independent review at fdd730b83f: LAND, low findings only; the row is 256 px wide (238 before).

## Handoff / resume

Updated: 2026-12-28
Commit: 048d7525ac0888ce9a777126027603a73c357f86
Implemented: the two lines in the icons' ink, 2 px wide, with a gap either side
Validation: landing gate PASSED at that commit (4 smokes, 11 Python modules); picture at 1920x1080 seen, the three groups stand apart
Next action: land
Blockers / unverified: none

## Independent review 2026-12-28 · 048d7525ac08 · Review FIX.2123 release buttons

- reviewer: Review FIX.2123 release buttons
- model: claude-sonnet-5-5
- day: 2026-12-28
- sha: 048d7525ac08
- verdict: land
- check: hud_lower_right_smoke
- source: <storage>/mapedits-1227/ten/review-2128.md
- recorded_by: 7c9c9544-631c-59f0-8b4a-404938212f80
