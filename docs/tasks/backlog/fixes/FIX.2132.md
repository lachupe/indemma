---
id: "FIX.2132"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "A wall piece with a thing on it stands off the rock straight out and takes the thing along"}
topic_plan: "self"
fast_check: "wall_piece_rock_smoke"
deep_check: "quick gate landing"
review: {"reviewer": "Opus reviewer a724ad09cffbd17aa (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "cc520f8ed963", "verdict": "land", "check": ["wall_piece_rock_smoke"], "source": "storage/bugfixing-ten-1227/review-three.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/bugfixing-ten-nobake-1228@782faabb88"
worktree: "bugfix-lead-1227"
stage_note: "ready for the coordinator, no bake"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-nobake-1228@782faabb88", "started": "2026-12-28T04:05:37Z"}
---

# FIX.2132 — A table with a lamp on it slides along the cave wall or stays in the rock: the lamp's own circle takes its host's place
## Goal and scope

Request: found by the independent review of FIX.1951, 2100 and 2111 on 2026-12-28 (storage/bugfixing-ten-1227/review.md on the laptop); the user the same day: "File and fix. Write the tickets, then fix all three here, with review and tests"
Outcome: a wall piece the cave rock pushes out takes its place with what stands on it; only other things in the room can refuse it.
Cause: HungSeat._others() leaves out the piece's own floor circles but not those of the things set on it (FIX.2100), so a table finds its own lamp in the way, slides along the wall or stays in the rock.

## Acceptance

- A wall piece with a thing set on it, before a bulge, stands off the rock straight out, as it does without the thing; the thing goes with it, held by hand or not.
- A thing of its own in that place still sends the piece along the wall.

## Validation

wall_piece_rock_smoke (check_own_guest_is_no_neighbour); hung_rock_smoke and props_smoke stay green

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

## Independent review 2026-12-28 · cc520f8ed963 · Opus reviewer a724ad09cffbd17aa (independent, read only)

- reviewer: Opus reviewer a724ad09cffbd17aa (independent, read only)
- model: opus
- day: 2026-12-28
- sha: cc520f8ed963
- verdict: land
- check: wall_piece_rock_smoke
- source: storage/bugfixing-ten-1227/review-three.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
