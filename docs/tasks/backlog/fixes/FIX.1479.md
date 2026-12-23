---
id: "FIX.1479"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "b591a30a281f 2026-12-22"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_land_package.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "b591a30a281f 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1479 --session=NAME)"
implementers: ["session of commit b591a30a28, name not recorded"]
---

# FIX.1479 — A landing package applies again the hand specs its branch already carries applied
## Goal and scope

Request: Orga (coordinator), 2026-12-22, for the 13:00 bake: 26 of the 27 changed hand specs are applied and committed on their branch already. Applying them again takes about two hours and can take fields out of the hand layer.
Outcome: `land_package.sh --specs-applied=FILE` leaves the specs their owner states as applied out of the apply step; the preflight still checks each.
Constraints: ADR 0323 (the merged tree's own script goes on).

Fact and owner: no registry fact (landing tool); the owner is phase_specs() in tools/land_package.sh.

## Acceptance

- The stated specs are not applied and are still checked; every other changed spec is applied as before.
- steps.log names the file and the count.
- An empty or missing file, or a name the package does not change, is refused before anything is applied, and before the merge where no branch touches the file.
- A resume holds the list, also without the option.

## Validation

test_land_package.py, test_landing_queue.py

## Handoff / resume

Updated: 2026-12-22 CET
Commit: branch fix/specs-applied-1222
Next action: review, then the 13:00 package, started from a checkout that holds this branch.
Blockers / unverified: no real package run

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_land_package.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
