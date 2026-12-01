# Retired sources

Once a source; its positions were applied into the hand layer 2026-10-24 (FEAT.109). Nothing here is read by the client
or the bake (`.gdignore`: Godot does not import the folder).

The user, 2026-10-24: "Well, i think we shoukd retire the tools and files. Move them to readings, as "once this used to be
a source". And the pisitions, where they are still "in kraft" apply them into hand layer. Where there is newer hand
layer, do not apply. Literally, just take yhe positions and use them. No need to keep extra processig layer."

| File | Was | Now |
|---|---|---|
| `pandora.json` | shipped layer by tools/pandora_place.py from data/world/pandora_match.json (27 spaces, 2255 rooms) | its lines are data/overlays/layout_hand.json's, evidence "from Pandora 2015 (pandora.json, retired 2026-10-24): ..." |
| `readings_ways.json` | shipped layer by tools/readings_ways.py from data/world/readings/cloud/moria-ways/ (316 rooms, over pandora.json) | lines of the hand layer, evidence "from ways reading C031 (readings_ways.json, retired 2026-10-24): ..." |
| `pandora_surface.json` | shipped layer by tools/pandora_place.py (pandora_surface.py), 5 rooms of the world | lines of the hand layer, "from Pandora 2015 (pandora_surface.json, ...)" |
| `tools/readings_ways.py`, `tests/test_readings_ways.py` | the writer of readings_ways.json and its test | once a source; not run |
| `apply_into_hand.py`, `dump_layers.gd` | the one-off that wrote the lines into the hand layer (how, in its docstring) | the record of the move; not run again |

A field the hand layer already set was not written (the hand's newer word wins): Sloping Corridor's 31 rooms one cell
west (MAPEDIT.45 round 4), A Steep Slope's 9 rooms (MAPEDIT.50), Sloping Tunnel 8624 out of the Zaugurz Outpost
(MAPEDIT.55), a size of 16104795. Bare values (elevation, region, sky ...) name their origin in the room's `note` where
no other layer gives the room a note. Kept working with these files as their record: tools/pandora_place.py (drafts,
place readings, --check of pandora.json here; it refuses to write it), tools/readings_cloud/ (the Moria ways check;
make_items.py reads pandora.json here). data/world/pandora_match.json stays: the bake and the readings tools read it.

`places/under-the-causeway-1286948.json` (2026-10-27): the place reading of space:under-the-causeway, which MAPEDIT.105
(the user, 2026-10-25: "a hut right before the bridge") rejected: its four rooms stand under the causeway's spans as
world rooms. Kept as a record; nothing reads it.
