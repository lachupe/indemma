---
id: "Y.12"
kind: "feature"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
legacy_id: "Y.12"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5635-5639"
closed: "2026-10-29"
---

# Y.12 Particles and ground cover per place

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5635–5639

- **Y.12 Particles and ground cover per place** (2.8; M; low-medium).
Built 2026-10-10 (P4, branch readings-p4-mist-ground): src/runtime/world/place_cover.gd and place_particles.gd, tests/place_cover_smoke.gd; nothing rendered yet; history in docs/history/todo-done-2026-10.md
  Open questions: the look, colours and amounts wait for the picture round (both renderers, by night too); whether
  the readings' snow should give way to the weather's snow cover (GroundCover) where both lie; smoke still waits for
  a source model.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
