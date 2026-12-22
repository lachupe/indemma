---
id: "FIX.883"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "ADR 0273"
closed: "2026-12-12"
---

# FIX.883 — A release whose verify failed after a complete bake keeps a normal release state, so a height or reach-bounded fix bakes only its tiles
## Goal and scope

After a verify failure (step 8 or later) data/world is one complete bake, yet its keep holds an attempt state (FIX.880), so
heights_only() and reach() treat it as no kept release: a hand height or a reach-bounded map fix, the usual fix after a failed verify,
bakes in full.

Fact and owner: none in docs/contracts/facts.json (a pipeline fact); where a resume restarts is bake/stale.py plan().

## Acceptance

- While _world_holds_attempt() is true, such a state is a normal kept release (key = data/world's manifest key) with the attempt
  marked, so the tile fast paths apply.
- Contract test: a verify failure then a hand height edit plans the heights-only path.

## Validation

python3 -m unittest tests.test_bake_stale; tools/quick_gate.sh.

## Decisions and evidence

Found by the Fable review of FIX.880 (fix/resume-after-verify, 2026-12-04; <storage>/coordinator/FABLE-resume-fix.md, finding 7). Depends on FIX.880.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: build it as its own branch
Blockers / unverified: none

## Superseded 2026-12-11 by ADR 0273

bake/stale.py, state.json resume and the release probe were removed by 6826788b6d (ADR 0273): every release step replays from the piece store and bake/needs.py is the one NEEDS BAKE answer, so this resume/probe logic no longer exists. Closed 2026-12-11 in the Track C triage.
