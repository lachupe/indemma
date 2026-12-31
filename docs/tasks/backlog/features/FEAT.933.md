---
id: "FEAT.933"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "House Kit Rivendell"
verification: {"visual": "Both buildings fit existing sites and match the drawings inside and out with clear return routes"}
topic_plan: "self"
fast_check: "Pasture architecture and frame unit tests plus whole house geometry"
deep_check: "Verify the two land anchors and each reverse walk on the scheduled bake, including roof clearance"
track: "House kit"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House Kit Rivendell"]
stage: "in-progress"
branch: "integration/hk-pasture-0101"
worktree: "mume3d-hk-pasture-0101"
stage_note: "User asked parallel review fixes and the two designed pasture homes. No change to a running package."
assignment: {"session": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "name": "House Kit Rivendell", "machine": "archalpha", "worktree": "mume3d-hk-pasture-0101", "branch": "integration/hk-pasture-0101", "started": "2026-12-31T21:48:57Z"}
---

# FEAT.933 — Build Shepherd’s Home and Herder’s Lodge on their existing pasture sites
## Goal and scope

User, 31 December 2026 — “Great, keep going. Have the workers fix the issues you found in parallel. You concentrate on the architecture and building blocks, and have them implement your first two designs.”

Design drawings and measured site proposals are in the private knowledge study house-kit-2026-12-31/architecture-review. Follow ADR 0439. Keep land inputs and northern approach anchors. These two interiors get their own usable dimensions. No other site conversion.

## Acceptance

- Shepherd’s Home 110528 keeps its north way to 110492. Use patched boards, short eave, one west light, east stove, herb shelf and sheltered character.
- Herder’s Lodge 104817 keeps its north way to 104575. Use interlocked timbers, braced gabled hood, one shuttered south outlook and farm paintings.
- Preserve both neighbouring floors, approach and return. One door owner each, no competing drawn house, roof cuts and support verified.

## Validation

Capture rooms: 110528 104817 110492 104575

Check generated and rendered shapes, roof clearance, active frame and ground after the scheduled bake.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
