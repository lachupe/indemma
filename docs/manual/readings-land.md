---
status: current
checked: 2026-11-15
---
# The land reading (lc-1)

`tools/readings_land.py` reads land cover, form of the land, cut sides, cave mouths and rock per outdoor room from the
room's words (prompt `indemma-knowledge/prompts/land-canyons-lc1-2026-11-11.md`; set-up and launch in
`indemma-knowledge/readings/land-canyons-2026-11-11/`). The paid run is `tools/claude_batch.py` over a run folder.

- `prepare RUN`: scope z 0 FIELD HILLS MOUNTAINS BRUSH ROAD WATER SHALLOW RAPIDS plus rooms with a CAVERN/TUNNEL exit;
  forest rooms are left out. Each room carries `earlier` hints (rr-6 landform and vegetation and relief rows, the older
  ground, sides, water, climbs and place layers) that the reader may overrule; they are never quoted.
- `check RUN` (or `check --calibration FILE`): every answer is kept or discarded with a reason; writes `report.json`,
  `missing.txt` (request ids, retry with `submit --only=... --redo`; the valid lines are kept in `kept/`).
- `merge RUN... --out data/overlays/readings_land.json.gz`: one entry per room with provenance and `input_hash`. Where the new
  pass says unknown, the earlier data fills the field and `source` says `earlier`. A bake input; the game does not read it.

The calibration file names rooms by MMapper id (`mume:115324`); the live keys use the server id, so the tool accepts both.
Quotes are 2 to 10 words (the worked examples are two-word names).

## lc-2 (2026-11-12): the widened reading and its pilot

Prompt `indemma-knowledge/prompts/land-canyons-lc2-2026-11-12.md` (what changed is at its top). Scope now includes FOREST rooms
and every INDOORS room (INDOORS answers only floor, enclosure, ceiling_m, notice, props, way_in; the checker empties the land fields).
New fields, checked by `bake/surface/land_fields.py` against closed lists: `name_facts` (the only place for conf 0.95; the quote must be in
the NAME), `notice`, `props` (kind, verbatim amount, verbatim look), `trees`, `enclosure` (trees|rock|walls|hedge), `ceiling_m`,
`floor` (built_plane|deck|ground), `way_in` (required for exits to CAVERN, TUNNEL, INDOORS and every up/down; missing is filled
unknown 0.2). Accent rows carry a verbatim `amount`. A side row keeps its conf when its quote has no direction word (counted as
`side_no_direction_word`). `place` and the lc-1 `mouth` are cut (mouth look and sites are gri-3b's). `earlier` now carries sd-2 rows.

- `prepare ... --max-dollars=D`: prints the estimate and exits 1 above D; D is written to job.json and `claude_batch.py submit`
  refuses above it too.
- `score --run=RUN --expected=FILE` (`tools/lc_score.py`): pass/fail per field against hand-written expectations
  (`indemma-knowledge/readings/land-canyons/runs/lc2-pilot-2026-11-12/expected.jsonl`), failing rooms with expected and got.

## lc-3 (2026-11-15): roads, floor material and builder, plant sizes, earth types

Prompt `indemma-knowledge/prompts/land-canyons-lc3-2026-11-15.md` (what changed is at its top; sized by the land-cover census
`indemma-knowledge/census/land-cover-2026-11-15/`). New and changed fields, checked by `bake/surface/land_fields.py`:

- `road`: `{"surface": [surface, condition, conf, quote], "verge": [[base cover, "both"|[sides], conf, quote], ...]}` or null.
  Surfaces are FEAT.248's kinds plus cobbles, sand, mud. A surface whose word is not in its quote becomes `unknown` (counted
  `road_surface_word_miss`): the ROAD terrain is no evidence of a dirt road.
- `floor`: `[kind, material, conf, quote]`; materials are the bake's floor names (`tools/readings_materials.py` FLOORS) plus
  mud and filth. A material whose word is not in the quote becomes `unknown` (counted `floor_material_word_miss`).
- `builder`: `[people, conf, quote]` or null, the people names of `BUILDER_WORDS` in `bake/surface/land_fields.py` plus `natural`; a people row whose quote
  holds no word for that people is discarded (`people_word_missing`): the builder, not who is named.
- `cover.accents` rows are `[accent, amount, size, conf, quote]`, size `whole|patches|few`; `whole` without a covering word in
  the quote (or the quote in the name) becomes `patches` (counted `accent_whole_lowered`). `thorns` split into thistles,
  nettles, brambles, roses; `holly` cut. Base cover gains mud, dunes, salt, scree, clay, loam, peat, chalk.
- The scorer adds `floor_material`, `builder`, `road_surface`, `road_verge`, `accent_size`. lc-2 runs no longer pass the
  checker's shapes (accents and floor rows changed length): score them with the lc-2 commit.

Round-4 pilot (prepared, not submitted): `indemma-knowledge/readings/land-cover-lc3-2026-11-15/` (40 rooms, expected.jsonl).
