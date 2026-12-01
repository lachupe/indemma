---
id: "FIX.336"
kind: "fix"
status: "open"
priority: "P2"
area: "tools/tests"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-11-01
Commit: none
Implemented: nothing yet
Validation: none
Next action: reproduce, then find the state test_bake_speedups leaves behind
Blockers / unverified: none
