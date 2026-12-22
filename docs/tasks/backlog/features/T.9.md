---
id: "T.9"
kind: "feature"
status: "superseded"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.9"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5879-5882"
closed: "2026-10-29"
---

# T.9 `skin_binding_smoke` was relaxed with the packs

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5879–5882

- **T.9 `skin_binding_smoke` was relaxed with the packs** (F H · U L · I L · C S). The skirts: done 2026-10-02
(CHANGELOG): `HipMotion.raise_leg()` turns a lying body's leg up about its hip when its skin lies under the floor; one limit for every body's legs, -0.02; history in docs/history/todo-done-2026-10.md.
  Left: the Ghost (no foot bones, so no HipMotion: it sinks 0.40 lying; measure its hip height from the skin, or
  give it no lying clips).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18); T.12 = pick_tests, T.15 = TEST.6/8, T.19 = TEST.7
