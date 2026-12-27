---
id: "PERF.232"
kind: "perf"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "All four ordered lists per laid-out room match geometry including multiple neighbours and edits. Measure time, retained memory and packed size against existing beside."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare direct seed identity, hill override, multi-neighbour sides, empty and asymmetric sides and changed layouts."
deep_check: "Full-world ordered parity against MapLayout._beside_body and replay layout.beside during walking and startup."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "433b1448-0a78-46f6-8f12-cf87da295a9b", "Codex 01a2af9c, Performance neighbours", "Performance", "Performance neighbours", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"]
landed: "6c1427375b08 2026-12-27"
landed_work: "67915b5f884f"
review: {"reviewer": "Independent review session PERF.232", "model": "Claude Opus 5.6", "day": "2026-12-26", "sha": "d399e7769847", "verdict": "land", "check": ["baked_layout_smoke", "test_baked_layout_pieces.py"], "measured": "All-sides lookup over 30,057 rooms, median of 3 on arch: 882 ms geometry, 136 ms packed; 0 of 120,228 ordered sides different (beside_probe, projected layout)", "remaining": "After the package bake: beside_probe without --layout must give 0 different, plus baked_layout_smoke and the packed-world map smokes. Startup and walking effect not measured.", "source": "storage/topics/performance-check-1226/review-232.md", "topic": {}, "recorded_by": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "landed": "6c1427375b08 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: After the package bake: beside_probe without --layout must give 0 different, plus baked_layout_smoke and the packed-world map smokes. Startup and walking effect not measured.; a review of what landed (1 commit(s) with changes after the judged d399e7769847) \u00b7 planned: measurement \u00b7 All four ordered lists per laid-out room match geometry including multiple neighbours and edits. Measure time, retained memory and packed size against existing beside."
---

# PERF.232 — Keep ordered direct room neighbours by side in the baked layout
## Goal and scope

The user on 2026-12-26 requested “For room neighbours we can use spatial index or grid or also just keep pointers.
Each room keeps pointers to its direct neighbours.” Then “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

Measure direct ordered references to adjacent rooms for each side of the final layout. Use room numbers as stable references within that layout. Keep the existing MapLayout.beside contract. Adjacency differs from exit targets and player knowledge. Run separately from BAKE.207 static wall facts.

Fact and owner: MapLayout.beside and its bake counterpart in bake/layout_py/map_layout.py. Respect map.room_table and town.hillside, ADR 0464 packed columns and local edits.

## Acceptance

- Compare every ordered side list to geometry. Preserve empty sides, multiple contacts, asymmetric results, hill overrides, lifts, frame boundaries and the seed fast path.
- Edits and changed row order cannot serve stale neighbours. A caller changing a returned list must not corrupt later queries.
- Report construction or read cost, retained and serialized size, and repeated lookup CPU. Check impact on startup and movement separately. No persistent format change without proven final-layout parity.

## Validation

Compare synthetic cases and all shipped room sides. Record mismatches by room and side. Preserve direct seed array identity. Measure on Arch before any package work.

## Decisions and evidence

The spatial audit found four lists calculated in layout_emit.room_of. Validate their layout phase before considering export. See docs/plan/performance-track.md and the spatial/game.md study on Arch.

## Handoff / resume

Updated 2026-12-26. Prototype assigned to perf/adjacent-1226 from b067bc51a2. Review and measurements pending.

## Ordered lookup trial on Arch, 2026-12-26

At 33beb6c3a4 on b067bc51a2, 23 checks passed. All 120,228 ordered sides of 30,057 rooms matched final geometry, including 26,183 empty sides, 844 multi-room sides, 87 hill rooms and 665 lifts. Median full sweep 1,200.850 to 193.983 ms. Across check 1,272.969 to 313.970 ms. Two-policy side facts on 1,024 rooms 163.074 to 87.801 ms (one pair). Read with validation 94.797 ms, 862,140 bytes retained. 94,956 references, 860,740 raw or 290,729 compressed column bytes. The map and ground row ranks agree throughout. See spatial/build/adj-godot.log, rank.log and reviewadj.md in the Dec 26 laptop topic. Production integration next, then review and verification. No startup or walk gain claimed.

## Gate at d399e77698, 2026-12-26

perf/adjacent-1226 @ d399e77698478306328cd1d3c1ecf6cc1665e496, pushed. Before the merge: production probe on Arch at 6c1427375b with a projected layout, 120,228 sides, 0 different, checks=15 failures=0, full lookup pass about 0.83 s before and 0.13 s after (spatial/build/adj-prod-godot.log). Then origin/main 28ba318a07 merged cleanly (c974b18b0c); 99 affected Python tests passed on Arch. The landing gate at c974b18b0c failed architecture_smoke: private_reach, the probe and the smoke called MapLayout._beside_geometry. d399e77698 makes both unset layout.neighbours and call beside(); tests/baked_layout_smoke.gd and tools/beside_probe.gd only. Landing gate at d399e77698 on the rented machine: PASSED, 4 Godot smokes, 39 Python modules, needs a bake. baked_layout_smoke ran 60 checks; its two ERROR lines also print on main (21 checks). gdlint and ruff on Arch: nothing new. Merges without conflicts with origin/fix/nb2-base-reds-1226 @ c823b5aa46. Before the bake a packed game refuses the installed world, as it must: minimap_smoke at d399e77698 fails with 'layout.var differs from the packed room order at 10: run the bake'. So map-tier smokes that open the packed world can pass only after the bake. found_fresh_smoke and overlay_compiled_smoke passed before it. Bake steps woken: 3l, 6e, 6w, 8s, 8w, 8, 8o, 8i, 8x, 8g, 8f, 8n, 8t. After the bake check: tools/beside_probe.gd without --layout (every shipped side, not run since d399e77698 changed it), baked_layout_smoke, the map smokes, layout.var about +288 KB with neighbour_starts and neighbours, other layout tables, world cells and room_rows.bin unchanged. The client and the new layout.var must travel together. Unproven: the changed probe has not run; independent review of d399e77698; package and walking effect.

## Baseline and handover check, 2026-12-26

minimap_smoke and props_smoke on main 28ba318a07: minimap_smoke passes, props_smoke fails 7 tree checks. On d399e77698 props_smoke fails the same 7 plus the packed room order refusal, which is also minimap_smoke's only failure. tools/handover_check.sh on Arch at d399e77698: ok, after releasing the branch's file claims.

## Independent review 2026-12-26 · d399e7769847 · Independent review session PERF.232

- reviewer: Independent review session PERF.232
- model: Claude Opus 5.6
- day: 2026-12-26
- sha: d399e7769847
- verdict: land
- check: baked_layout_smoke, test_baked_layout_pieces.py
- measured: All-sides lookup over 30,057 rooms, median of 3 on arch: 882 ms geometry, 136 ms packed; 0 of 120,228 ordered sides different (beside_probe, projected layout)
- remaining: After the package bake: beside_probe without --layout must give 0 different, plus baked_layout_smoke and the packed-world map smokes. Startup and walking effect not measured.
- source: storage/topics/performance-check-1226/review-232.md
- recorded_by: ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8

## Note 2026-12-27

On the landed bake, main da3e28cd31, rented machine: tools/beside_probe.gd 15 checks, 0 failures; 120,228 room sides compared, 0 different. Reading all sides: geometry 1.22-1.35 s, packed 0.17-0.21 s. baked_layout_smoke and minimap_smoke pass on the same commit. Results: arch storage/rented/results/main-1227-213239-417470 and main-1227-212607-206967.
