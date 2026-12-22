---
id: "T.11"
kind: "feature"
status: "superseded"
priority: "P2"
area: "tests/tooling"
legacy_id: "T.11"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "5883-5889"
closed: "2026-10-29"
---

# T.11 `room_signatures` loads no land

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 5883–5889

- **T.11 `room_signatures` loads no land** (F H · U M · I H · C S) *found by perf, 2026-10-02*. `tests/room_signatures.gd`
  loads through `MapReportTool.load_map`, where `has_land()` is false, so "signatures byte-identical" says nothing about
  land-dependent behaviour: easing, land spans, faces against the land, footprint blends. Several landings of
  2026-10-01/02 cited it for land-aware code (Architecture's R.2 parts also had ground_edges_smoke and captures). Until
  a land-loaded check exists, a land-aware change cites one (captures, ground_edges_smoke, perf's land-loaded probe).
  Done in part (2617ef30): `tools/land_signatures.gd`, the check with the land loaded (a map-tier smoke). Since 0b683e36
  room_signatures loads the land too. Left: re-check 2026-10-01/02's land-aware landings with it.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; superseded by FEAT.134 drafts (TEST.1-18); T.12 = pick_tests, T.15 = TEST.6/8, T.19 = TEST.7
