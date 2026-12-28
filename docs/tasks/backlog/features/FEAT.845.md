---
id: "FEAT.845"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Distinct woodland hedges, closed barriers, cheaper far scrub and scenery-backed species only"}
topic_plan: "docs/plan/improving-visuals.md"
fast_check: "foliage_level_smoke and shrub placement checks"
deep_check: "Matched wooded barrier, scrub and berry views with primitive counts"
---

# FEAT.845 — Woodland hedge silhouettes, barrier foliage, scrub distance levels and scenery-backed berry shrubs
## Goal and scope

Request: the user, 2026-12-28, “Do all 4, please. Also study LOD.” The four are woodland hedge variants, bramble and gorse distance cost, three barrier models, and species accuracy in the Berry Field and Rugged Transition.
Outcome: improve shape variety and reduce distant geometry without opening closed sides or moving scenery.
Depends on: FEAT.833 shrub detail, FEAT.736 thorn models. Check the existing PERF.178 distance dial separately.
Constraints: preserve the Light kit, barrier extent, warm and live parity and the user's rule that a growing plant can be a creature. Require independent scenery evidence.

Fact and owner: plant.shrub_detail in ShrubDetail. Keep level.bias in DrawReach.settle.

## Acceptance

- Distinguish fir, mixed and dark woodland masses at lower full triangle cost.
- Keep near bramble and gorse detail and reduce distant cost for all five.
- Preserve closed sides while improving thorn hedge, bramble and undergrowth.
- Check 2412 and 12195 against descriptions. Use only supported static species and preserve unrelated props.

## Validation

Run foliage_level_smoke and barrier_preload_smoke plus focused model and placement checks. Compare geometry across zoom and check matched game views.

## Decisions and evidence

Keep this pass separate from the already submitted scenery bake. Source inventory in storage/trees794/bush-audit/inventory/remaining.md.

## Handoff / resume

Work started 2026-12-28 CET on 8cb3b87a6c. Implementation and measurements pending.
