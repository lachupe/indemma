---
id: "FEAT.845"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Improving visuals track"
verification: {"scenario": "Distinct woodland hedges, closed barriers, cheaper far scrub and scenery-backed species only"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "foliage_level_smoke and shrub placement checks"
deep_check: "Matched wooded barrier, scrub and berry views with primitive counts"
review: {"reviewer": "sidefinal", "model": "gpt-6-luna", "day": "2026-12-28", "sha": "82aa181aa2d3", "verdict": "land", "check": ["test_side_variants.py", "side_draw_smoke", "barrier_preload_smoke", "cover_plan_smoke", "scrub_levels_smoke"], "source": "<storage>/trees794/zoom/nb42.md", "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc", "Improving visuals track"]
stage: "handed-over"
branch: "feat/side-woods-nb4-1228"
worktree: "mume3d-woodnb4-1228"
stage_note: "82aa181aa2 supersedes af1f16e5a3. 6bd69ee953 merged retaining plots and saplings. 16 Godot and 43 Python modules passed plus 145 side tests. Verify after bake on 116143 W, 2222 E/S, 116170, 2412 and 12195."
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "Improving visuals track", "machine": "archalpha", "worktree": "mume3d-woodnb4-1228", "branch": "feat/side-woods-nb4-1228", "started": "2026-12-28T06:45:43Z"}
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

## Independent review 2026-12-28 · 5c74387b08f5 · forestfinal

- reviewer: forestfinal
- model: gpt-6-luna
- day: 2026-12-28
- sha: 5c74387b08f5
- verdict: land
- check: scrub_levels_smoke, barrier_preload_smoke, cover_plan_smoke
- source: <storage>/trees794/zoom/forest2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-28 · 48f978abc735 · forestfinal

- reviewer: forestfinal
- model: gpt-6-luna
- day: 2026-12-28
- sha: 48f978abc735
- verdict: land
- check: scrub_levels_smoke, far_levels_smoke, barrier_preload_smoke, cover_plan_smoke
- source: <storage>/trees794/zoom/forest2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-28 · af1f16e5a35c · sidefinal

- reviewer: sidefinal
- model: gpt-6-luna
- day: 2026-12-28
- sha: af1f16e5a35c
- verdict: land
- check: test_side_variants.py, side_draw_smoke, barrier_preload_smoke, cover_plan_smoke, scrub_levels_smoke
- source: <storage>/trees794/zoom/side2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-28 · 82aa181aa2d3 · sidefinal

- reviewer: sidefinal
- model: gpt-6-luna
- day: 2026-12-28
- sha: 82aa181aa2d3
- verdict: land
- check: test_side_variants.py, side_draw_smoke, barrier_preload_smoke, cover_plan_smoke, scrub_levels_smoke
- source: <storage>/trees794/zoom/nb42.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc
