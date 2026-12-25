---
status: current
checked: 2026-12-06
---
# The map seed

The map is our own text in git, `data/map/`, the one source of truth for the rooms and their exits (ADR 0265). MMapper's export is
an import into it, never a second source. The local piece store (ADR 0256) is derived from the seed by the ingest.

## Files

- `map.txt`: `type`, `version` (MMapper's format version), `position x y z` (MMapper's view), `base <store path>` (the export the
  last import read; the importer merges a new export against it).
- `markers.txt`: MMapper's infomarks, a `marker` block each: `type`, `class`, `angle`, `pos1 x y z`, `pos2 x y z`, `text`, indented
  two spaces; a blank line between blocks. Positions are MMapper's hundredths of a room.
- `rooms/NNN.txt`: the rooms whose MMapper id // 1000 is NNN, in id order, a blank line between rooms.

A room's id never changes (ADR 0255), so a room never moves file. Areas are editable fields and lopsided (2,071 rooms in the Old
East Road), so the blocks are by id, not by zone. Rooms of one place were mapped together and have near ids: an edit of a place
touches one or two files. New rooms take the next free id, in the last block.

## A room

    room mume:8494939
    id 0
    name Vig's Shop
    fingerprint e714b6ccaf4e
    area the Blue Mountains
    terrain CITY
    coord 25 -35 0
    mobflag SHOP
    exit north
      to 3
      exitflag DOOR
      doorflag HIDDEN
      doorname bushes
    description
    |The lowest level of the city begins here, where the houses and parks of the
    |upper areas give way to business and government.
    |

- `room <RoomKey>`: `mume:<server id>`, else `mm:<MMapper id>` (ADR 0255).
- A line is `<tag> <value>`, or `<tag>` alone for an empty value. A value holding line breaks is `<tag>` and one `|<line>` per line
  of it, the last after its final break ("a\nb\n" is `|a`, `|b`, `|`).
- `id`, `name`, `fingerprint` are MMapper's attributes; `coord x y z`; every other room tag is a text field in MMapper's order
  (area, align, light, portable, ridable, sundeath, terrain, mobflag, loadflag, description, contents, note).
- `exit <direction>`, then its lines indented two spaces: MMapper's `to` (a target's MMapper id, in order), `exitflag`, `doorflag`,
  `doorname`, and our own:
  - `door_kept <why>`: this face's DOOR stands although the way back has none (FIX.928's exception; FIX.927, the Thorny Brush).
    The readers keep our own lines as the exit's fields (MapCatalogue: the exit's `fields`; bake/shared/mapxml.py raw_rooms: `more`).

The write of a read is the same bytes; the readers refuse anything the writer would not write.

## Who reads it

- Python: bake/shared/map_seed.py; bake/shared/mapxml.py makes the bake's views (rooms_of, read_map, raw_rooms, hidden_ways) from it.
- GDScript: MapSeed (src/shared/map/map_seed.gd) through MapCatalogue.load_map(), one rooms/ file per pool thread, sixteen
  at a time. Only where the game does not take the bake folder's `map.var`, the seed packed by step 8m. It takes it where the
  folder's `manifest.json` names the sum of the seed being read (`inputs`, `arg:map`: `MapSeed.sum`, the formula of
  bake/shared/manifest.py) and the file's own sum (`outputs`, `map.var`), so an edited seed is seen at the next start, before
  any bake, and so is a `map.var` the manifest does not record; a missing or damaged manifest reads the text. The log says why
  the file was left. A step 8m run by hand is taken only after step 9 has written the manifest. A changed rule is not seen: after changing in a checkout the parser or how a word of a
  room or an exit is derived (the door rule, the finished flags), run 8m again (`python3 -m bake.rooms.map_table --out=data/world`,
  4.4 s), or run from the text (`rm data/world/map.var`), before judging the result. In a bake the changed code wakes 8m by itself.
  The manifest's `arg:map` is the land step's, so step 9 refuses a release whose step 8m read another seed than the land step
  (the seed edited while the bake ran): run the bake again.
- Parity: tests/fixtures/parity/map_seed/ and map_seed.json (tests/test_map_seed.py, tests/map_seed_smoke.gd).
- bake/shared/paths.py map_path(), map.conf and the client's default map (res://data/map, in a release's world pack) are the seed.

## Editing

Edit the text, commit with the ticket and the user's words in the message. `bake/shared/map_seed.py export_xml()` writes the seed as
MMapper's XML, byte for byte the export it came from until it is edited, so MMapper can load our map.

The older records that stamp "which map" by a file digest (data/world/*.json `map.sha1`, the relief reading, the readings' headers;
ADR 0255 lists them) take the digest of the base export in the store: an edit of the seed leaves them standing, a new import moves
them. An edit is seen at the input: the bake's freshness sums the seed's files, the ingest puts the pieces it changes.

## Importing a new MMapper export

    python3 tools/map_import.py EXPORT.xml [--dry-run] [--seed DIR] [--base OLD.xml] [--report FILE]

The only reader of MMapper's file. A first import writes the export as it is. A re-import merges three ways, room by room (by
MMapper id) and field by field (a field: an attribute, a text field, the coord, one exit by its direction, a flag list), against
the base export: a field only MMapper changed is taken, one only the seed changed is kept, one both changed differently is a
CONFLICT, reported, the seed's kept. Rooms added and removed alike; markers and map lines whole. Exit 3 when there are conflicts.
It stops on anything the seed cannot hold rather than drop it. Keep the export in the store's maps/ so the next import finds its
base.

### MMapper's seed rooms (FIX.1080)

Every room MMapper seeds its base map with (`seeds` in MMapper's src/map/World-BaseMap.cpp, read by `mmapper_seeds()`: the death
halls and start rooms, which have no way in) is in the map. An import whose result lacks one stops unless `--reference MAP` names
an MMapper XML map holding it: MUME's own map, github.com/MUME/arda (tag 42), which MMapper's build downloads to
`<MMapper build>/map/arda`. The importer then takes the seed room with every room its ways reach that the map lacks (MMapper's own
walk: no hidden door, no NO_MATCH), new ids after the last, placed by the offset of the nearest reference room both maps hold (moved
to the nearest free place where that is taken), each exit to our room of the same server id. `map_import.py --reference MAP` with
no export only adds the missing seed rooms. The 2026-12-11 run added 22 rooms: the Halls of Mandos, the Hall of Orcs, the Frozen
North and the Cosy Room with the Gandalf intro's 18 rooms; the nazgum-faine export never held them.
