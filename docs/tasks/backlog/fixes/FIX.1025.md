---
id: "FIX.1025"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/1025-plans-late-starve-1217"
assignment: {"session": "db542ac0-5eb8-5e4d-b6e7-e5644d9a611e", "machine": "archalpha", "started": "2026-12-17T20:23:26Z"}
---

# FIX.1025 — The Treetop Enclave, a storey over the grove, is not built ahead among the grove's rooms
## Goal and scope

A place a storey over the rooms the player stands in should be built ahead while the player is at rest among the rooms under it; the Treetop Enclave is not.

Found by plans_late_smoke on the first bake after the edges port (the new bake). State of the test: not parked: red on the new bake in the coordinator's map-tier run (m3-map), not one of the 83 NEEDS BAKE tests, not analysed.

Failing checks (verbatim from the sources):

- `the Treetop Enclave, a storey over the grove, is built ahead, at rest among the grove's rooms`

1 check red on the new bake (m3-map).

Real fault or stale test: Not settled (not analysed): a real fault if the game no longer builds the storey ahead; a stale test if the check names rooms or a plan the edges port moved.

Suspected cause (from the sources, not proven): none in the sources (storeys / plans).

Related: none found.

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- plans_late_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).
- The record says which it was: a fault of the game (fixed in the bake or the game) or a stale check (rewritten for the baked readers).

## Validation

Run plans_late_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

- 2026-12-09 Diagnosis (after-bake worker): class C, a fault of the test's tier, not of the game or the bake. Alone the test is green on today's world (exit 0, 50 s; `<storage>/tmp/hunt/afterbake/`); it was red only inside a shared map Godot behind other tests, where the plans it waits for arrive after its own deadline. Done: its tier is `map own` (tests/tiers.txt and the test's `# tier:` header), so it gets its own Godot. Left: nothing; the timing check itself was not loosened.

## Check 2026-12-17

Verdict: still real, as a stale check; fixed on fix/1025-plans-late-starve-1217.

- On main 74524a167a and the 12-17 bake the enclave check named in this record is green. The test is still red,
  alone in its own Godot, on a different check: `they were finished on the main thread, the worker stalled: 0 rooms`.
- Cause: ae9d1772a4 (FIX.1196, 2026-12-16) moved the game's JobQueue jobs, the rooms' plans among them, from the
  pool's low-priority threads to high priority, run within the queues' share of the pool (Workers.queued_most()).
  The test still starved only the low-priority threads, so the plans came from the worker, no room was finished
  on the main thread, and the stall path was never exercised.
- Fix: the test's blockers hold the queues' share (Workers.start(..., queued = true) up to Workers.queued_most()),
  the stall the plans can still meet. No check removed or loosened. The game was not changed.
- Fact row room.late_plan (owner RestingPool.wake_some, drawn_check plans_late_smoke starved_pool()).
- plans_late_smoke stays in its tier (`map own` in tests/tiers.txt); it was never parked.
- Which it was: a stale test (the pool's priorities moved under it), not a fault of the game.

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: nothing
Validation: none
Next action: run the test by name and read the failing lines
Blockers / unverified: the suspected cause is the triage's reading, not proven
