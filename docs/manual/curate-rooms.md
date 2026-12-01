---
status: current
checked: 2026-12-01
---
# Curating rooms: edit recipes and lessons

The procedure is skill indemma-curate-rooms (cards, pictures, reuse, then these edits, one block a branch). Each edit
carries its evidence: the room's words quoted, or "ours: ...".

## Edit recipes

- **Props by hand**: data/overlays/readings.json `rooms[key]`: `hand` [{prop, n, evidence, at:[x east, y north] m,
  facing}] (pinned in the room's metres, ignores walking lanes: keep ways out clear; [0,0] is where the figure stands,
  so set centrepieces off it), `suppress` (kinds of the words' props to leave out; it never touches a `hand` item, ADR 0210,
  so a named look in `hand` plus its kind in `suppress` replaces the words' one), `remove` (by id, the words' items only), `place`. Never `add` or `props` to swap one
  kind: either makes the hand layer own the whole room and drops every other kind its words place
  (tools/props_bake.py hand_rooms); use them only for a room whose every prop you list. Edit the file as text: its
  hand lists are one line each; a reformatting dump is a 100-line diff.
- **Looks** (data/props/rules.json kinds): a culture look (`appearances.dwarven`) changes the kind in every room that
  people built, worldwide; a named look (`table:feast`) only where a hand line names it; `facets` choose by words, but a
  kind with facets loses its culture looks unless `cultures` maps them (PropLooks.faceted). Rewrite only the touched
  kinds' blocks (`kind_span` in tools/meshy_kit/install.py). A raised piece takes `dy` (wall lanterns, chandeliers,
  a stalactite hung from the roof).
- **New kinds** need a `draw` row in data/props/registry.json; check the name is not an alias already
  (`armour_stand` is one: the new kind became `armour_display`). Flag sets there (`mob:RENT` inns, `mob:SHOP`...) put a
  kind in every room of a map flag.
- **Murals**: a picture in tools/murals/install.py ART (then run it), a look in the `mural` kind's appearances,
  the room in its `facets.rooms`, and data/props/murals.json `walls[key]` (medium, cover, height, sides, quote).
  Ceilings: murals.json `ceilings` (RoomCeiling.ceiling_art()).
- **Columns**: `column` (the dwarven look is the square pillar), `n` from the words ("three columns along the north
  wall").
- **Floors**: CultureFloors rows and the floor words (e.g. data/vocab/dwarven_floor_words.json `kinds`).
- **Room size and shape**: a place_by_hand spec (map-edits); only where a room is plainly wrong for its words.

## Lessons from the Blue Mountains (FEAT.285)

- One hall has one floor and one ceiling, around what stands in it too (the user, of the cavern's towers).
- Natural formations stand as an ensemble in a room that looks like a cave, or not at all; never one lost stalagmite. Read the
  whole sentence: Felak Mahal's are "carved masterfully into statues", not plain stalagmites.
- A ceiling or floor picture must tile: check its opposite edges before installing it.
- A new rule changes nothing until the data file it writes is regenerated and checked (the floor kinds landed unseen).
- tolkiengateway.net refuses automated fetches; use the rooms' words and known canon.
