---
id: "FEAT.313"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: c68d5a388 (2026-11-19) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.313 — People's paved floors: dwarven tiles, one culture-floor rule (Elves' paving joins it)
## Goal and scope

The user, 2026-11-18, after the roads round: "we likely need dwarven tiles, esp for the cities." Dwarven places (culture
`dwarven`: MaterialRule.CULTURE_MASONRY already gives them worked stone) draw their paved floors and streets in dwarven
tiles: large squared cut stone, dark, fine joints. Today only the Elves have a floor of their own, through a game-side
branch (RoomMaterials.dress_elven_floor(), the ground shader's `elven_floor` uniform, GraphicsSettings.elven_floors()).
Make it ONE rule, a paved floor per people: a culture -> floor look table, the Elves' paving its first row, dwarven tiles
the second; delete the elven-only branch. Streets follow (roads-3: the land's way and the room's floor are one stone).

## Acceptance

- Paved floors and streets in dwarven rooms (e.g. the Blue Mountains halls, Thorin's halls) show dwarven tiles, in play
  view and first person; Elven places keep their paving; everyone else unchanged.
- One code path: no `elven_floor` special case left; a contract test forbids per-culture floor branches outside the table.

## Validation

Topic mode (docs/manual/landing.md): one branch, one preview bake if the bake is touched, captures for the user, then
--verify, quick_gate, handover_check, land with --bake-from.

## Decisions and evidence

- The bake decides looks (11-09 rule); the table may live in data/vocab or MaterialRule.
- Texture: check keep/meshy and assets first for a stone-tile picture before making one.

## Handoff / resume

Updated: 2026-11-19 CET
Implemented (round 3, accepted by the user "Land it"): one table src/runtime/rooms/culture_floors.gd, culture -> variant -> look, read through
look_of(); renderer key `culture_floors`. Elves: the paving picture (shader look 1). Dwarves, two looks drawn in the ground shader: `grand`
(look 3, dwarven_grand(): stack-bond squares, inlay lines, the great halls) and `common` (look 2, dwarven_tiles(): straight courses of mixed
rectangles). The bake decides: data/vocab/dwarven_floor_words.json (name words, description phrases; "hall" stays) -> tools/readings_materials.py
writes materials.floor_look (247 grand / 959 common of 1,206 dwarven rooms). Land: road surface `dwarven_tiles`, street_look() STREET_PEOPLE
(elven streets use `white_stone`). Rings of Power is NOT a source for any dwarven look (the user, 2026-11-18). Border course along the walls:
FEAT.317. Pictures: storage/floors313/after3. Preview bake (land, 1040 s) in the scratch folder preview-indemma-floors313.
Next action: the coordinator lands with --bake-from.
