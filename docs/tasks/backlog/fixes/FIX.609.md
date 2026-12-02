---
id: "FIX.609"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "user"
branch: "fix/reds-a@2bcd7fbde"
stage_note: "verified by shots 2026-11-25: a stale test fixed (demo_studio_smoke reads the named-mob table); no look"
verified_before: "2026-12-02"
---

# FIX.609 — demo_studio_smoke named Tom Bombadil's old Meshy body; read his body from the named-mob table
## Goal and scope

tests/demo_studio_smoke.gd named bodies by file: Tom Bombadil's `Tom_Bombadil_Male_Meshy.glb`, the Balrog's
`Durins_Bane_Tripo.glb`, Broghha's Meshy body. The mobs-e landing (9113acf2a, 2026-11-21) gave Tom `Iarwain_Bombadil_Tripo.glb`
and the Balrog `Flame_Of_Udun_Tripo.glb`, as intended, and the test went red (then an out-of-bounds index on the empty
candidate list). The test was wrong (a recorded map state, AGENTS principle 2), not the data. Owned: `tests/demo_studio_smoke.gd`.

## Acceptance

- The test reads each named body from the game's named-mob table (studio.notable_table()) or the proposals file
  (studio.proposals.notables), and finds Tom's row by his use ("named tom-bombadil"), not his file name.
- An empty candidate list fails a check instead of a SCRIPT ERROR.

## Validation

`tests/run_all.sh demo_studio_smoke --no-cache` on arch: green. `tools/quick_gate.sh` on fix/reds-a before hand-over.

## Decisions and evidence

The body changes are the mobs-e batch's (docs/image-batches/2026-11-19-mobs-e.md, supermobs).

## Handoff / resume

Updated: 2026-11-22 (Europe/Berlin)
Commit: fix/reds-a
Implemented: see Goal and scope.
Validation: see Validation.
Next action: coordinator lands fix/reds-a
Blockers / unverified: none
