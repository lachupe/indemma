---
id: "FIX.2511"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Pull"
verification: {"test": "unknown_house_smoke passes, no check loosened"}
topic_plan: "self"
fast_check: "unknown_house_smoke"
deep_check: "none: fixture of one smoke only"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Pull"]
stage: "handed-over"
branch: "integration/mapedit-nonbake-0101@6c8b0bbb1eb8a2d41d0a3f6e5e0f2dda27f960fe"
worktree: "mume3d-me-fornost1231"
stage_note: "ready for coordinator"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "Pull", "machine": "archalpha", "worktree": "mume3d-me-fornost1231", "branch": "integration/mapedit-nonbake-0101@6c8b0bbb1eb8a2d41d0a3f6e5e0f2dda27f960fe", "started": "2027-01-01T16:21:22Z"}
---

# FIX.2511 — unknown_house_smoke reads told[NOBODY] and its fixture does not hold it
## Goal and scope

Request: coordinator, 2027-01-01: "unknown_house_smoke is red on main (d96c5da5c2 reads `told[NOBODY]`, the fixture lacks it). Mend the fixture in its own commit, with a ticket if none exists."
Outcome: the smoke's made-up sides carry every key the shell reads. The shell itself stays as it is.

## Acceptance

- The made-up sides in tests/unknown_house_smoke.gd say whether anybody is told of them (`ShellFacts.NOBODY`).
- unknown_house_smoke passes with no check removed or loosened.

## Validation

Test-only proof: unknown_house_smoke.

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

## Note 2027-01-01

d96c5da5c2 made the shell read told[ShellFacts.NOBODY]; told_side() and sides_in_their_places() in tests/unknown_house_smoke.gd gave sides without that key, so nine checks were red on main. Fixture given the key (false); the smoke passes (350 checks).
