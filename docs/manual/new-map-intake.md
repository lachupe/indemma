---
status: current
checked: 2026-12-15
---
# New-map intake checklist

For a new MMapper export of the same map, prepare a branch and keep the original seed for comparison.
The coordinator controls store publication and the release bake. See [the seed format and merge rules](../current/map-seed.md)
and [store commands](store-and-machine.md#storesh). A different map lineage needs its own matching decision first (ADR 0255).

1. Preserve the pre-import `data/map/` as `OLD_SEED` outside the checkout. Convert an MM2 save when necessary
   with `python3 tools/mm2_xml.py MAP.mm2 EXPORT.xml`. Keep the XML as a named import source in the store's
   `maps/` via `tools/store.sh push --add-map=FILE:NAME`. Record the resulting `data/store.json` change.
2. Run `python3 tools/map_import.py STORE_EXPORT.xml --dry-run` with the stored export's path.
   The importer reads the base named by `data/map/map.txt` and the mapper's required seed rooms.
   Resolve conflicts and missing seed rooms before proceeding. Run without `--dry-run` and inspect the
   seed diff. Exit 3 means conflicts, with local values kept. A store push alone leaves the seed unchanged.
3. Check dependent data in order below. Use `python3 tools/preflight.py map-bound --map=data/map`
   to identify stale inputs. Commit the reviewed seed and dependent changes with the ticket and the user's words.

| # | Step | Files | Command that makes or checks it |
|---|---|---|---|
| 1 | **Rekey** where room keys changed (`mume:` or `mm:`, ADR 0255) | Tracked files under `data/`, `src/`, `tests/` and `tools/` | `python3 tools/map_rekey.py --old OLD_SEED --new data/map` compares seed directories. Review its report before adding `--write`. A refusal means the rooms need matching. After a merge that reintroduced old keys, use `--write --again` only once. |
| 2 | **Found layer** | `data/overlays/found.json` | the found refresh, [found-and-bake.md](found-and-bake.md); review what the new map changed (11 flagged in s1125s), accept by hand |
| 3 | **Registry rows**: every reading kind has a decision | `data/props/registry.json` | `python3 -m bake.props.registry` lists kinds with no row; `tests/test_props_registry.py` (a few new kinds warn by `data/count_bands.json`, past the band it fails) |
| 4 | **Barrier words** | `data/sides/barrier_words.json` | `python3 tools/barrier_words.py`; `tests/test_barrier_words.py`; preflight checks the keys |
| 5 | **Door reads** | `data/door_reads.json` | `python3 tools/readings_exits.py`; preflight checks the keys |
| 6 | **Area masks, terrain facts**: nothing to do, the bake makes them from the map (release steps 1m, 1t); a look before the bake: `python3 -m bake.step_folders try 1m --work=DIR --map=MAP`, then `try 3l` (1t reads its `layout_elevation` pieces), then `try 1t` | step 1m's `area_mask` pieces and step 1t's `terrain_fact` and `terrain_fact_area` pieces in the store, no file | (the readings' facts are the bake's own step too, `bake/facts/transform_facts.py`) |
| 7 | **Relief**: re-solved WITH `bake.json`'s `relief_with` areas (eoghha-hills) when step 1r refuses it (another area set, or a room this map has not); its map stamp is step 1r's | `data/world/relief.json` | `python3 tools/relief_read.py --area=misty-block ... --also=` (default `relief_with`); preflight runs step 1r's check (`knowledge.relief_problem()`) |
| 8 | **Place readings**: 11 new places read, changed places checked, the rest listed stale | `data/world/readings/places/*.json`, `data/overlays/readings_places.json`, `STALE_READINGS` of `tests/test_place_reading.py` | `python3 tools/place_reading.py recheck`; a reading that no longer checks, or whose rooms' facts changed (`tests/test_place_reading.py`), goes into `STALE_READINGS` with the reason until it is re-read (a price: big places cost); `python3 tools/readings_places.py`; `tests/test_place_reading.py`, `tests/test_readings_places.py` |
| 9 | **Hand patches** that name a space the rules renamed or no longer find | `data/overlays/layout_hand.json`, `instances_hand.json` and the other hand layers | reject or rename by hand under the new space name (Hobbiton: `space:north-farthing-lane`); a conflicted hand layer goes through `tools/hand_merge.py`, never a hand resolution (FIX.660) |
| 10 | **New rooms join their home**: a room the map adds near a place is drawn in that place (ADR 0138), no lone room in a field | the place's layer rows | the place's reading and the arrows check of the package |
| 11 | **House exceptions** for walled buildings that are neither a place nor a model | `tools/place_by_hand/house_exceptions.json` | `tests/test_house_walls.py` (every walled building has an answer or a named exception) |
| 12 | **Gate**: `tools/preflight.sh`, then `tools/quick_gate.sh --landing` once; the package's bake and release verify | | [landing.md](landing.md) |

**Merging another player's map into ours** (Faine's into nazgum, 2026-11-25): where the two disagree on an exit's target,
take the version that draws the fewest arrows ("Use the ones that produce the least yellow arrows, if possible", ADR 0097):
an arrow counts where the target is not the neighbouring cell in that direction, and where the target's way back does not
lead back. Fewer wins; a tie keeps ours. A pairing that rests on rooms with different descriptions is dropped as doubtful.
Nothing from the other map replaces ours before the user has decided each category.

Traps seen on 2026-11-25: the rekey ran twice on a merge and swapped moved server ids back (22 files; now guarded by the record in
step 1); `relief.json` solved without its `relief_with` areas failed the bake at step 5 after minutes (preflight now says it first).
