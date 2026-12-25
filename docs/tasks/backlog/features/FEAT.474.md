---
id: "FEAT.474"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.474 — One catalogue for every building model: TownKit and SmialModel house files get imported_pieces rows (FIX.797 3c-2 B)
## Goal and scope

The models a building's look draws come from three catalogues: data/props/imported_pieces.json (NatureKit, the pool
bake/model_pool.py and DoorLook.pieces_of() read), TownKit's own pieces and SmialModel's (data/props/hobbit_holes.json).
FIX.797 step 3c made one hash pick every building model (model_pool.pool_pick()) and made the rules name looks, not models;
the pools themselves stay split. This ticket gives every house file one row in the one catalogue, so a look's pool is one
list wherever it is drawn. Under FEAT.399's topic (retire the old kits; TownKit's pieces are among them).

Fact and owner: building.pool_pick (bake/model_pool.py:pool_pick; pieces_of() reads imported_pieces `entrance.looks`).

Measured 2026-12-03 (origin/main + FIX.797 3c-1):
- data/props/rules.json appearances: 127 name an imported piece (`piece`, 104 distinct), 5 a TownKit piece (`town`:
  house timber meshy_timbered_house, house timber_cozy meshy_cozy_cottage, hut timber hovel, barn timber cubby, stable
  timber woodshed), 3 a SmialModel house (`smial`: house shire hobbit_dome_hole, shire_hole new_hobbit_hole, shire_stone
  new_hobbit_stone_cottage).
- bake/side_houses.py PICKS: 6 of its 9 row files have no imported_pieces row: town/meshy-shire/Hobbit_Stone_Cottage,
  Hobbit_Thatched_House, Hobbit_Small_Hole_B, Hobbit_Mossy_House; town/meshy-elven/Elven_Cottage, Elven_House.

## Acceptance

- Every `town` and `smial` appearance names a look whose pool (imported_pieces `entrance.looks`) holds its model; the
  appearance keys `town` and `smial` are gone for houses.
- side_houses PICKS become looks (town_row_<people>) picked through model_pool.
- TownKit and SmialModel read their house files' sizes from the one catalogue (or are deleted for houses, FEAT.399).

## Validation

tests/test_model_pool.py (every look a rule names has an installed model); the props and side bakes' gates; a release
bake and the frontage houses' pictures (the 13 rooms of FIX.797 3c's variant list as a start).

## Decisions and evidence

- The Coordinator, 2026-12-03 (FIX.797 3c-2): option A tonight (props_bake.frontage_look reads building.pool_pick, one
  hash), this unification filed as its own ticket, P2.

## Handoff / resume

Updated: 2026-12-03 (FIX.797 session)
Commit: none
Implemented: nothing; filed.
Validation: none yet
Next action: measure each TownKit/SmialModel house file (tools/gem_spec.py) and write its imported_pieces row.
Blockers / unverified: whether TownKit's loaders can read imported_pieces without FEAT.399's retirement first.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
