# Houses: who draws them, and the parts they are made of

FEAT.633. The user, 2026-12-21, on the systems that draw a house: "This is actually quite scary". One system is the
goal: the plan and the placement are generated, the visible parts are authored meshes on one set of sockets.

## Who draws a house

`python3 tools/house_drawers.py` reads the baked world and counts every drawer by places and rooms.
`tests/test_house_drawers_ratchet.py` holds the old ones to `tests/house_drawers_ratchet.json`: their numbers only fall,
and "everywhere" is reached when they are 0. A building with a model outside and rooms inside is two places, one for each view.

| Drawer | Code | Draws | Replaced by |
|---|---|---|---|
| `kit_crown` | `house_kit_crown.gd` build | storeys and roof of a planned building | stays: the target |
| `kit_portal`, `kit_street`, `standing` | the same, `sentry_box.gd` | one house in the land, a city in small, sealed street houses, the sentry | the kit's plans and parts |
| `roof_older` | `map_roof.gd` lids over wall-kit rooms | the roof of any other building | a plan and the parts below |
| `hobbit_hill`, `icon_hobbit` | `smial.gd`, `smial_model.gd` | a hobbit home in place, or at its way in | the generated hill with an authored `arch_front` |
| `icon_code` | `portal_icon.gd` build_house, build_hut, build_cabin, `town_model.gd` | a place seen from outside that has no model | the place's own plan, or a sealed design |
| `legend_home` | `legend_house.gd` | a named player's home by its street | a sealed design |
| `rooms_small` | the rooms themselves, small | a building's rooms in place, without a roof | a plan at the frame's scale |
| `roof_model`, `icon_model`, `row_model` | whole named models | a house, a way in, a row beside the way | nothing until the parts beat the model side by side |
| `roof_stays`, `icon_stays` | as above | orcish and troll places, forts, crypts, tree homes, tents, hives | nothing: not houses |

Caves, mines and ships are in no row. The wall kits under the older lids keep their dwarven, elven, Numenorean and orcish meshes. Their
placement moves to the plan. `--json=FILE` writes every place with its rooms, people, building type and frame.
