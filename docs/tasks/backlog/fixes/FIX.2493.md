---
id: "FIX.2493"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House Kit Rivendell"
verification: {"scenario": "Existing homes fit sites and physical contents without changing doors, and the search terminates"}
topic_plan: "self"
fast_check: "test_whole_size.py and footprint regressions"
deep_check: "Review generated plans, furniture and the gate on the joined branch"
track: "House kit"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House Kit Rivendell"]
stage: "in-progress"
branch: "fix/hk-fit-0101"
worktree: "mume3d-hk-fit-0101"
stage_note: "User asked parallel review fixes and the two designed pasture homes. No change to a running package."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House Kit Rivendell", "machine": "archalpha", "worktree": "mume3d-hk-fit-0101", "branch": "fix/hk-fit-0101", "started": "2026-12-31T21:49:23Z"}
---

# FIX.2493 — Fit existing homes to plots and described use, bound the furniture search
## Goal and scope

User, 31 December 2026 — “Great, keep going. Have the workers fix the issues you found in parallel. You concentrate on the architecture and building blocks, and have them implement your first two designs.”

Use the private House Kit review and footprint census. Preserve the ways, apertures evidenced in room or approach, and ground anchors.

## Acceptance

- Check all fifteen overgrown plinths against authored extents, preserve the normal 40 mm lip and test real endpoints.
- Check 113702, 113072, 10960, 18769 and 11394 with requested furniture, measured clear walking routes and a size supported by the words.
- Bound failed furniture search branches. Distinguish exhaustion from a proven lack of space.

## Validation

Compare generated output, test counterexamples and keep unresolved design limitations visible.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
