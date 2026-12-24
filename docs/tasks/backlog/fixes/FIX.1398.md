---
id: "FIX.1398"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "small"
topic_plan: "self"
fast_check: "tests/unit_frame_smoke.gd or the vital bar's own smoke"
deep_check: "tools/quick_gate.sh --landing"
verification: {"scenario": "Each health level has its own colour in every palette, the same on the frame and the fight bar; the enemy bar stays red"}
landed: "7b5b5bfcce8b 2026-12-24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "a Sonnet worker led by the Bugfixing session, which wrote the last commits", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["unit_frame_smoke"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "7b5b5bfcce8b 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
---

# FIX.1398 — Health bars: one colour per health level, never back to normal red near death, on the frame and the fight bar
## Goal and scope

Request: the user, 2026-12-21, on the UX review:
```
shall we introduce different colours for each health level? Green -> yellow - organge -> red?
```
Outcome: the bar's colour follows MUME's health words, and worsens at every step. Today it turns orange under the wimpy and then, at "bad" or "awful", a red almost equal to normal health (Westmarch #b7473e against #b2443a); the fight bar's copy of the player's health never changes.
Constraints: one owner for the colour (VitalBar), the palettes give the inks, and the wimpy mark stays.

## Acceptance

- Each level's colour differs clearly from its neighbours in every palette.
- The frame and the fight bar show the same colour for the same health.
- Levels stay told apart without colour (the word or figures).

## Validation

- Test: the smoke of the vital bar, over all palettes.
- A picture of both bars at each level.

## Decisions and evidence

- Proposed mapping, not decided: healthy and fine green, hurt yellow, wounded orange, bad and awful red with a pulse, dying black.
- Whether the enemy's bar uses the same scale is open.

## Handoff / resume

Updated: 2026-12-21 (CET)
Commit: none
Implemented: nothing yet
Next action: the user's word on the mapping

## Decided by the user 2026-12-22

The user, 2026-12-22, answered "Yes" (relayed by the session "Wrapping up", which put the question) to: "Health bar colours by level: green, yellow, orange, pulsing red?", explained as: the own bar goes green, yellow, orange, then pulsing red as health falls; the enemy bar stays red. This settles both open points under Decisions: the mapping, and that the enemy bar does not use the scale. Building was not asked for yet. No branch exists.

## Note 2026-12-23

Read on origin/main 4b883223d7 by a laptop session that then left the ticket to Bugfixing: the bug still exists. VitalBar.fill_colour() (src/runtime/hud/vital_bar.gd) knows only dying, danger (darkened danger ink), below the wimpy marker (darkened warning ink) and the plain token. set_state() returns early when nothing changed and _process stops once the fill has settled, so a pulse needs its own reason to keep processing. UnitFrame.mark_hp() sets danger and dying from the word; UnitFrame and GroupFrames both use VitalBar.

## Independent review 2026-12-23 · 642968fd0485 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 642968fd0485
- verdict: land
- check: unit_frame_smoke
- source: <storage>/topics/bugfixing-1223/review-hud.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: unit_frame_smoke
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
