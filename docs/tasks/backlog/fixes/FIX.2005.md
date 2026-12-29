---
id: "FIX.2005"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The side is measured to the room its exit leads to, counted over the map"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "23941667865b 2026-12-29"
landed_work: "8825646e2054"
review: {"reviewer": "independent Opus reviewer (fresh, read only)", "model": "opus", "day": "2026-12-28", "sha": "23941667865b", "verdict": "land", "check": ["test_layout_ground.py", "face_opening_smoke"], "remaining": "after the bake: recount gives 0 wrong sides; the seven stretches keep their walls; Discovery look at 34359/34354 and 38219/37922", "source": "storage/bugfixing-ten-1227/review-2005.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "23941667865b 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2005 — Two rooms across one side: a raised room's side is measured to the first in cell order, not the one its exit leads to
## Goal and scope

Request: found by the sessions during their work, not reported by a player.
Outcome: where two rooms lie across one side of a room, the one the exit leads to decides the side's rise, face and joining.

## Acceptance

- Counted over the map: no side is measured to another room than its exit's, or the count is zero today; face_opening_smoke also checks the faces of a room that crosses over the way.

## Validation

Checks: face_opening_smoke.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Finding

bake/layout_py/map_elevation.py:48 across() asks bake/land/land_read.py:95 facing_in(), which falls back to there[0]: where two rooms lie across one side of a long room, the first in cell order decides rise, face and joined, not the one the exit leads to. Found by the second review of MAPEDIT.1538 (Moria corridor 37922 east, 37920 west: there the order happens to be right). No wrong place is known yet: first count the rooms where the exit's room is not the one taken. Also to add: face_opening_smoke checks only the entered room's own face, not the faces of a room crossing over the way (37921, 37922), which was the real fault of MAPEDIT.1538. Report: storage/topics/mapedits-1226/review-1538-1557-second.md

## Independent review 2026-12-28 · 23941667865b · independent Opus reviewer (fresh, read only)

- reviewer: independent Opus reviewer (fresh, read only)
- model: opus
- day: 2026-12-28
- sha: 23941667865b
- verdict: land
- check: test_layout_ground.py, face_opening_smoke
- remaining: after the bake: recount gives 0 wrong sides; the seven stretches keep their walls; Discovery look at 34359/34354 and 38219/37922
- source: storage/bugfixing-ten-1227/review-2005.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
