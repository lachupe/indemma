---
id: "PERF.232"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "All four ordered lists per laid-out room match geometry including multiple neighbours and edits. Measure time, retained memory and packed size against existing beside."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare direct seed identity, hill override, multi-neighbour sides, empty and asymmetric sides and changed layouts."
deep_check: "Full-world ordered parity against MapLayout._beside_body and replay layout.beside during walking and startup."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "433b1448-0a78-46f6-8f12-cf87da295a9b", "Performance neighbours"]
stage: "in-progress"
branch: "perf/adjacent-1226"
worktree: "perf-neighbours-1226-ee03f7"
stage_note: "Laptop worker continues Codex's branch"
assignment: {"session": "433b1448-0a78-46f6-8f12-cf87da295a9b", "name": "Performance neighbours", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-neighbours-1226-ee03f7", "branch": "perf/adjacent-1226", "started": "2026-12-26T19:27:52Z"}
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
