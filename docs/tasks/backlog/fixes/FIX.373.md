---
id: "FIX.373"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-16"
---

# FIX.373 — Quick bake: surface.json plates carry no rim; height_invariants_smoke@quick fails in pillar_plates
## Goal and scope

Nightly only: `tests/run_all.sh height_checks` runs `height_invariants_smoke@quick` on the quick bake's world
(`tools/height_quick_world.sh`, in the git dir's `height-quick-world`). That world's `surface.json` carries no `rim` on any
plate (21,122 of 21,122), so `bake/shape_checks.py` `pillar_plates()` stops on `p["rim"]` (KeyError) and
`tools/height_invariants.py` exits 1. The release world has rims (only its 65 bridge plates lack one, and those are
skipped as not blobs). No gate is red: the map tier runs `height_invariants_smoke` on the release world, which passes.

Owned paths: the quick bake's surface writer, or `bake/shape_checks.py` `pillar_plates()`.

## Acceptance

- `height_invariants_smoke@quick` runs through its checks on the quick world.
- Fix on one side only: either the quick bake writes each plate's `rim` as the release bake does
  (`bake/surface_bake.py` `rim_of()`), or `pillar_plates()` skips a rimless plate only when the world says it is a quick
  bake; a release world with a rimless blob plate still fails.

## Validation

`tests/run_all.sh height_checks` on arch: 4 of 4. A unit case in the shape checks' tests for the chosen side.

## Decisions and evidence

Found in the P1.8 land shapes trial 3 (2026-11-06, `trial/p18-r3` cda40e6b2, on arch): 3 of 4 height checks passed;
log `storage/p18-land-shapes/height3.log`, run logs `storage/tmp/indemma-tests-1286131/height_invariants_smoke@quick.log`.
Traceback: `tools/height_invariants.py:125` -> `bake/shape_checks.py:604 run` -> `:779 pillar_plates` `radii = p["rim"]`
KeyError: 'rim'. The trial's branch touches neither the quick bake nor `shape_checks.py`.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/test-infra-wide (part only; this ticket stays open, not in the branch's Fixes trailer)
Implemented: tests/test_support.gd refuses a quick bake that is missing or not current (bake_refused, bake_ready(); tools/height_quick_world.sh --check is the one test), so the @quick tests say "not current" in one line instead of a KeyError deep in the shape checks; height_invariants_smoke and ways_ends_smoke stop at once on it. tests/test_surface_rim_both_modes.py: both modes write every blob plate's rim through the one writer (surface_documents()).
Validation: test_surface_rim_both_modes; the shared quick world (<git common dir>/height-quick-world) is from 2026-10-28, plates keyed `r` (older code), and is NOT current today (height_quick_world.sh --check exit 1, 2026-12-03)
Next action: make the quick world current (tools/height_quick_world.sh, ~10 min, the nightly's or the coordinator's run) and run `tests/run_all.sh height_checks` on the test machine: 4 of 4 closes this ticket
Blockers / unverified: why the 2026-11-06 remake stopped is unknown (height-quick-world.work holds the inputs and their logs, no bake.log: the bake step never started or its log was not written); the @quick tests have not run through their checks on a current quick world

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
