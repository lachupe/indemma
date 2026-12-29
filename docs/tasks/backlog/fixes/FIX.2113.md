---
id: "FIX.2113"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The ivy stands on the white structure on the baked map"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "f416360debb7 2026-12-29"
landed_work: "8825646e2054"
review: {"reviewer": "independent Opus reviewer (fresh, read only)", "model": "opus", "day": "2026-12-28", "sha": "f416360debb7", "verdict": "land", "check": ["test_rivendell_interiors.py"], "remaining": "after the bake: the test green and not skipped; one look at 104156, ivy full enough on the north and east", "source": "storage/bugfixing-ten-1227/review-2113.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "f416360debb7 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
