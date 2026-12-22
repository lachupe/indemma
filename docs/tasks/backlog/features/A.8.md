---
id: "A.8"
kind: "feature"
status: "superseded"
priority: "P2"
area: "assets"
legacy_id: "A.8"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "6510-6515"
closed: "2026-10-29"
---

# A.8 Elvish city models

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 6510–6515

- **A.8 Elvish city models** (F M · U M · I M · C M) *the user, 2026-10-04*. The elven towns (the Grey Havens, Rivendell,
  Lórien) have no street frontage of their own: TownKit.frontage_for() fell back to the hamlet hovels, which Map
  Analysis is turning off for those regions (FIX.48), so their streets stand bare until this lands. Find (or buy) elvish
  town pieces: house fronts, walls, arches, small towers, lamps, in the muted Tolkien look (graceful, pale stone and
  timber, no fantasy-game glow), CC0 or other licences the user accepts; record them in data/asset-provenance.json and
  add an elvish frontage set to TownKit for the elven regions. Owner: Tools and resources (models and assets).

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
