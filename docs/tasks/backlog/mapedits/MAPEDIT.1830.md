---
id: "MAPEDIT.1830"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Patchy damp cellar, mottled mortar laboratory and seeping cracks in the hall. Preserve exits and beams."}
topic_plan: "self"
fast_check: "Compare wall and opening coverage, hidden links, collision and materials for all three rooms."
deep_check: "Check whole rooms and approaches on matching world data after review."
---

# MAPEDIT.1830 — Tharbad sewers — damp and cracked walls in the Muddy Cellar, laboratory and assassins’ hall

## Request

User “So how is sewers work going? Send tasks to the House Kit New and High Worker. High worker is running on high effort.” Earlier wall question relayed on the board ba0cfbff85b6 “Do we have clothing for the walls - it is a sewers after all? New walls? new other features?” User “Use the house kit worker sessions for all implementations. Give it full and strict execution plans, review its work. You are the architect!”

## Acceptance
- Show cracks and patchy damp in 93650, mottled mortar in 93834 and seepage in 11639.
- Preserve all hidden entrances, wall coverage, fixtures and walkable routes.

House Kit New owns only this wall pass. Read the actual room descriptions and the corrected survey in storage/topics/tharbad-30/sewer-walls/census.md. Use current approved House Kit surfaces and details. Follow the ban on adding legacy city or hewn wall kits in board alert cdb8ef7ab0d9. No new use of the old wall kit code, no whole-room generic mould substitution. Confirm exact before values against the retirement work before authoring. Never leave a wall uncovered.

| Room | Before survey | After | Unchanged southwest x y level, 1 × 1 |
|---|---|---|---|
|93650 Muddy Cellar|plain old stone|patchy damp, cracks and local mould on existing masonry|229.5 −186.5 2|
|93834 Small Laboratory|plain Fornost stone|scattered discoloured mould patches on mortar, southern shelf clear|228.5 −188.5 2|
|11639 Hall of the Assassins|plain Fornost stone|narrow damp trails from hairline cracks, preserve oak beams, no mould coating on walls|230.5 −189.5 0|

Keep the Muddy Cellar's south route and hidden ceiling link, the laboratory's concealed east doorway, and the hall's three horizontal ways and both vertical ways clear. Do not mark the locations of hidden exits. No room moves, altered exits, collisions, lighting or changes to walking space. Keep existing treatments of 11617, 11618, 11673 north, 11674 south and 11620 intact. Coordinate with the wall retirement owners. Do not touch the city branch or cellar 116475. Defer any new shared mechanism or asset needing a design decision and report its precise gap.

## Validation

Capture rooms: 93650, 93834, 11639

In a dedicated worktree from origin/main (96c9af944921865f65922f6c7868a0ac50fb631a at assignment), inspect existing and queued wall replacements first. If safe, implement only the three room finishes through supported House Kit inputs. Compare exact sides before/after, fixture clearance, concealed flags, count, scope and material coverage. Test that the surface is present and does not invade any opening. Keep rollback isolated to this ticket. Share a pushed SHA, diff summary, named fast checks and any conflicts with Tharbad reshaping for architect and independent review before Godot. No package changes, independent bake or captures. Later use one combined set of whole-room and approach views on matching data. Search only inside ~/mume, never whole home or disk.

## Note 2026-12-31

31 Dec architect decision on edd2423eb554. Approved three original standalone wall details and two to four placements per room through the existing single-piece path. No new wall kits. House Kit New owns implementation per 45ebb82fd054. Review before Godot, first looks after shared bake.
