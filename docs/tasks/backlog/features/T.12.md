---
id: "T.12"
kind: "feature"
status: "superseded"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.12"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5890-5899"
closed: "2026-10-29"
---

# T.12 Tests picked by the files a landing changes

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5890–5899

- **T.12 Tests picked by the files a landing changes** (F H · U H · I H · C M) *the user agreed, 2026-10-03*. land.sh
  runs the tests that load the scripts, scenes or data a branch changed (a file-to-test map from the tests' res://
  paths and preloads, transitively), plus a small fixed core, instead of the whole fast tier; the whole fast tier runs
  on main a few times a day (Release building) and catches what the map misses. Owner: Tools and resources.
  **Built 2026-10-04** (branch t12-test-map): tools/pick_tests.py; land.sh picks by default, `--all-fast` for the whole
  tier, `--show-tests` to see a branch's picks. Code picks the tests within 2 steps of it in the class graph (and the 3
  nearest that reach it at all); data the tests that opened it, recorded by `run_all.sh --record-deps` (strace) into the
  common git directory's test-deps/. On 16 recent landings: 5 to 81 of 136 fast tests, most about 10; a change to
  found.json picks 10 instead of 121. Left: record the map tier's deps (its suggestions fall back to the code graph,
  nearly every map test for a change to data/overlays/); have the fast tier on main run with --record-deps.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18); T.12 = pick_tests, T.15 = TEST.6/8, T.19 = TEST.7
