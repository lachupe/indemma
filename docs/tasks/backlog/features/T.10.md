---
id: "T.10"
kind: "feature"
status: "superseded"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.10"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5934-5945"
closed: "2026-10-29"
---

# T.10 The Arda look sweep: pictures of most of the map, checked for anomalies by a model

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5934–5945

- **T.10 The Arda look sweep: pictures of most of the map, checked for anomalies by a model** (F M · U H · I H · C L)
  *user, 2026-10-02; after the refactoring and the rendering work (R, P.1) settle, as the user said*. Off-screen
  captures (`tools/world_capture.gd` under xvfb, nice 19) on a grid over Arda: per area an overview, a few orbit views
  and the play view at its busiest rooms, in Forward+ (and a sample in Compatibility). A vision model (Sonnet, Opus
  for the hard ones) looks at each picture for anomalies: stray marks (the yellow arrows, unexplained chevrons), rooms
  floating or sunk, seams and straight cell edges, holes in the land, odd props, wrong grounds, things that simply
  look wrong. Each finding records the picture, the pose, the rooms in view and the layer (`--hide` tells which one
  draws it). Then: group the findings by cause, trace each group to its rule, file or data (a found.json entry, a hand
  entry, a code bug), propose the fix, and give the user a review sheet. The room reading (R.5) feeds it: a room's
  reading says what should be there, the picture shows what is. Kept as a baseline, so a later sweep diffs against it
  (the batching's look change, a bake). Prepared before then, cheaply: the pose grid and the anomaly checklist.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18); T.12 = pick_tests, T.15 = TEST.6/8, T.19 = TEST.7
