---
id: "FIX.2007"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "face_rows_smoke green"}
topic_plan: "self"
fast_check: "face_rows_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "in-progress"
branch: "fix/bugfixing-ten-all-1228"
worktree: "bugfix-lead-1227"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-all-1228", "started": "2026-12-28T02:04:08Z"}
---

# FIX.2007 — face_rows_smoke red on main: the prepared faces of room 15333 differ from the faces worked out live
## Goal and scope

Outcome: the faces prepared for room 15333 are the faces worked out when the room is built, on all four sides.
Evidence: "a prepared face is the face worked out as the room is built: 4 differ" on main, still so on 2026-12-27 21:44 after the second bake.

## Acceptance

- face_rows_smoke is green; the cause of the difference is named with file and line, and no other room is exempted.

## Validation

face_rows_smoke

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

## Evidence

Red on main afe17b05de and 27155dae67 (rented machine, 2026-12-27), all four sides of 15333; everything else in the smoke passes. Look again after the second bake of 27 Dec (fix/bugfixing-joint-1227r) before working on it: a stale row in the baked data would be cured by it.
