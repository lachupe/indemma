---
id: "FIX.815"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d83d0bf61b9b 2026-12-04"
stage: "shots"
branch: "fix/lane1-small"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.815 on a main checkout with a Godot slot"
prove_by: "collector_perf_smoke,collector_smoke"
---

# FIX.815 — collector_perf_smoke red on main: Collector.new() without a classifier calls noun() on null
## Goal and scope

tests/collector_perf_smoke.gd fails on main 932113188 (run alone, 2026-12-02): "Invalid call. Nonexistent function
'noun' in base 'Nil'". Its non-plain `Collector.new()` gets no word classifier, so the gatherer's keyword guess calls
`noun` on null. Found by the FEAT.462 worker; red on main before FEAT.462 (log <storage>/tmp/indemma-quiet/
collector_perf_smoke-230749-3191327.log). It is not in the gate's pick, so it went unseen.

Fact and owner: the collector's classifier: given at construction; a Collector without one must either refuse at
construction or use the default classifier, never fail later.

## Acceptance

- collector_perf_smoke passes on main; a Collector built without a classifier cannot reach a null call.

## Validation

./run.sh --quiet --headless --script tests/collector_perf_smoke.gd; collector_smoke.

## Decisions and evidence

- Seen with FEAT.462's branch and on main alike.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/lane1-small
Implemented: Collector._init() takes SessionReaders.bare_classifier() when given none, as the inventory, doll and model
windows already do: one way a classifier-less owner gets one, and no Collector can reach a null classifier.
Validation: collector_perf_smoke (red before: "Nonexistent function 'noun' in base 'Nil'"), collector_smoke; quick_gate.
Next action: land
Blockers / unverified: none
