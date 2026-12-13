---
status: current
checked: 2026-11-26
---
# New-map intake checklist

**For**: taking in a new MMapper export (the nazgum+Faine map of 2026-11-25 landed as package s1125s). Everything below is made from
one map; a new map needs each made again. The automatic part is `tools/preflight.py map-bound` (FEAT.357; `tools/preflight.sh` runs it
in a package right after the found step): it fails, naming the file and the command, for every stamped or keyed file below that is not
of the map. The rest is by hand; do it on the map branch before the package, in this order. (FEAT.359.)

```
python3 tools/preflight.py map-bound --map=$(tools/store_paths.py map)     # what is still not made from this map
```

| # | Step | Files | Command that makes or checks it |
|---|---|---|---|
| 1 | **Rekey** the stored room keys (`mume:`, `fp:`, `local:<sha>:<id>`), including `.gz`, `.tsv`, `.jsonl` | every tracked text file of `data/ src/ tests/ tools/` that names a key | `python3 tools/map_rekey.py --old OLD.xml --new NEW.xml` (report), then `--write`. It records the export in its record file `rekey_state.json` in data/world; a second run with the same `--new` writes 0 files. After a merge that brought lines under the old keys: `--write --again` once. A `tests/` literal that mirrors prompt text is not a key: check `tests/test_room_reading.py` after the write |
| 2 | **Found layer** | `data/overlays/found.json` | the found refresh, [found-and-bake.md](found-and-bake.md); review what the new map changed (11 flagged in s1125s), accept by hand |
| 3 | **Registry rows**: every reading kind has a decision | `data/props/registry.json` | `python3 tools/props_registry.py` lists kinds with no row; `tests/test_props_registry.py` (a few new kinds warn by `data/count_bands.json`, past the band it fails) |
| 4 | **Barrier words** | `data/sides/barrier_words.json` | `python3 tools/barrier_words.py`; `tests/test_barrier_words.py`; preflight checks the keys |
| 5 | **Door reads** | `data/door_reads.json` | `python3 tools/readings_exits.py`; preflight checks the keys |
| 6 | **Area masks, terrain facts**: nothing to do, the bake makes them from the map (release steps 1m, 1t); a look before the bake: `python3 -m bake.step_folders try 1m --work=DIR --map=MAP`, then `try 3l` (1t reads its `layout_elevation` pieces), then `try 1t` | step 1m's `area_mask` pieces and step 1t's `terrain_fact` and `terrain_fact_area` pieces in the store, no file | (the readings' facts are the bake's own step too, `bake/facts/transform_facts.py`) |
| 7 | **Relief**: re-solved WITH `bake.json`'s `relief_with` areas (eoghha-hills) when step 1r refuses it (another area set, or a room this map has not); its map stamp is step 1r's | `data/world/relief.json` | `python3 tools/relief_read.py --area=misty-block ... --also=` (default `relief_with`); preflight runs step 1r's check (`knowledge.relief_problem()`) |
| 8 | **Place readings**: 11 new places read, changed places restamped, the rest listed stale | `data/world/readings/places/*.json`, `data/overlays/readings_places.json`, `STALE_READINGS` of `tests/test_place_reading.py` | `python3 tools/place_reading.py restamp --list`, then without `--list`; a reading that no longer checks goes into `STALE_READINGS` with the reason until it is re-read (a price: big places cost); `python3 tools/readings_places.py`; `tests/test_place_reading.py`, `tests/test_readings_places.py` |
| 9 | **Hand patches** that name a space the rules renamed or no longer find | `data/overlays/layout_hand.json`, `instances_hand.json` and the other hand layers | reject or rename by hand under the new space name (Hobbiton: `space:north-farthing-lane`); a conflicted hand layer goes through `tools/hand_merge.py`, never a hand resolution (FIX.660) |
| 10 | **New rooms join their home**: a room the map adds near a place is drawn in that place (the rule of FIX.660; no ADR yet carries its number), no lone room in a field | the place's layer rows | the place's reading and the arrows check of the package |
| 11 | **House exceptions** for walled buildings that are neither a place nor a model | `tools/place_by_hand/house_exceptions.json` | `tests/test_house_walls.py` (every walled building has an answer or a named exception) |
| 12 | **Gate**: `tools/preflight.sh`, then `tools/quick_gate.sh`; the package's bake and release verify | | [landing.md](landing.md) |

**Merging another player's map into ours** (Faine's into nazgum, 2026-11-25): where the two disagree on an exit's target,
take the version that draws the fewest arrows ("Use the ones that produce the least yellow arrows, if possible", ADR 0097):
an arrow counts where the target is not the neighbouring cell in that direction, and where the target's way back does not
lead back. Fewer wins; a tie keeps ours. A pairing that rests on rooms with different descriptions is dropped as doubtful.
Nothing from the other map replaces ours before the user has decided each category.

Traps seen on 2026-11-25: the rekey ran twice on a merge and swapped moved server ids back (22 files; now guarded by the record in
step 1); `relief.json` solved without its `relief_with` areas failed the bake at step 5 after minutes (preflight now says it first).
