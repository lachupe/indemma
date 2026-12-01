---
id: "LEGACY-next-terrain-smoke-red-on-main"
kind: "feature"
status: "superseded"
priority: "P1"
area: "tests/tooling"
legacy_id: "LEGACY-next-terrain-smoke-red-on-main"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5786-5788"
---

# Next: terrain_smoke red on main

## Current triage

Historically red terrain assertions are relevant to presentation readiness. Establish a current targeted verdict before treating old counts as present failures.

Evidence: ["Archived TODO 2026-10-11 testing note; no new Godot run"]

## Closing evidence

Superseded 2026-10-29 by FIX.178 (done): these eight errors (open rooms, R2c, 21449, hill sides, 2548, 113164) are FIX.178's ERROR lines 21-26. Triage 2026-10-29 (critic-tickets QH-4).

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5786–5788

- **Next: terrain_smoke red on main** (2026-10-11): 8 errors (open rooms, the R2c mask, river bank 21449, hill sides,
  the rock sides of 2548 and 113164). Bisect and fix, or re-baseline. Not started.
