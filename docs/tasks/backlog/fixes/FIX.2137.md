---
id: "FIX.2137"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "hung_ways_smoke green on main"}
topic_plan: "self"
fast_check: "hung_ways_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "in-progress"
branch: "fix/three-older-faults-1228"
worktree: "bugfix-lead-1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/three-older-faults-1228", "started": "2026-12-28T01:14:50Z"}
---

# FIX.2137 — Room 14861 draws no cobweb: hung_ways_smoke red on main
## Goal and scope

Request: seen by the session Bugfixing Ten 1227 while testing FIX.2131 to 2133 on 2026-12-28.
Outcome: the cave room 14861 draws the cobweb its words name, or the test says why its rock no longer holds one.
Evidence: hung_ways_smoke fails the same two checks ("Every web the words name hangs at least once where the rock holds one", "No cave room whose rock holds a web draws none") on plain main ed06893ce5 (storage/rented/results/probe-main-hung-ways-1228-1228-020136-2066685 on arch), on d0814097f3 and on cc520f8ed9. Last seen green: fix/wall-pieces-rock-1927-1227 on 2026-12-27 at 17:28 (fix-wall-pieces-rock-1927-1227-1227-163253-3657841).
Cause: not known. To look at first, unproven: the release bake 8e37c15069 (2026-12-27 20:51), which may have moved the rock or the stairwell. FIX.1755 notes that 14861 has only one seat, in the stairwell.
The landing gate does not run this test, so it stays green.

## Acceptance

- hung_ways_smoke is green on main; the commit that turned it red is named.

## Validation

hung_ways_smoke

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
