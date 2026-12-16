---
status: current
checked: 2026-10-30
---
# Map knowledge

What Indemma knows about MUME's rooms beyond MMapper's export, and how that knowledge is made: model readings of the rooms'
texts, the 2015 Pandora map, terrain facts, the relief reading, zone scouting and the found layer that the space rules
leave behind. The bake that turns some of it into land is in [bake-pipeline.md](bake-pipeline.md).

## File map

| Path | Role |
|---|---|
| `tools/room_reading.py` | Room readings: `plan`, `prepare`, `check`, `merge`, `store`, `stale`, `restamp`, `zone`, `runner-args`, `keys` |
| `tools/room_reading_workflow.js` | The runner (a Workflow script): hands batches to readers, keeps no state |
| `tools/place_reading.py` | Place readings: `prepare`, `check`, `store`, `restamp`, `derive` |
| `tools/place_readings_apply.py`, `tools/place_readings_land.sh` | What stored place readings would change, in batches; the batch check and landing |
| `tools/reading_targets.py`, `tools/sides_findings.py` | The rooms worth a sides reading and why; findings checked against neighbours |
| `tools/proofreading_rules_probe.gd`, `tools/proofreading_rules.py` | Today's rules' answers per room; joined with the readings into disagreement classes |
| `tools/readings_*.py` | Generators of the `data/overlays/readings_*.json` layers; `readings_dryrun_*.py` and `readings_stats.py` write reports only |
| `bake/facts/terrain_facts.py` | The bake's knowledge layer (step 1t): facts on rooms' heights from area masks (1m) and `layout_elevation` pieces (3l) |
| `tools/pandora_match.py`, `tools/pandora_place.py` | Pandora rooms matched to MMapper's; an area's first positions seeded from Pandora |
| `tools/pandora_spaces.py`, `bake/tools/pandora_survey.py` | The client's layout ported to Python (place readings use it), a survey of the Pandora map |
| `tools/relief_read.py`, `tools/relief_show.py`, `tools/relief_reading_sides.py` | The relief reading, its pictures, and the readings' side cues for it |
| `tools/room_scout.py`, `src/runtime/session/zone_scout.gd` | Zone scouting: what a player's walk records for the reading |
| `tools/found.gd`, `tools/found_gd/steps/found_tool.gd`, `tools/found_refresh.sh` | The found tool and its refresh |
| `tools/found_gd/layout/found_layer.gd`, `bake/layout_py/found_review.py`, `bake/layout_py/found_fresh.py` | `FoundLayer` (format, matcher, diff); `found_review.py` (review, accept, reject); `found_fresh.py` (freshness and status) |
| `tools/found_gd/layout/rule_settings.gd` | `RuleSettings`: the rules' thresholds and word lists from `data/world/rule_settings.json` |
| `src/shared/map/word_lists.gd`, `data/vocab/room_words.json` | `WordLists`: the drawing's word lists (not a space rule's), compiled once at class load; `src/shared/map/room_words.gd`: a room's one text |
| `tools/found_gd/layout/space_rules.gd`, `src/map/space_rules_*.gd`, `tools/found_gd/rooms/sky_rule.gd`, `src/shared/map/map_layout.gd`, `tools/found_gd/ground/map_elevation.gd` | The dynamic rules (S, K, L, E) |
| `tools/found_gd/ground/terrain_facts.gd` | `TerrainFacts`: a room's ground relief (not the knowledge layer) |
| `data/world/readings/<area>.jsonl.gz`, `index.json` | Stored room readings, one line a room |
| `data/world/readings/sides/` | Stored sides readings, with their own `index.json` |
| `data/world/readings/places/<place>.json`, `places_accept.json` | Stored place readings; the accepted lines |
| `data/world/readings/{prompt,prompt-supplement,sides_prompt,place_prompt}.md` | The current prompts |
| `data/world/readings/lore/<area>.md` | One lore card an area, given to every reader |
| `data/world/readings/proofreading/` | `rule-judgements.json`, `zone-flags.json` |
| `data/world/readings/cloud/` | Cloud sessions' readings: `moria-ways/`, `room-heights/`, `place-readings/` |
| `data/world/readings/ceilings.json`, `place-apply/` | Ceiling proposals; place-reading batch tables |
| `data/overlays/readings_*.json`, `relief_*.json`, `pandora_seed.json`, `places_envelopes.json` | Generated shipped layers |
| `data/overlays/found.json` | The found layer |
| `data/world/{pandora_areas,terrain_facts,terrain_facts_hand,relief,relief_hand,relief_reading_sides}.json` | Areas, facts, the relief reading and hand files (the area masks are step 1m's pieces) |
| `data/world/reading_facts.json` | Readings' facts map-wide, gitignored, made before every bake |

## Room readings

A model reads each room's name, description, flags and exits, with its area's lore card, and writes verdicts with a
quote and a basis (`stated`, `implied`, `context`, `lore`, `guess`). MMapper's flags are hard facts: the tool stamps
them and drops what contradicts them (`normalised`).

- **Prompts.** `prompt.md` (rr-6) for the room reading, `prompt-supplement.md` (rr-6 fields for rooms read earlier),
  `sides_prompt.md` (sd-2), `place_prompt.md` (pr-1). A change is a new version: bump the number in the file.
- **Stamps.** Each stored line carries `key` (`mume:<id>` or `mm:<id>`, the overlay's keys), `text_hash` (12 hex of
  the sha256 of the room's name, texts, flags and exits, kept by `prepare` and stamped by `check` and `store`), and
  `reader` `{model, prompt, date}`. A changed text makes the line stale (`room_reading.py stale`).
- **Coverage.** `index.json` lists per area the rooms, prompts and readers: 29,937 rooms, all rr-6, all
  `claude-sonnet-5-5`. The sides reading holds 10,094 rooms at sd-2.
- **Check.** Key known, hash current, every quote a verbatim substring of the room's own text (whitespace folded),
  basis values known, the prompt version's own rules. `--failed=FILE` lists rooms to read again.
- **Store.** `store` keeps every passing line in `<area>.jsonl.gz` (sorted by key, the newest line of a room winning)
  and rewrites `index.json`; `restamp` rewrites old versions with today's hard facts.
- **Zone pass.** `room_reading.py zone` solves per area one relative height a room from the exits' `rises` and flags
  the rooms whose reading disagrees with the land; its flags are `proofreading/zone-flags.json`.

The client never reads the readings: generator tools turn them into layers, and the bake reads facts made from them.

## Sides, place and cloud readings

- **Sides (sd-2).** Per room one row per side its text speaks of (kind, up or down, where, height, blocked) and one
  `self` row, plus features. `prepare --sides` batches them; `reading_targets.py` picks the rooms worth reading and
  writes `data/world/reading_targets.json`. Stored in `readings/sides/`. Read by `feature_catalogue.py` (which
  writes `data/world/features.json.gz`), `land_features.py` and `sides_findings.py`. The room readings' own `blocked`
  rows feed `side_facts.py` and `readings_sides.py`.
- **Place readings (pr-1).** One reader reads all rooms of one local space: what the place is, each room's setting,
  how each way up or down runs, the openings. `place_reading.py prepare|check|store` stamps the prompt version, the
  bundle's hash (what the rules found), the reader and the day. 547 places are stored.
  `place_readings_apply.py table` sorts what they would change into batches. Rules: only `stated`, or `implied` with a
  quote naming the thing; a hand layer and the sun flag win; a way's `run` is never taken from one reading.
  Accepted rows go into `places_accept.json`, then `readings_places.py` writes the layer.
  `place_reading.py derive` gives `place.runs` rows to `pandora_place.py`.
- **Cloud readings.** Sessions with their own prompts: `moria-ways/` (ways, slopes, regions; reviewed fixes read by
  `readings_ways.py`), `room-heights/`, `place-readings/`.

## Proofreading

1. `./run.sh --headless --no-header --script tools/proofreading_rules_probe.gd -- --map=MAP --out=RULES.jsonl`: for every
   room, the rules' answer on each decisive verdict (sky, indoor, aloft, height, storey, stance) and the branch that gave it.
2. `python3 tools/proofreading_rules.py --map=MAP --rules=RULES.jsonl --out-dir=OUT --judgements=data/world/readings/proofreading/rule-judgements.json`
   writes `OUT/joined.jsonl`, `OUT/classes.json` and `OUT/summary.json`. With `--doc` it also writes the review page into
   `store_paths.reports('proofreading')`. Flag contradictions are counted apart (`flag_errors`).
3. `rule-judgements.json` holds the user's verdict per class, matched by pattern. `readings_skies.py` and
   `town_roofs.py` read `classes.json` and `joined.jsonl` from `store_paths.readings_runs()`.

## The generated layers

Every layer is generated: never edit it by hand, run its tool again. `MapOverlay.DEFAULTS` (`src/shared/map/map_overlay.gd`)
loads them in order ([overlay-layers.md](overlay-layers.md)): found.json, regions, the seeds (pandora_seed,
relief_climbs, relief_scale), readings_sides, _props, _water, _skies, _places, _light, _mist, _ground, _place,
_materials, _ceilings, places_envelopes, readings_climbs, readings.json, layout_hand.json, readings_places_over. A later
layer wins: every reading wins over a seed, and the hand layers (`readings.json`, `layout_hand.json`) win over every
reading below them. Paths are `OverlaySchema.*_LAYER`.

| Layer | Tool | Reads |
|---|---|---|
| `readings_sides.json` | `readings_sides.py` (rebuilt by every release bake) | readings' `blocked` rows, the baked land |
| the props (FEAT.126, FEAT.606; replaced `props.json.gz`) | release step `props` (`bake/props/transform_props.py`): pieces `props_room`, no file | the readings' props, features and exits decided through the props registry and the word rules (`bake/props/word_rules.py`); the overlay lays them after `readings_sides.json` (`Overlay.load(props=)`); the game reads them in `overlay.var` |
| `readings_water.json`, `_skies`, `_light`, `_mist`, `_ground`, `_place`, `_materials`, `_climbs` | `readings_<name>.py` | stored readings; `_skies` also the proofreading `classes.json` |
| `readings_ceilings.json` | `readings_ceilings.py` | `data/world/readings/ceilings.json` |
| `readings_places.json`, `readings_places_over.json` | `readings_places.py` | place readings, `places_accept.json` |
| `places_envelopes.json` | `place_envelopes.py` | `data/world/special_places_briefs.jsonl` (`special_places.py`) and its own hand entries |
| `pandora_seed.json` | split once (2026-11-02) out of `layout_hand.json`, where `pandora_place.py` lines had been folded (FEAT.109); never written since | `pandora_match.json`, `pandora_areas.json` |
| `relief_climbs.json`, `relief_scale.json` (seeds: made from the Pandora-era relief reading) | `relief_read.py --climbs-layer`, `--scale-layer` | `relief.json` |

## Terrain facts

The bake calls these facts its knowledge layer.

`bake/facts/terrain_facts.py` (release step 1t) writes the `terrain_fact` and `terrain_fact_area` pieces of the store: facts about rooms' heights per area of
`pandora_areas.json`. A fact has `id`, `kind` (`rise`, `storey`, `peak`, `valley`, `river`), rooms `a` and `b`, `value`
in world units, `sigma`, `source`, `evidence`, `rev` and `area`.

- Sources: `room_desc` (the bake's `slope_cues()`, name lifts, word lists, and MapElevation's word records from
  step 3l `layout_elevation` pieces; sigma 1.5). Pandora gives no fact (it seeds positions only, below).
- `data/world/terrain_facts_hand.json` is the user's: `height` pins, `veto` of a fact id, own `facts`. The tool never writes it.
- The readings' facts of every room (`reading_facts()`, area `*`) are the bake's reading facts step on the piece store:
  `bake/facts/transform_facts.py` writes `data/world/reading_facts.json` for the bake's first solve (no `map` stamp, no `rev`; ADR 0256).
- The bake applies an area's facts per its `kind`: a `local_space` area's rooms leave the land; a `surface` area is
  solved again from the hand's lines and the word facts, starting from the first solve with the readings in it
  (`bake/land/knowledge.py`, `area_solve.py`). The readings pass holds only the river channel: no area is held from
  the readings. `world.json` `heights.layer.areas` reports it.

## The Pandora map

The user's 2015 Pandora map SEEDS positions, nothing more: it may give a room its first position, and after that
the readings, the hand and the solves move it freely. Nothing holds, freezes, masks, anchors, caps, verifies or tests
against Pandora (the user, 2026-11-01): it gives no fact, its areas hold no room from the readings, and its lines in
the client (`data/overlays/pandora_seed.json`) lie under every reading and hand line. Never a source of rooms. The
relief reading is a reading, not Pandora (below). It is in the store:
`python3 tools/store_paths.py pandora` (`PANDORA_MAP` overrides).

- `data/world/pandora_areas.json` defines each area on MMapper's graph (anchors, ways in, stop rules, a hand list),
  with `kind` `local_space` or `surface` and `draft`. Release step 1m (`bake/inputs/area_masks.py`, FEAT.607) resolves
  each area into its rooms on MMapper's graph alone, as `area_mask` pieces of the store; no bake step reads the Pandora map.
- `pandora_match.py --area=NAME --report [--holdout]` (a tool for the seed layer, outside the bake) pairs rooms (unique texts as seeds, then exits) into
  `pandora_match.json`; it exits 1 when an area that is not a draft is under 70% matched, or an anchor is not matched
  at high through its exit.
- `pandora_place.py --area=NAME --draft --out=FILE` seeds a local-space area's first positions into a file of its own
  (the retired `pandora.json` it once wrote is a record in `data/world/readings/retired/`; `--check` compares with it).
  A seed goes into `pandora_seed.json`, never the hand layer. The surface placers (`pandora_surface.py`,
  `pandora_outdoor.py`, `pandora_grow.py`) were deleted 2026-11-02.

## The relief reading

`tools/relief_read.py --area=NAME --arda=DIR --spaces=FILE --report` reads where each outdoor room of an
area stands between the valley floor and the summit. It is a READING (the room's words against the heightmap), and it
takes nothing from Pandora: its Pandora inputs (`--facts` slopes, `--pandora-order`) were removed 2026-11-02; the
area's room mask comes from step 1m's `area_mask` pieces. It uses three contexts per room and exit: the room's text, a zone
model and the bake's heightmap. It solves heights along the trunk (feet, rivers, trails), then hangs the other rooms
from it and lists the exits that are climbs. Model readings it was given are kept in the output and reused.

- `data/world/relief.json` (misty-block with eoghha-hills, not a draft) is the Misty block's height prior: the bake
  reads it where `bake.json` `facts.areas.<area>.prior` is `relief` (`bake/land/relief_land.py`,
  `knowledge.load_relief`). Without it the Misty Mountains lose some 80 m and their snow; keep it.
- `--climbs-layer` and `--scale-layer` write `relief_climbs.json` and `relief_scale.json`, client layers laid as seeds
  under every reading and hand layer.
- `data/world/relief_hand.json` corrects single rooms. `relief_reading_sides.json` (from `relief_reading_sides.py`)
  gives it the readings' rises.
- `relief_show.py` draws maps and profiles into `store_paths.reports('relief/<area>')`.
- Its rounds also made client rules for cliffs: `MapRoomView.face_look()`, `build_cliff()`, the relief light, and the
  cliff rock in the country's palette. See room-rendering.md.

## Zone scouting

`scouting <zone>` in the client's command line starts `ZoneScout` (`src/runtime/session/zone_scout.gd`). It sends nothing to MUME.
It records the MMapper packages a player's walk produces (Room.Info, MMapper.Room.Look for each looked-at exit,
doors, contents, weather) into `user://scout/<zone>.jsonl` (the user folder, ADR 0183), the last line of a key
winning. `room_scout.py zones [--suggest] | progress --zone=Z | prepare --zone=Z --out-dir=DIR` picks a zone, shows
what is left, and merges the record into reading batches. No zone has been recorded.

## The found layer

The found tool runs the space rules and the facts once, offline, and keeps what they found in `data/overlays/found.json`;
a load reads it instead of finding again (`SpaceRules.for_load()`, `FoundLayer`).

- `./run.sh --headless --no-header --script tools/found.gd -- --map=MAP <command>`. Commands: `run [--steps=1-5]`
  (keys, facts, sky, space rules, the rules' moves), `bake-input [--out=FILE]`, `refresh --since=DIR`. Review, accept and
  reject: `python3 -m bake.layout_py.found_review`, the one writer of decisions (the refresh's and the landing's too); status:
  `python3 -m bake.layout_py.found_fresh --status`.
- found.json sections: `found` (header: tool, rules stamp, layers' hashes, steps, census; no map hash, ADR 0255: the answers apply to
  any map their stable keys bind in, and which answers an edit changes is the found refresh's question, never the load's),
  `spaces`, `rooms` (rule moves with `origin: "rule"`), `facts` (`sky`), `held`, `retired`, `bake`.
- **The rules stamp** (`found.rules`) is `RulesHash.stamp()`: `RulesHash.RULES_VERSION` plus `rules_constants()` (the
  `RuleSettings.digest()`, sky numbers, `Grid.OFFSETS`, the id prefix, the rule word lists). It is no hash of source
  files. Raise `RULES_VERSION` when a rule's output changes; found_fresh_smoke fails if the output moved without it. The
  `RULES_CODE` ledger (md5 of the rule scripts' code, comments left out) makes rules_hash_smoke fail on any rule-code edit
  until its line is updated, with the new value in the message, so a bump cannot be forgotten. An edit that changes no
  output only updates `RULES_CODE` and leaves found.json alone.
- **One writer.** Only the session that owns found.json refreshes it, with
  `tools/found_refresh.sh --map=MAP [--dry-run] [--base=REV]`. The script finds the layers found.json was made from,
  lists the commits since, and runs `found refresh`: run, explain every entry by a layer change, accept only when all
  are explained, `bake-input`, `status`. Then the writer checks its own write: `tests/found_equivalence_smoke.gd` lays the
  map out from the stored answers and from the rules and holds them equal (not after `--dry-run`; it left the landing gate
  on 2026-12-06 and is otherwise nightly, and required by the picker when rule code changes). Exit 0 fresh, 1 refused or
  stored != computed (review by hand), 2 usage, 75 no slot. Before the refresh the script keeps found.json, the hand's spaces
  layer and the last run's files (`found_review keep`, which gives a token), and on any failure or an interrupt puts them all
  back as they were (`found_review put-back` with that token, never another refresh's copies) once found.json or the spaces layer was written, so a failed refresh leaves nothing half done; a refresh refused before
  it wrote keeps its run's diff for review by hand. An accept or reject writes
  the run record first and found.json last, so one killed halfway leaves a record that no longer matches and the next decision
  asks for a new run.
  It refuses during a merge: never hand-merge found.json, take
  either side and refresh.
- **Order with the bake.** found refresh → world bake → step 8 (found land). found.json holds nothing that depends on the baked land
  (no `placed`, no `layers.land`), so a bake never makes it stale. The land-dependent answers, each space's fit beside its
  anchor, are `found_land.json` in the bake folder
  (`BakeFolder.folder()`): a bake output of the world pack (`bake/shared/manifest.py` OUTPUTS), written by step 8
  (`python3 -m bake.layout.transform_layout step --map=MAP --in=LAND_DIR --out=DIR`, Python `bake/layout_py/found_tool.py`; also in a trial) and read by the game into
  `MapOverlay.found_land`. Its header names the map, the land searched (`land`) and the layers' statements (`placements`); a
  space's answer holds only while its `was` does, else that space is searched at load, and without the file every space is.
  A way's spots are not among them: the way records (`ways.json.gz`, fact `way.vertical`) are their one place, read alike by a
  load, a relayout and the seat (`Storeys.resolve_vertical()`; the copy the file kept until 2026-12-03 made a reload differ).
- `tools/place_readings_land.sh --map=MAP [--refresh]` is the place-reading batch check; `--refresh` is the owner's step.

## The dynamic rules

The rules are named by family letter and number. found.json's spaces carry `rule_id`, and `RuleSettings` holds their
fitted thresholds. A changed value changes `digest()`, which re-runs the space rules.

| Family | What it decides | Code |
|---|---|---|
| S-1..S-18 | Spaces: special, displaced patches, merges, mazes, towers, keeps, houses, caves, perches, compact places, places behind doors, nesting, anchor, name, kind and icon, review flags | `tools/found_gd/layout/space_rules.gd`, `src/map/space_rules_*.gd` |
| L-1..L-17 | Layout: land fit, bridges and rivers under them, detached groups, hand positions, space entries, storeys, footprints, miniature or portal, ways up and down, roads off a side's middle | `src/shared/map/map_layout.gd`, `src/map/layout_*.gd`, `room_positions.gd`, `storeys.gd` |
| K-1..K-4 | Sky: open, roofed or under rock; city walled by rock; sealed pockets; sunless water | `tools/found_gd/rooms/sky_rule.gd` |
| E-1..E-15 | Elevation: steps of the ground, their kind and height from words, a group's solve, the bake's rules, Pandora, terrain facts, hill relief, up a tree | `tools/found_gd/ground/map_elevation.gd`, the bake, `bake/facts/terrain_facts.py` |
| G-1..G-19 | Ground and what stands on it | `bake/ground/` and `src/runtime/ground/`, `bake/rooms/` and `src/runtime/rooms/` (ground-and-ways.md, room-rendering.md) |
| P-1..P-10 | Props, services, exits, keys | `data/props/rules.json`, `src/runtime/rooms/prop_arrangement.gd`, `src/runtime/rooms/prop_detail.gd`, `src/runtime/ground/placement.gd` (props-and-figures.md) |

## Contracts

1. A stored reading is used only while its `text_hash` matches the room (`room_reading.py check`, `stale`).
2. Every quote is a verbatim substring of its room's text, and MMapper's flags are never overruled (`check`, `normalised`).
3. Precedence is hand, then review holds, then reading, then rule: `readings.json` and `spaces.json` load after the
   readings layers (`MapOverlay.DEFAULTS`); only `readings_places_over.json` is listed after them, by design. The seeds
   (Pandora, the relief climbs and scales) lie under every reading.
4. Generated layers are only written by their tools. `readings_places.py --check` sees that the file is what would be
   written.
5. found.json is written only by the found tool. The bake refuses its `bake` section when stamped for other layers
   (`bake/inputs/spaces.py found_bake()`); `found_fresh_smoke` fails when it is stale for the code or layers, or holds a land
   stamp or an answer; found_land.json, where the bake folder has one, was searched on that folder's land.
6. A Pandora area is matched before it seeds positions. A draft area is never baked into `data/world` (`world_bake.py`).
7. `terrain_facts_hand.json` and `relief_hand.json` are read, never written, by the tools.

## Redoing the analysis for one room or one area

Inputs: the map (`python3 tools/store_paths.py map`), the Pandora map (`store_paths.py pandora`) and Arda come from the
store (`tools/store.sh pull`). Every step is a command:

1. **Stale rooms.** `python3 tools/room_reading.py stale --map=MAP data/world/readings/`.
2. **Room reading.** One room or a list: `room_reading.py prepare --map=MAP --keys=mume:ID,... --out=b.json`. An area:
   `prepare --map=MAP --area=AREA --all --out-dir=DIR --skip-done=data/world/readings`, then
   `room_reading.py runner-args DIR` and the Workflow runner `tools/room_reading_workflow.js` with those args.
   For a block, `room_reading.py keys --block=NAME --match=data/world/pandora_match.json --only=outdoor --out=FILE` and `--keys-file=FILE`.
3. **Check and store.** `room_reading.py check --map=MAP DIR/out [--failed=again.txt]`, then
   `store --map=MAP --out-dir=data/world/readings DIR/out`.
4. **Sides.** `prepare --map=MAP --sides --area=all --keys-file=FILE --out-dir=DIR --skip-done=data/world/readings/sides`, run, check, store.
5. **Place reading.** `place_reading.py prepare` for the place's space, a reader, `check`, `store`; then
   `place_readings_apply.py table`, the accepted rows into `places_accept.json`,
   `tools/place_readings_land.sh --map=MAP`.
6. **Layers.** Run the affected `readings_*.py` and review the diff.
7. **Proofreading.** The probe and `proofreading_rules.py` (above) for the classes the change touches.
8. **Pandora and facts.** `pandora_match.py --area=NAME --report`, `pandora_place.py --area=NAME`,
   `terrain_facts.py --area=NAME --report`, and for a relief area `relief_read.py --area=NAME --report`.
9. **Found layer and bake.** The found refresh, the bake, the refresh again (bake-pipeline.md, "The release bake").

What git and the store do not hold, so these steps cannot yet be repeated exactly (task record
`docs/tasks/optimize/PLAN.md` rows M1 and M1a):
- the raw room-reading runs and the proofreading `final/` (`classes.json`, `joined.jsonl`, `rules.jsonl`, `zone-all.json`):
  only on the second machine (storage/readings), going into the store's `readings-runs/` folder (`tools/store.sh push --only=readings-runs`, read in place). `readings_skies.py` and `town_roofs.py`
  exit with "missing input" without them;
- the older prompt versions (rr-2..rr-5, sd-1, the relief and cloud prompts): only in git history; `data/world/readings/`
  holds the current ones;
- a `map_analysis.py check-inputs` and a kit page with each step's command: not written.

## How to verify

| Check | Runs in |
|---|---|
| `python3 -m unittest tests.test_room_reading tests.test_terrain_facts tests.test_terrain_facts_readings tests.test_relief_read tests.test_relief_show tests.test_relief_reading_sides tests.test_place_readings_apply` | `python_unittests` |
| `tests/test_readings_*.py` (one per layer) | `python_unittests` |
| `tests.test_pandora_{match,place}`, `tests.test_place_reading`, `tests.test_cloud_*` | On demand (`tests/python_on_demand.txt`) |
| `found_tool_smoke`, `found_ids_smoke`, `found_review_smoke`, `found_stale_smoke`, `rule_settings_smoke`, `terrain_facts_smoke`, `terrain_facts_layer_smoke`, `zone_scout_smoke`, `look_sky_smoke`, `cliff_face_smoke`, `relief_scale_smoke` | fast tier |
| `found_fresh_smoke`, `found_equivalence_smoke`, `found_live_area_smoke`, `found_land_smoke`, `readings_rule_fixes_smoke`, `readings_places_smoke` | map tier |
| `python3 -m bake.layout_py.found_fresh --status [--map=MAP]` | By hand: fresh or stale, and why |

## History

- `git show docs-archive-d6:docs/room-reading.md`
- `git show docs-archive-d6:docs/room-scouting.md`
- `git show docs-archive-d6:docs/readings-analysis.md`
- `git show docs-archive-d6:docs/readings-overview.md`
- `git show docs-archive-d6:docs/readings-proposals.md`
- `git show docs-archive-d6:docs/readings-status.md`
- `git show docs-archive-d6:docs/r4-found-layer.md`
- `git show docs-archive-d6:docs/dynamic-rules.md`
- `git show docs-archive-d6:docs/terrain-facts.md`
- `git show docs-archive-d6:docs/relief-reading.md`
