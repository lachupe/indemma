---
id: "FEAT.37"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.37"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.37 — Test tiers: a nightly tier; timing checks only on an idle machine; slimmer instance_cache and local_spaces
## Goal and scope

The user's decisions of 2026-10-15: timing tests must not run under high load, all of them belong to a nightly run;
nightly comparison drawings as many as now; split the fast (no-map) part of local_spaces into the fast tier; timing
checks into nightly perf tests on an idle machine, the rest non-serial and cacheable; slim instance_cache for the map
tier; phase laps. Owned paths: tests/tiers.txt, tests/run_all.sh, tools/quick_gate.sh, tools/test_cache.py,
tools/verifier.sh, tests/test_support.gd, tests/instance_cache_smoke.gd, tests/instance_step_perf_smoke.gd,
tests/local_spaces_{smoke,synthetic_smoke,base,maps}.gd, the six preloaders of the made-up maps, docs/agent-workflow.md.

## Acceptance

- A `nightly` tier: `tests/run_all.sh --tier=nightly` runs it; `all`/no tier/fast/map never do; the quick gate skips
  a changed nightly test unless named; never cached.
- A test word `idle`: run alone after the rest, each once the machine is idle (load <= MUME3D_IDLE_LOAD, 5, and no
  Godot running; up to TEST_IDLE_WAIT, 3600 s). `timing_check()` in tests/test_support.gd prints
  "SKIPPED: machine busy (load X, ...)" instead of failing on a busy machine (also by hand).
- instance_cache_smoke (map, no longer serial): game reach for its first case only, 2 s of moves after; one
  same_as_fresh() per case (8); `--digest-all --full-reach` (nightly variant `@full`) is the test as it was. Its step
  by the clock is instance_step_perf_smoke (nightly idle). Every functional check kept.
- local_spaces split: local_spaces_synthetic_smoke (fast; the made-up maps), local_spaces_smoke (map, not serial;
  identity every 10th room, picks 11x7 per pose at all 3 poses, messages built only on failure); `--full --perf`
  (nightly variant `@full`, idle) holds every room, 21x13 picks and the two load budgets. The made-up maps are
  tests/local_spaces_maps.gd (preloaded by found_stale, found_tool, instance_surround, rectangles, roads, segments).
- Phase laps ("  <phase>: N s") in both local_spaces tests; instance_cache keeps its own.
- The verifier runs the nightly tier once a day from `nightly_hour` (config), at the last head, when no newer head
  waits and the machine is idle; nightly/last and --status say how it went.

## Validation

ThinkPad, balanced profile, 2026-10-15, one test at a time (load 2.4-6.4, mostly 3-4, other sessions idle):

| test | before (7cf6cb1e3) | after |
|---|---|---|
| instance_cache_smoke (map) | 1064 s, serial; FAILED its timing check (step 33.5 ms at load 5.5) | 530 s, passed, not serial |
| local_spaces_smoke (map) | 365 s, serial | 337-364 s, passed, not serial (now includes tools/spaces.gd's ~65 s that the synthetic half had) |
| local_spaces_synthetic_smoke (fast) | (part of the above) | 52 s alone (~30 s of checks), passed |
| local_spaces_smoke@full (nightly idle) | - | 368 s, passed, budgets held (taken again 171 ms, laid out 1950 ms) |
| instance_step_perf_smoke (nightly idle) | (5 s case) | 69 s; on the idle machine FAILS: step into Bree 25.2 ms (bound 12), out 25.6 ms (bound 16); with MUME3D_IDLE_LOAD=0.5 both SKIPPED, test passes |
| instance_cache_smoke@full (nightly) | - | not run here (~18 min, a long tier) |

Python: tests.test_quick_gate (incl. new nightly runner, gate and verifier cases) and tests.test_test_cache_inputs pass.

## Decisions and evidence

- local_spaces' no-map half is not seconds: tools/spaces.gd's checks re-read the shipped layers (~4 s a change, 40 s)
  and its command-line check starts two Godots (~30 s each). Those moved to local_spaces_smoke (map tier), so the
  synthetic test is ~30 s of checks, like the longest fast tests (account_profiles 32 s).
- Reach off for local_spaces' settles was tried: 337 s against 364, within noise; left on (the game's window).
- The step bound (12/16 ms) fails at idle on the ThinkPad (25 ms both ways, also 33-35 ms in the baseline under load):
  either a regression since the bound was set (2026-10-08) or a slower machine than the one it was set on. Not
  loosened; for the user/integrator to decide (look at it on the desktop's nightly).
- Stale claim of worktree-agent-a90080d6e7fb1dbe9 (2026-10-04, branch gone) on local_spaces_smoke/found_stale_smoke.

## Handoff / resume

Updated: 2026-10-15 (Europe)
Commit: see branch feat/test-tiers
Implemented: as Acceptance.
Validation: as above; quick gate in the final report.
Next action: integrator runs `tests/run_all.sh --tier=nightly --no-cache --jobs=1` once on an idle machine (the desktop),
and sets `nightly_hour` in each machine's verifier config (not set by this branch; the verifier is stopped here).
Blockers / unverified: instance_cache_smoke@full not run; the step bound fails at idle (above).
Proposed TODO / changelog text: see the final report.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; the nightly tier exists
