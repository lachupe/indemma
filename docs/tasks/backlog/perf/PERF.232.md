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
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "in-progress"
branch: "perf/adjacent-1226"
worktree: "mume3d-adjacent-1226"
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-adjacent-1226", "branch": "perf/adjacent-1226", "started": "2026-12-26T16:37:32Z"}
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
