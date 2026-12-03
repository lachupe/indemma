---
id: "FIX.852"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "tools (coordinator)"
---

# FIX.852 — land_package --resume after a release-verify failure jumps to publish without verifying (manual release.sh --from=10 needed)
## Goal and scope

On 2026-12-03 the doors package failed its release verify in the land phase (ground seams 9 > 8). After the fix branch was pushed, `tools/land_package.sh --resume doors ...` merged it and went straight to publish, which refused: "data/world never passed release verify". The coordinator had to run `bake/release.sh --run --no-push` in the landing tree by hand and resume again. The resume should run bake/stale.py's stale stages and the release verify itself whenever the failed phase was the bake or its verify.

Fact and owner: none (tools)

## Acceptance

- A resume after a verify failure rebakes the stale stages and runs the verify before publish, with no manual step.
- A tools test on a fixture package state (failed-phase = land, verify failed) shows the resume's step list includes the verify.

## Validation

The tools test named above; quick_gate.

## Decisions and evidence

Filed by the coordinator, 2026-12-03; evidence: `<storage>/packages/doors/publish.attempt-4.log`, the coordinator handover 2026-12-03.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: nothing
Validation: none
Next action: build the fix with the tools test
Blockers / unverified: none
