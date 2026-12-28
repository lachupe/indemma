---
id: "FIX.2150"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "No closed side goes against an answer of the sides reading, counted over the map"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "in-progress"
branch: "fix/2150-up-down-sides-1228"
worktree: "bugfix-lead-1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/2150-up-down-sides-1228", "started": "2026-12-28T10:03:39Z"}
---

# FIX.2150 — Side facts from a reading's rises rows never ask the sides reading: five closed sides go against it
## Goal and scope

Request: found by the sessions during their work, not reported by a player.
Outcome: an up or down fact taken from a reading's rises rows never goes against an answer of the sides reading (as FIX.1940 rules elsewhere).

## Acceptance

- No closed side goes against an answer of the sides reading, counted over the map; the named ones include 12739 north and 16357 north.

## Validation

Checks: tests.test_side_facts (new cases).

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
