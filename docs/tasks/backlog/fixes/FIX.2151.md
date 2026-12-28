---
id: "FIX.2151"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "101673 n, 5521 w, 14150 w and 117822 n read as their words say, no other side made worse"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "in-progress"
branch: "fix/2150-up-down-sides-1228"
worktree: "bugfix-lead-1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/2150-up-down-sides-1228", "started": "2026-12-28T10:04:01Z"}
---

# FIX.2151 — Four walls are still read up or down wrongly by the word rule: 101673 north, 5521 west, 14150 west, 117822 north
## Goal and scope

Request: found by the sessions during their work, not reported by a player.
Outcome: 101673 north, 5521 west, 14150 west and 117822 north read up or down as their room's words say.

## Acceptance

- The four walls read as their words say, and no other side of the map is made worse; every side that changes is listed with its words.

## Validation

Checks: the word rule's Python test (new cases).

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
