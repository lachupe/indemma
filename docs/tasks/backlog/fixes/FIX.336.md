---
id: "FIX.336"
kind: "fix"
status: "done"
priority: "P2"
area: "tools/tests"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.336 — test_native_cache's broken-kernel test fails after test_bake_speedups in one process (test order dependence)
## Goal and scope

`python3 -m unittest tests.test_bake_speedups tests.test_native_cache` fails test_native_cache's broken-kernel test; run alone it passes.
Seen by the ARCH.11 item 2 worker on 2026-11-01, the same at the branch's base 73c9aeb57, so not from that branch.
test_bake_speedups likely leaves process state behind (a loaded or cached native kernel, a module global, an env var) that the
broken-kernel test assumes is clean.

## Acceptance

- Each test sets up and tears down the native-cache state it relies on; the two pass in either order and in one process.
- If the cause is a module-level cache, the cache gets a reset the tests call (no test reaches into private globals).

## Validation

`python3 -m unittest tests.test_bake_speedups tests.test_native_cache` and the reverse order.

## Decisions and evidence

Found by the ARCH.11 item 2 worker; filed by mume-7f at mume-95's request.

## Handoff / resume

Updated: 2026-12-12
Commit: none
Implemented: Recorded that the reported failure no longer reproduces at `eaff3f6610`.
The bake parity test loads `story_sweeps` into `native._LOADED`. The broken-kernel test
already masks that entry while it simulates a failed build, so `kernel_status()` reports
the failure even after the parity test.

Validation: The initial combined run reported five scratch write errors with the default
configuration. With `SCRATCH` and `MUME_STORAGE` pointed at writable temporary directories,
these commands passed:

- `python3 -m unittest tests.test_bake_speedups tests.test_native_cache` (39 tests)
- `python3 -m unittest tests.test_native_cache tests.test_bake_speedups` (39 tests)
- `python3 -m unittest tests.test_bake_speedups` (34 tests)
- `python3 -m unittest tests.test_native_cache` (5 tests, also passed with the default configuration)
- `python3 -m unittest -k broken_kernel tests.test_bake_speedups tests.test_native_cache` (1 test)
- `python3 -m unittest -k broken_kernel tests.test_native_cache tests.test_bake_speedups` (1 test)
- `python3 -m unittest -k StorySweeps.test_the_same_solve -k Kernel.test_a_broken_kernel tests.test_bake_speedups tests.test_native_cache` (2 tests)
- `python3 -m unittest -k StorySweeps.test_the_same_solve -k Kernel.test_a_broken_kernel tests.test_native_cache tests.test_bake_speedups` (2 tests)

The focused pair also passed with the default configuration using
`python3 -W ignore -m unittest tests.test_bake_speedups.StorySweeps.test_the_same_solve tests.test_native_cache.Kernel.test_a_broken_kernel_runs_python_and_the_report_says_why`.

Next action: none (closed: no reproduction on main; both orders pass, checked again 2026-12-12)
Blockers / unverified: none
