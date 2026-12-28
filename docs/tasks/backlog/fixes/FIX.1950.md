---
id: "FIX.1950"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "The guard reports a hand placement too close to a seeded place"}
topic_plan: "self"
fast_check: "the guard's own test"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "in-progress"
branch: "fix/bugfixing-ten-all-1228"
worktree: "bugfix-lead-1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-all-1228", "started": "2026-12-28T02:10:20Z"}
---

# FIX.1950 — The separation guard of hand placements does not read the seed layer
## Goal and scope

Outcome: the guard that keeps hand placements apart also counts the places the seed layer gives, so a hand placement cannot be put onto a seeded one unseen.
The ticket was filed with a title only: first find the guard and the seed layer it misses, name both by file and line, and give a case where it matters. If there is none, say so and change nothing.
Constraints: no hand placement of the user moves; no bake.

## Acceptance

- The guard and the layer it did not read are named here by file and line, with the count of places affected today.
- A hand placement too close to a seeded place is reported by the guard; one far enough is not.

## Validation

The test that owns the guard, with a case for a seeded neighbour that fails on the old code.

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
