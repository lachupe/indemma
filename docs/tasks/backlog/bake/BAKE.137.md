---
id: "BAKE.137"
kind: "bake"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.710"]
owner: "unassigned"
verification: {}
landed: "16f3463eff28 2026-12-31"
stage: "live"
stage_note: "Missing to close: an independent review; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) or the measured number \u00b7 name the builder with ticket_review.py attribute BAKE.137 --session=ID"
---

# BAKE.137 — The preflight runs this tree's bake checks on the shipped world
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... Since bake does so much - does it make sense to test more in a prebake? ... Optimize, retire, find uncovered places (check bugreports from before)". Found by that review.
Outcome: `tools/preflight.sh` runs this tree's `bake/verification/checks.py` on the shipped world, as it does for the side rules, so a check the branch tightened and today's world breaks is known before the bake.
Depends on: branch tools/test-review-1221 (the staged checks).
Constraints: ADR 0323 (a world of an older layout is told, not failed), ADR 0149.

Fact and owner: none new

## Acceptance

- A check tightened on the branch and broken by the shipped world fails the preflight, named.
- A shipped world that lacks an output this tree's bake writes gives `LAYOUT CHANGED` and passes, as the side probe does.
- The coordinator's one recorded way out for a red the package's own land edit repairs is the side probe's `=warn:REASON`.
- It runs only when a bake follows.

## Validation

`tests/test_preflight.py` with a made-up world; one run on the shipped world with its time.

## Decisions and evidence

Adviser's estimate: under a minute (step 10 took 46 s in package fix030).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing yet
Validation: none
Next action: the user or the coordinator orders it; no worker is started from the review
Blockers / unverified: none

## Audit 2026-12-30

Not built in the batch: it needs a part in tools/preflight.sh and tools/land_package.sh, which BAKE.239 changes. Build on top of that branch.
