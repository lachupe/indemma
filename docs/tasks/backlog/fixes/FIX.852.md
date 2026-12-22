---
id: "FIX.852"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "282cc6ef5640 2026-12-03"
proven: "af322a2076bc 2026-12-03 test_publish_pending.py"
closed: "2026-12-03"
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
Commit: branch fix/landing-tools-wide
Implemented: tools/publish_pending.sh (the resume's publish step after a failure in land, bake or publish): an unverified
world (store_check world-pending 4) whose inputs bake/stale.py calls changed is left to land.sh --bake (it bakes the stale
stages and verifies); one whose inputs are unchanged gets the release verify here (bake/release.sh --run --no-found --no-push
--from=10, the verify and its stamp) and then the push of the verified world. Only a verify that fails again stops the
package (exit 2). Root cause: publish_pending checked "unverified" before "stale" and stopped on it in every case.
land_package.sh steps every `publish:` line (the verify shows in the step list) and its --resume --dry-run names the step.
Validation: tests/test_publish_pending.py (verified here then published; fails again stops; stale left to the bake).
Blockers / unverified: the real release.sh --from=10 inside a resume is not run by a test (stand-in); it is the command
store_check's own message named for the hand step.
Next action: land (between packages)
