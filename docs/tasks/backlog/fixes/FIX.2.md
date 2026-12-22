---
id: "FIX.2"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.2"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2438-2448"
closed: "2026-10-16"
---

# FIX.2 The real GPU in a real window

## Current triage

Closed by the user, 2026-10-15 ("close fix 2"). The slowdowns the bisect found were fixed on 2026-09-29/30
(docs/performance.md). The real-window run on the Intel GPU was never made; a slowness seen in play is a new fix.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2438–2448

- **FIX.2 The real GPU in a real window** (F H · U H · I H · C M). The user's report of 2026-09-29 evening
  (the map loads slowly and running is slow since the geometry refactoring) was bisected and what it found fixed
  (CHANGELOG 2026-09-29 and 2026-09-30; docs/performance.md, "The probe, and the bisect of 2026-09-29", "The fixes,
  measured", "The tufts by distance"); `tools/perf_probe.gd` is the probe. Still open: every measure since was
  headless or off screen (the NVIDIA card in docs/performance.md, "The start, the storeys and the steps into a
  cave"; the Intel iGPU in P.8 and P.10). A run in a real window, on the Intel GPU too, with the user's leave, is
  the next measure; then return to the P list.

The user's list of 2026-09-29 evening, its quick fixes, in the order to take them after FIX.2. The
pointers come from one read of the code and the powwow logs; check them before starting.
