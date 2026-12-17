# 0265 — The map is our own text seed in git; MMapper's export is an import into it
Status: accepted
Date: 2026-12-05   Decided by: the user via the coordinator
Tags: map, mmapper, bake, architecture, store   Tickets: FIX.927, FIX.928

## The user's words
> We just need to edit our seeded database. No need to have this extra file

Asked whether the seed should be text in git or the local database:
> May be both, but we need a single source of truth

Earlier (ADR 0255): "Well, this will also change when we "seed" the map data soon. And it will be internalized."

## Context
The bake and the client read MMapper's XML export from the store checkout (maps/<current.txt>), and corrections of the map's own
exits were to live in a table beside it (FIX.927's proposal, data/overlays/exit_corrections.json), read by both languages over the
export. Two sources of one fact: the export, and the table that corrects it. ADR 0170 already says the map belongs to Indemma.

## Decision
- The map seed, `data/map/` in git, is the one source of truth for the rooms and their exits. Plain text, one file per block of
  1,000 MMapper ids (`rooms/NNN.txt`, a room's file never changes), each room a block keyed by its RoomKey (ADR 0255), one field
  and one exit line per line; `map.txt` (MMapper's version, view position, the `base` export last imported) and `markers.txt`.
  Format: docs/current/map-seed.md. Byte-stable: the write of a read is the same bytes.
- A map edit is an edit of the seed, in a commit whose message carries the ticket and the user's words. Our own facts about an
  exit that MMapper has no word for are lines of our own on it (`door_kept`).
- One reader a language: bake/map_seed.py (bake/mapxml.py makes the bake's views from it) and MapSeed
  (src/shared/map/map_seed.gd, through MapCatalogue.load_map()); a parity fixture holds them alike
  (tests/fixtures/parity/map_seed*, tests/test_map_seed.py, tests/map_seed_smoke.gd). The local piece store (ADR 0256) is derived
  from the seed by the ingest, never edited.
- MMapper is an import, never a second source: tools/map_import.py is the only reader of MMapper's file. A re-import merges three
  ways, room by room and field by field, against the export last imported (map.txt `base`, kept in the store): what only MMapper
  changed is taken, what only we changed is kept, what both changed is a conflict, reported, ours kept; never overwritten
  silently. bake/map_seed.py export_xml() writes the seed back as MMapper's XML, byte for byte the export it was imported from
  until it is edited, so MMapper can load our map.
- The records that still stamp the map by its file's digest (data/world/*.json `map.sha1`, the relief reading, the readings'
  headers; ADR 0255 lists them, they only shrink) take the digest of the export the seed was imported from (map.txt `base`, kept in the store;
  bake/map_seed.py map_digest()): an edit of the seed leaves them standing, a new import moves them. An edit is
  seen where change is now detected, at the input: the bake's freshness hashes the seed's files, the ingest puts the pieces it
  changes. No new code stamps the map.

## Why
"we need a single source of truth": a correction table over an export leaves two; edits of our own text are reviewable, diffable
and merge like code, and each language reads the same text.

## Consequences
- bake/planes_faces.py load_descs() read no room's words since the 2026-11-25 export (its pattern wanted `name` last); it
  reads them from the seed now: the planes see the descriptions again at the next bake (the one intended change of what the
  bake reads, besides the FIX.927 edits).
- FIX.927's table (data/overlays/exit_corrections.json) is not made; its rows are seed edits (the 4 drops, the 32 Thorny Brush
  `door_kept` faces). FIX.928's door rule reads `door_kept` when it lands.
- map.conf, bake/paths.py map_path() and the client's default map are the seed (res://data/map in a release's world pack).
- The hand layer's `no_exits` field, its 4 entries and LayoutPipeline.drop_no_exits() are deleted: those exits are gone
  from the seed (FIX.927), one owner. The per-file map stamps go with ADR 0255's open item.

## Sources
FIX.927, FIX.928; storage bake-model/R2-S.md (the seeding worker's findings and proof); ADRs 0170, 0255, 0256.
