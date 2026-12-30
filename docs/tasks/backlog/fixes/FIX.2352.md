---
id: "FIX.2352"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "Each of the 15 walls stands or is named as rightly absent"}
topic_plan: "self"
fast_check: "tests/test_side_kits.py"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/doors-bake-1230"
worktree: "mume3d-bf-2377"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2377", "branch": "fix/doors-bake-1230", "started": "2026-12-30T08:12:50Z"}
---

# FIX.2352 — 15 doorway walls outside Bree are missing in the shipped side file (11 in the Catacombs)
## Goal and scope

Request: Found while curing MAPEDIT.1638, 2026-12-29: 15 doorway walls outside Bree are laid as nothing.
Outcome: Each of the 15 walls stands, or is named as rightly absent with its reason.

## Acceptance

- The 15 sides are counted again on the shipped data and each has its reason.
- No side of the map loses its cover.

## Validation

tests/test_side_kits.py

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

## Note 2026-12-29

Found while curing MAPEDIT.1638: 11 in the Catacombs, one each in Moria, Beorn's hall, Tharbad and the Dungeons of Tharbad. Cause not examined; the 1638 cure does not change these places. List: storage/tmp/hardening/swarm/houses-report.md
