---
id: "LEGACY-mmapper-weather-state"
kind: "feature"
status: "done"
priority: "P2"
area: "The weather session's open items"
legacy_id: "LEGACY-mmapper-weather-state"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6527-6534"
---

# `MMapper.Weather.State`

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6527–6534

- **`MMapper.Weather.State`** (sky, fog, light as sun/moon/dark/artificial, darkness, `exposed`,
  `lastOutdoor`, `source`). It needs:
  - a `light` signal on GameObserver and a builder in `FrontendMessages.cpp`;
  - the `NUM_GMCP_*` bumps, TestFrontend tests and a spec section.

  `MumeXmlParser::parseGmcpCharVitals` collapses sun and moon light into "lit", and a `" "` weather
  and a null one both into NICE; the package must keep them apart. `_set weather` and `_set fog`
  come through as `source: override`, with a test.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
