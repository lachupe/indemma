---
id: "FIX.877"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.877 — Bake probe from gates: measure release.sh --probe once, note its Godot memory outside the gate's slot count in the manual
## Goal and scope

Small follow-ups of the bake probe from gates (Fable's review of fix/prebake-probes-r4, F7): the probe run from quick_gate's first red of the baked world takes Godot memory outside the gate's own slot count (the gate's own token, FIX.899, bounds how many gates run at once, not the probe's Godot); the manual says the probe takes "about a minute" with no measured line in the logs. (The probe log naming and its removal on a pass landed with fix/prebake-probes-r4.)
Owned paths: docs/manual/tests-and-gates.md, docs/manual/landing.md.

Fact and owner: none.

## Acceptance

- One measured `release.sh --probe` time on the test machine, written in the manual with its date.
- The manual notes that a gate's probe takes a Godot outside the gate's slots; gate tokens (FIX.899) bound the gates at once, not the probe.

## Validation

tools/quick_gate.sh; no bake.

Named checks: tests/test_project_audit.py keeps passing; the manual lines in docs/manual/tests-and-gates.md and docs/manual/landing.md are read after the change (docs only).

## Decisions and evidence

Filed from fix/prebake-probes-r4 (ADR 0241), 2026-12-04.

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: one tools-only branch
Blockers / unverified: none

## Superseded 2026-12-17 (old bugs batch 18)

The thing to measure no longer exists. 6826788b6d (2026-12-06, "A release bakes into its own folder; NEEDS BAKE has one answer
(A1a)", ADR 0273) removed release.sh's `--probe` and gate_auto's probe from tools/quick_gate.sh: a gate runs no bake probe, so it takes
no Godot outside its slots, and there is no probe time to write in the manual. NEEDS BAKE is bake/needs.py, a manifest-against-tree
answer with no Godot run. Guard: tests/test_bake_needs.py forbids `release.sh --probe` and bake/stale.py anywhere in the tree.
