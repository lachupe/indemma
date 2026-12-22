---
id: "FIX.876"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "ADR 0273"
closed: "2026-12-12"
---

# FIX.876 — gate_auto.py asks stale.py --decide instead of running release.sh --probe itself (one owner of the probe)
## Goal and scope

tools/gate_auto.py (quick_gate --auto) still runs `bake/release.sh --probe` itself: a second caller of the probe without the remembered-probe memory and without stale.py --decide's handling of no keep (a full trial bake) and a failed probe (exit 1, the branch's red). ADR 0241 says --decide is the owner for land.sh and quick_gate's NEEDS BAKE only, not yet here (Fable's review of fix/prebake-probes-r4, F6).
Owned paths: tools/gate_auto.py, tests/test_gate_auto.py.

Fact and owner: none.

## Acceptance

- gate_auto.py's prober asks `bake/stale.py --decide` (or decide()) for a godot-only change: 0 no trial, 1 a trial, 3 unknown (a trial), 4 FAILED.
- No other caller of `release.sh --probe` besides stale.py (a test forbids it); ADR 0241 then says --decide is the one owner.

## Validation

tools/quick_gate.sh; no bake.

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

## Superseded 2026-12-11 by ADR 0273

bake/stale.py, state.json resume and the release probe were removed by 6826788b6d (ADR 0273): every release step replays from the piece store and bake/needs.py is the one NEEDS BAKE answer, so this resume/probe logic no longer exists. Closed 2026-12-11 in the Track C triage.
