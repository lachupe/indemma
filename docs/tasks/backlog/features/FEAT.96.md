---
id: "FEAT.96"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
legacy_id: "FEAT.96"
owner: "unassigned"
---

# FEAT.96 — Remodel the Meshy buildings and entrances that look bad in game
## Goal and scope

The user, 2026-10-23, of the Dwarven Guard Tower east of the Blue Mountains gate and the other towers: "get rid of
this all similarly bad models. We have to remodel them from ground up. Remodeling needs to take in consideration
layout, amount of rooms taken, setups, provenance etc."

Every model in the list below is remodelled from the ground up: a new model chosen or generated for the place it
stands for, not a re-finish of the old file. For each one, before anything is made:

- **Layout:** where and how it stands (EntranceModels look, a hand `model` in `layout_hand.json`, a kit piece by
  `rules.json`), which places use it, its footprint and front, what stands round it.
- **Rooms taken:** how many rooms and storeys the place behind it holds, so its size and number of floors fit
  (a tower of one room is no keep; a hold of 124 rooms is no cottage).
- **Setups:** its fitting (`tallest`, `footprint_of`, `height`, `lift`, `angle`), doors and ways in, how it seats on
  its ground, its culture and region.
- **Provenance:** where the old one came from (catalogue, job folder in `keep/`, `data/things/`), what the new one is
  made from, and the prompts or download, recorded as for every model.
- **Making it:** no Meshy remesh for buildings. Either a model at its finished budget straight from generation, or a
  Blender bake from the full original (tower-look `rebake.py`: weld seams, collapse-decimate, fresh UV, Cycles bake of
  colour and tangent normal map). 2048 px for buildings that fill a cell or more. Credits only with the user's yes.

## Acceptance

- Each listed model is replaced, or kept with a stated reason, one line each in this task.
- Off-screen captures in place (tools/world_capture.gd) of the old and the new, shown to the user before landing.
- No installed building model with a median UV island under about 20 px at its texture size, or without the normal
  map its source had.

## Validation

Per batch: the census of the installed Meshy GLBs (tower-look `bulk.py`: triangles, texture, UV islands, normal
map), captures in place, `tools/quick_gate.sh`. NO SLOT is incomplete, never a pass.

## Decisions and evidence

Cause, measured 2026-10-23 (notes: side-session-notes `tower-look-2026-10-23.md`, pictures in `tower-look/`):

- Meshy's remesh (target_polycount 8,000-15,000) drops the source's normal map and re-bakes the colour into
  1,000-6,500 UV islands, about 10 px each at 1024 px: stone blocks become smooth lumps and the colour blurs.
- Kit pieces split from a big community kit get only their share of the kit's one texture: the castle tower
  (Medieval Castle item 3, the small ruined stump of the kit, not one of its towers) had 512 px and 45,000
  triangles, scaled in game to a 15 m tower.
- The game's palette shaders drew no normal maps at all until branch fix/model-normal-maps (2026-10-23).
- The Dwarven Guard Tower (End of the Worn Trail, room 87) gets the kit's round tower meanwhile (fix/model-normal-maps).

The list (installed file, triangles, texture px, UV islands, median island px; "nm" where it has a normal map):

| model | tris | tex | islands | island px |
|---|---|---|---|---|
| props/meshy-entrances/Cave_Door_Lantern_Gate (nm) | 9,964 | 1024 | 2,270 | 15.1 |
| props/meshy-entrances/Entrance_Castle_Keep | 8,007 | 1024 | 3,348 | 13.1 |
| props/meshy-entrances/Entrance_Castle_Tower | 6,949 | 1024 | 1,240 | 19.0 |
| props/meshy-entrances/Entrance_Castle_Wall_Towers | 8,045 | 1024 | 3,340 | 13.1 |
| props/meshy-entrances/Entrance_Ruined_Arch | 10,000 | 1024 | 2,759 | 13.9 |
| props/meshy-entrances/Entrance_Skull_Gate | 8,235 | 1024 | 3,301 | 12.9 |
| props/meshy-entrances/Gatehouse_Door | 12,003 | 1024 | 4,210 | 11.2 |
| props/meshy-entrances/Ruined_Catacomb_Entrance | 12,365 | 1024 | 3,312 | 13.1 |
| props/meshy-entrances/Stone_Archway | 13,779 | 1024 | 2,809 | 13.9 |
| props/meshy-memorials/Durin_Deathless | 4,000 | 1024 | 1,410 | 20.2 |
| props/meshy-memorials/Moria_Bearer | 6,000 | 1024 | 1,277 | 22.0 |
| props/meshy-memorials/Tomb_Wardens_Pair | 9,000 | 1024 | 2,324 | 22.4 |
| props/meshy-memorials/Ulmo_Copper | 5,000 | 1024 | 1,913 | 17.0 |
| props/meshy-moria-gate/Durins_Chimney_Tower | 6,000 | 1024 | 1,586 | 19.2 |
| props/meshy-moria-gate/Durins_Tower | 5,000 | 1024 | 1,373 | 20.7 |
| props/meshy-moria-gate/Graven_Throne | 3,499 | 1024 | 1,677 | 18.2 |
| props/meshy-moria-gate/Moria_Great_Gates | 8,000 | 1024 | 2,254 | 15.7 |
| props/meshy-moria-gate/Moria_Marble_Stair | 4,813 | 1024 | 1,321 | 21.0 |
| props/meshy-singles-b/Single_Archway_Mossy_Slabs | 4,677 | 1024 | 2,289 | 15.7 |
| props/meshy-singles-b/Single_Gate_Ruined_Carved | 8,221 | 1024 | 2,139 | 16.2 |
| props/meshy-singles-b/Single_Ruin_Stairs_Arched | 8,197 | 1024 | 2,497 | 15.3 |
| props/meshy-singles-b/Single_Well_Stone_Roofed | 6,005 | 1024 | 2,021 | 16.4 |
| props/meshy-singles-b/Single_Fountain_Lion_Head | 5,097 | 1024 | 1,321 | 21.0 |
| props/meshy-singles/Single_Footbridge_Stone | 8,334 | 1024 | 2,070 | 16.8 |
| props/meshy-singles/Single_Wall_Stepped_Blocks | 6,252 | 1024 | 1,884 | 18.0 |
| props/meshy-singles-c/Iron_Prison_Cage | 11,864 | 1024 | 5,575 | 8.7 |
| props/meshy-singles-d/Single_Rope_Bridge_Long | 15,431 | 1024 | 4,940 | 14.0 |
| props/meshy-singles-d/Single_Rope_Bridge_Mossy | 8,012 | 1024 | 2,384 | 15.6 |
| props/meshy-stairs/ (all ten flights) | 5,155-10,021 | 1024 | 877-2,469 | 7.5-18.8 |
| town/meshy-dwarven/Blue_Mountains_Hold | 7,863 | 1024 | 1,381 | 23.6 |
| town/meshy-elven/Elven_Lighthouse | 3,636 | 1024 | 1,411 | 21.3 |
| town/meshy-elven/Grey_Havens_City | 7,044 | 1024 | 1,258 | 24.1 |
| town/meshy-elven/Ost_in_Edhil_Ruins | 7,885 | 1024 | 1,183 | 23.1 |
| town/meshy-elven/Rivendell_House | 6,967 | 1024 | 1,367 | 20.5 |
| town/meshy-mannish/Bree_East_Gate_Tower | 12,279 | 1024 | 3,710 | 11.7 |
| town/meshy-mannish/Bree_Village | 12,036 | 1024 | 4,200 | 11.6 |
| town/meshy-mannish/Cozy_Cottage | 16,356 | 1024 | 5,389 | 9.5 |
| town/meshy-mannish/Gabled_Timber_House | 16,191 | 1024 | 4,201 | 11.4 |
| town/meshy-mannish/Medieval_Cottage | 15,854 | 1024 | 1,185 | 18.8 |
| town/meshy-mannish/Moss_Cottage | 16,585 | 1024 | 4,544 | 10.5 |
| town/meshy-mannish/Overgrown_Watchtower | 15,552 | 1024 | 4,539 | 11.2 |
| town/meshy-mannish/Prancing_Pony_Inn | 9,723 | 1024 | 3,458 | 12.0 |
| town/meshy-mannish/Residential_House | 16,648 | 1024 | 2,548 | 16.2 |
| town/meshy-mannish/Stone_Watchtower | 15,478 | 1024 | 4,710 | 10.8 |
| town/meshy-mannish/Timber_Gatehouse (nm) | 10,515 | 1024 | 2,000 | 17.0 |
| town/meshy-mannish/Timbered_House | 15,492 | 1024 | 6,475 | 8.7 |
| town/meshy-mannish/Tudor_Cottage | 16,854 | 1024 | 1,523 | 17.4 |
| town/meshy-shire/ (six of eight: Mossy Hole, Mossy House, Small Hole B, Stone Cottage, Thatched Cottage, Thatched House) | 14,483-16,608 | 1024 | 1,769-6,464 | 6.5-18.5 |

Small room props with the same defect (singles' bones heap, cart, counter, shield, table, hollow tree, chest,
hearth, lantern post, poplar, carpet, chandelier, trapdoor; the weapons) are second in line: they are seen small.

## Handoff / resume

Updated: 2026-10-23
Commit: fix/model-normal-maps
Implemented: the task and the list; the guard tower's interim model.
Validation: none yet.
Next action: decide the order (towers and entrances first) and, per model, read its layout and rooms before choosing.
Blockers / unverified: which models the user wants generated anew (credits) and which taken from kits.
Proposed TODO / changelog text: FEAT.96, remodel the Meshy buildings and entrances that look bad in game.

2026-10-31 (MAPEDIT.231, the user at Before a White Tower 112849: "Dont we have an actual round white tower?"): the only `white_tower` entrance model is Entrance_Castle_Tower.glb, a square stepped keep; a round white tower model is wanted (the round grey Stone_Watchtower.glb stands in meanwhile).

## Merged in 2026-11-17: FEAT.7 (Meshy ruins and castles as instance entrances)

Source record FEAT.7. The entrance models it landed (Entrance_Castle_Keep, Entrance_Castle_Tower, Entrance_Castle_Wall_Towers, Entrance_Ruined_Arch, Ruined_Catacomb_Entrance and others) are rows of the list above, so their front orientation, sizes and ruin classification are decided here. The user's words, verbatim:

- **FEAT.7 Meshy ruins and castles as instance entrances** (F M · U M · I M · C M) *the user, 2026-10-07*: "Some of the
  stair have passageway, it might be a great instance entrance, into some ruins. Also there is a broken castle set, which
  may be used as castles and towers instance entrances". Landed 2026-10-07 (CHANGELOG, folded in by f6e17a94;
  src/runtime/rooms/entrance_models.gd, entrance_models_smoke in the fast tier):
  Landed 2026-10-07 (entrance_models.gd; the castle's tower for every tower that is neither dark nor a lighthouse, the user, 2026-10-07); history in docs/history/todo-done-2026-10.md
  the counts were not taken again after 06fb5b89). Not seen in a picture yet. A dark tower keeps its own built shape:
  the bigger one the user asked for is MAPEDIT.16's item 2.
  - Open questions: are the castle pieces' fronts (assumed +Z) and the models' sizes right in play; is a ruin read only from names (its own, its
    entrance's, its anchor's) too narrow -- descriptions gave false ruins (an inn, a field by a crumbling wall)?

## The user, 2026-10-17

- "We are redoing the whole way terrain is being rendered right now, on the other machine ... entrances heights are being redone." On hold here: the other machine's terrain rework owns it; do not start work on this ticket from this side until that lands.

## Refresh 2026-12-22

The hold of 2026-10-17 is over: that rework of the terrain landed long ago. The list needs one pass against FEAT.659 (one census of models) and FEAT.660 (models built in code) before it is worked.
