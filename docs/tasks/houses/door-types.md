# Houses: the door of each model type (FEAT.271)

Measured once per type, from orthographic elevations at the size the type is drawn, and cut into a working leaf by `tools/house_models.py`. The limit is `tools/gem_spec.py`'s: a door at least 1.0 m wide, a gate at least 2.0 m. *Set back* is how far the door's wall stands behind the model's front edge.

## Cut: a working leaf

| Type | Drawn longest side (m) | Door width (m) | Height (m) | Sill (m) | Meets the limit | Set back (m) | Wave 1 uses | All waves |
|---|---:|---:|---:|---:|---|---:|---:|---:|
| Old_Mill | 11.2 | 1.76 | 2.78 | 0.18 | yes | pilot | 0 | 0 |
| Small_Cabin | 7.2 | 1.24 | 2.26 | 0.08 | yes | pilot | 20 | 35 |
| Cosy_Hut | 8.8 | 1.36 | 2.50 | 0.08 | yes | pilot | 1 | 2 |
| Boat_House | 10.4 | 1.75 | 2.70 | 0.12 | yes | pilot | 0 | 0 |
| Barn | 11.2 | 2.58 | 1.94 | 0.09 | yes | pilot | 12 | 17 |
| Farmhouse | 11.2 | 2.05 | 1.90 | 0.06 | yes | pilot | 7 | 9 |
| Hut_Round | 7.2 | 1.32 | 1.65 | 0.03 | yes | 0.34 | 1 | 4 |
| Dunland_Round | 8.8 | 1.09 | 1.65 | 0.04 | yes | 0.51 | 0 | 1 |
| Tudor_Cottage | 8.8 | 1.85 | 2.70 | 0.20 | yes | 0.63 | 1 | 1 |
| Village_Timber | 10.4 | 2.20 | 3.00 | 0.03 | yes | 1.29 | 18 | 29 |
| Timbered_House | 10.4 | 1.40 | 2.75 | 0.06 | yes | 2.23 | 14 | 19 |
| House_Ruined | 10.4 | 1.40 | 2.45 | 0.05 | yes | 2.01 | 4 | 14 |
| Dark_Chapel | 12.8 | 1.94 | 3.80 | 0.20 | yes | 1.22 | 0 | 0 |
| Small_Shed | 7.2 | 2.10 | 3.05 | 0.10 | yes | 0.68 | 6 | 11 |

## Not cut, and why

No door was painted, moved or invented on these.

| Type (piece) | What the model has | Why it is not used for an ordinary house |
|---|---|---|
| Hut_Lean_To (`made_hut_lean_to`) | no door: an open frame of poles on its gable | no painted door |
| Cozy_Cottage (`entrance_cozy_cottage`) | windows on all four ground-floor walls | no door at all |
| Medieval_Cottage (`entrance_medieval_cottage`) | arched door 2.9 x 3.3 m | 12.9 m tall at a cottage's footprint: a narrow town tower, not a cottage |
| Gabled_Timber (`entrance_gabled_timber_house`) | a door about 1.0 m wide | 24.5 m tall at a hall's footprint |
| Bree_Row (`urgent_town_house_bree_row`) | a door in its gable | a terrace house: its long walls are cut away to stand in a row |
| Dunland_Long (`next_dunland_longhouse`) | door 1.18 x 1.3 m at 11.2 m | 1.3 m high, under a figure (about 1.7) |
| Farmstead (`mapedits_farmstead_mannish`) | a yard with a stone wall round it | the door stands behind the yard wall, no way to the doorstep |
| Stables (`mapedits_b_stables_wooden_hamlet`) | a fenced group of buildings | the same: no door on the group's edge |
| Barn_Collapsed (`desolation_models_barn_collapsed_timber`) | an open gable, its leaf already hanging open | a ruin with no shut door to cut |
| Burned_Shell (`desolation_models_house_burned_shell_dunlending`) | a burned-out doorway | no leaf left: it would stand as an open doorway |
| Watermill_Ruined (`icons_watermill_ruined_stone`) | a dark door 1.4 m wide | its sill stands 1.9 m up on the mill's plinth, with no steps |
| Watermill_Town (`assets/nature/fantasytown/watermill.glb`) | a water wheel only | not a building |
| Windmill_Broken (`mapedits_windmill_post_mill_broken`) | a plank panel about 0.5 m wide | under the limit, and raised off the ground |
| Hythe_Boathouse (`icons_hythe_boathouse_elven`) | door 1.1 x 1.9 m | sill 0.85 m up; elven only (`Boat_House` serves) |
| Temple_Ancient (`mapedits_temple_ancient_stone`) | door 1.7 x 2.35 m | its wall stands 6.6 m behind the model's front, inside the rock; a temple is held for the user's choice |
| Towers (`ks2_tower_small_*`, `mapedit_roofless_watchtower`) | not measured | the tower picks' own path; towers are held out of the waves until their doors are measured |

Elevations and open-door renders are working files of this pass, outside the repository.
