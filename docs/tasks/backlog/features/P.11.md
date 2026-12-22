---
id: "P.11"
kind: "feature"
status: "superseded"
priority: "P2"
area: "performance"
legacy_id: "P.11"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4875-4893"
closed: "2026-10-29"
---

# P.11 Does GDScript run on several cores in a release build?

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4875–4893

- **P.11 Does GDScript run on several cores in a release build?** *Measured 2026-10-01*
  (`docs/performance.md`, "Release builds and threads"; CHANGELOG). Yes, and in the editor binary too: 1.11's
  "threads take turns" was a `%` in a debug build. What queues the threads:
  - `/` and `%`, and every call on an object, in debug builds (the editor binary, the debug template) only;
  - `object.member` from outside the object in every build, release included (8 threads take 50 times as long as one).

  The load's fan-out gains the same 1.2 to 1.4 s (23%) in the release build as in the editor binary, and the
  release build is 12 to 17% faster on one thread. The tools: `tools/thread_bench.gd`, `tools/export_bench.sh`,
  `tools/export_runner.gd`. Left (F H · U L · I M · C S each):
  1. `MapCatalogue.read_nodes()` reaches its `Reading` 44 times by `reading.member`, several times for every XML
     node: take them into locals (and look for the same in `MapElevation`'s readers), then `perf_probe --layout-only` again
     in the release build and the editor binary. The parse is 2.8 times faster on 11 pool threads now; whether it
     then goes further is the test of the finding on real code.
  2. A lasting switch for the serial load (the measurement patched `may_fan_out()` to read an environment
     variable, not committed): an option of `FanOut`.
  3. Not found: why `native_xml` (XMLParser calls and a `match` per node) gains only 2 on 8 threads in the release
     build too, and why `native_split` takes turns in debug builds. A quiet machine and `--threads=6` would give
     cleaner ratios than the shared one did (load 2 to 8).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.136 drafts (PERF.22, PERF.9, PERF.11, PERF.17)
