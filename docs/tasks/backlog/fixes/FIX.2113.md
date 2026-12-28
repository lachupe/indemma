---
id: "FIX.2113"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "The ivy stands on the white structure on the baked map"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
review: {"reviewer": "independent Opus reviewer (fresh, read only)", "model": "opus", "day": "2026-12-28", "sha": "f416360debb7", "verdict": "land", "check": ["test_rivendell_interiors.py"], "remaining": "after the bake: the test green and not skipped; one look at 104156, ivy full enough on the north and east", "source": "storage/bugfixing-ten-1227/review-2113.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/bugfixing-ten-1228b"
worktree: "bugfix-lead-1227"
stage_note: "handed over @ 8825646e20, needs a bake"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-1228b", "started": "2026-12-28T12:36:56Z"}
---

# FIX.2113 — Rivendell pavilion ivy does not mount on the white structure after the nb3 bake (test_rivendell_interiors, red on main)
## Goal and scope

Request: found by the sessions during their work, not reported by a player.
Outcome: the ivy of Rivendell's pavilion stands on the white structure on the baked map.

## Acceptance

- test_rivendell_interiors is green on the baked map.

## Validation

Checks: tests.test_rivendell_interiors.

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

## Independent review 2026-12-28 · f416360debb7 · independent Opus reviewer (fresh, read only)

- reviewer: independent Opus reviewer (fresh, read only)
- model: opus
- day: 2026-12-28
- sha: f416360debb7
- verdict: land
- check: test_rivendell_interiors.py
- remaining: after the bake: the test green and not skipped; one look at 104156, ivy full enough on the north and east
- source: storage/bugfixing-ten-1227/review-2113.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
