---
status: current
checked: 2026-10-30
---
# Water, sky and weather

How the water runs and stands, what is over each room, and how the hour, the moon and MUME's weather light the
world and fall on it. This doc also covers the horizon past the rooms. Every effect follows a state MUME or MMapper
reported. The client invents detail inside a state, never a state.

## File map

| Path | Role |
|---|---|
| `src/runtime/world/water_reaches.gd` | `WaterReaches`: the baked reaches' sheets and falls on the land, in chunks round the focus |
| `src/shared/map/water_sheet.gd` | `WaterSheet`: pure maths for one sloping sheet per group of joined reaches, and which steps are falls |
| `tools/found_gd/ground/water_flow.gd` | `WaterFlow`: which way and how fast each room of water runs, from FLOW exits, neighbours and the land |
| `src/runtime/world/waterfalls.gd` | the falls a room's overlay `waterfall` names, drawn for the window's rooms |
| `src/runtime/rooms/map_terrain.gd` | a room's own water floor; `build_water_over()` for a room under water; `waded()`, `SEA_COLOUR` |
| `tools/found_gd/ground/sea_level.gd` | `SeaLevel`: what water is the sea's, the instance sea's level, the two sea colours |
| `src/shared/map/world_surface.gd` | reads `water.json`, `water.bin`, `sea_mask.bin` and `sea_mask.json` (the world-streaming doc lists every bake file) |
| `tools/found_gd/rooms/sky_rule.gd` | `SkyRule`: the one rule for open, roofed or underground |
| `src/runtime/render/map_lighting.gd` | `MapLighting`: the three skies' light, eased; fog, lamps, lantern, flashes; the Compatibility warm-up |
| `src/runtime/render/sky_model.gd` | `SkyModel`: the open sky's light for an hour, a moon and a weather |
| `src/runtime/render/sky_dome.gd` | `SkyDome`: the dome over open ground: sun, moon, stars, clouds, the Darkness |
| `src/runtime/session/world_clock.gd` | `WorldClock`: the game's hour, the phase of day and the moon |
| `src/runtime/session/weather_state.gd` | `WeatherState`: the weather where the body stands |
| `src/runtime/render/weather_view.gd` | `WeatherView`: rain, snow, blizzard and lightning bolts round the body |
| `src/runtime/world/ground_cover.gd` | `GroundCover`: snow, frost, ice and wet on the floors and the land round the body |
| `src/runtime/features/sky_preview.gd` | the Developer page's previews of hours, moons, weathers and ground |
| `src/runtime/world/horizon_view.gd` | `HorizonView`: the relief of distant ranges and the landmark meshes, built once per map |
| `src/runtime/map/horizon_landmarks.gd` | `HorizonLandmarks`: `data/landmarks.json` resolved to cells; which parts a room sees |
| `src/runtime/world/map_horizon.gd` | `MapHorizon`: the distant map batch, darkened with `set_darkness()` and `set_tint()` (residency is in the world-streaming doc) |
| `src/runtime/world/shaders/water_reach.gdshader`, `waterfall.gdshader`, `water_surface.gdshader`, `water_waves.gdshaderinc`, `water.gdshaderinc`, `water_level.gdshaderinc` | reach water, falls, the sheet of a room's water and over a room under water, the waves of reaches and sheets read from `assets/noise/wave_tile.png` (`tools/fbm_tile.py`; `WaterShaders` binds it), the reaches' levels for the land shader |
| `src/runtime/world/shaders/sky.gdshader`, `sky_dome.gdshaderinc` | the dome and its body; colours authored in sRGB, converted once on Forward+ and Mobile |
| `src/runtime/world/shaders/horizon_relief.gdshader`, `horizon.gdshader` | the horizon's relief and landmarks; the distant map's tiles (`sky_tint`) |
| `data/landmarks.json` | the horizon's landmarks (`ered_luin`, `fornost`) |
| `data/overlays/readings_water.json` | per-room `water_pace`, `waterfall` and `water_dry`, written by `tools/readings_water.py` |
| `bake/water/water_bake.py`, `bake/land/sea.py`, `bake/tools/water_spikes.py` | the bake's reaches and beds, the sea mask, a check for water spikes |
| `tools/sky_capture.gd`, `tools/horizon_capture.gd`, `tools/water_depth_probe.gd` | off-screen pictures of the presets and the horizon; water depth by room |

## Water

The water comes from three sources.

1. **Reaches on the land** (`WaterReaches`, a child of `WorldTerrain`). The bake writes reaches: stretches at one
   level, in `water.json`. It also writes their points on the fine grid (`water.bin`) and the steps between reaches.
   - `WaterSheet.groups()` joins reaches whose step is not a fall. A group is one sheet that ramps down from each
     reach to the lower one (`SLOPE` = 0.3, knees rounded over 2 points). A lake's lone reach stays flat.
   - A step is a fall (`is_fall()`) when the bake marks it `named` and it drops at least `FALL_LEAST` = 1.2. Before
     the bake marked steps, a drop of 3 or more counted. There the upper sheet ends at its lip and a curtain
     (`waterfall.gdshader`) hangs to the lower level.
   - Sheets run one quad past the water under the banks, and the depth test cuts the shore, so it is curved.
   - Built in chunks of 8 cells, `REACH` = 3 chunks round the focus, `BUILD_PER_FRAME` = 1.
   - Only where the room of water gave its plate to the land (`GroundHeight.land_holds()`). A room keeping its own
     floor draws its own water, so nothing is drawn twice.
   - `publish_levels()` hands the reaches' levels to the land's shader (`water_level.gdshaderinc`), which paints bed
     and wet shore by `ground < level`.
2. **A room's own water** (`MapTerrain.build_floor_water()`, `water_surface.gdshader` with its room look). The floor's own mesh plus
   0.04, so that it falls and rises with the floor, draws the shore, depth, tint, lap line, foam seams, rapids, marsh, caustics and the ice fade from the room's `FloorPicture`
   (`where.a` is the shore margin) and `WaterLook.sheet_inputs()`; the floor under it is bed and bank. Ripples and foam are carried
   by the flow. A room at the bottom of water gets a see-through sheet a storey up
   (`build_water_over()`, the same maker). Over a sea-floor room that sheet takes the open sea's look
   (`sea_color`, the swell).
3. **Falls between rooms** (`waterfalls.gd`). A room's overlay `waterfall` names its `partner` ("across" a side,
   "down", "up", "wall") and optionally `side`, `corner` and `behind` ("opening").
   - "wall": the stream comes out of the closed side itself and falls into the room. `hole` (metres over the foot)
     states the height of the hole it leaves by, drawn as a dark hole in
     the rock of the frame's land past that side; with no such rock there the fall is an ordinary one.
     `hole_high` is the opening's height (default `HOLE_HIGH`). In the world frame the hole stands on the slope of the
     land, inside the room's cell or past it, and leans back with it.
     A climb laid on that side stands close beside the hole (`HOLE_ASIDE`, bake/ways/ground_placed.py), not a cell away.
   - Two wall falls in one frame may share a `cascade` name. The upper one has a recessed `basin`
     in the frame land. The lower one feeds a room of water. Its lip and the surface of the upper pool
     set the endpoints of the channel. The terrain must contain its bend. Only the basin fall in such
     a pair can have a `drop` taller than one cell, up to four cells. The curtain over a hidden opening
     keeps its own discovery state. The visible lower reach also draws the mapped upstream cataract,
     even with its path on a higher storey.
   - No fall under `MIN_DROP`. None where neither room is water and no stream channel is painted at the side.
   - A fall to a storey not drawn hangs a storey down. The spray stands only where the foot is drawn.
   - Built only for the window's rooms, and only rebuilt when the rooms change (`stale()`). There are caps on
     falls and sprays.
   - Discovery mode: both rooms must have been entered.

**Flow** (`WaterFlow`, worked out once per layout and kept on it):

1. MMapper's FLOW exits set the way.
2. The way is passed along the water for up to `ROUNDS` = 400 rounds.
3. Water no FLOW exit reaches runs down the land. A river under a bridge reads the fall over the rooms either side.
4. What is left lies still.

The pace depends on the kind (`PACE`: RAPIDS 1.8, WATER 1.0, SHALLOW 0.55, UNDERWATER 0.45), and is slower where
water spreads round a room. An overlay `water_pace` replaces the kind's pace. The words never set the way. Vectors
are world XZ, handed to shaders per corner (`water_corners()`), so neighbours' sheets run on across a side.

**Instance rivers.** A frame river with a current in `frame_land.bin` uses that direction throughout the channel.
`SurroundMesh.river_reach()` gives each reach a surface speed and whitewater fraction. In a river with rapids, the
faster reaches begin to churn before the torrent. The crest travels faster than the base current. At a wall fall
the impact stirs the first six drop heights of its own reach, fading downstream. The next quiet stretch keeps its
own pace. `FrameLand.current_at()` samples both values for the mesh. The sheet shader carries streaks along the
flow and breaking crests across it, reflecting less sky from the froth. These are surface effects only.

**Rooms stated dry.** A room MUME calls water whose words or whose hand line say dry carries the overlay field
`water_dry`: `{"ground": "land" | "bed" | "water", "origin", "evidence"}`; `water` takes a reading back. The readings are listed
with their quotes in `data/world/readings/water_dry.json`. `Floors.natural_terrain()` (`bake/room_rules/room_facts/floor.py`) lays such
a room as the land beside it, and every later stage of the bake then takes it as land: no reach, a bank for a bridge, no marsh. A `bed`
(a river's dry bed) is let down under its banks, stands over the water beside it and has gravel and stones where its words name no
ground. The minimap, the move cautions and the layout keep MUME's own terrain. Code asks `Floors.water_terrain()`, the client
`BakedRooms.water_terrain()`, a bake reader of the map file `dry_ground.laid()`; `docs/contracts/facts.json` (`room.water`) forbids
asking the map's terrain for it.

**Rooms stated wet.** The converse, by hand only: `water_dry` `water` on a room MUME calls land lays it as `WATER` for the whole bake and
the client (a pond the map types `FIELD`, a pier on pilings over it). Its exits and the map's terrain stay as they are.

**Sea level and the sea mask.**

- `SeaLevel.open_water()`: WATER or SHALLOW under the open sky that is the sea's. It counts by its words
  (`SEA_WORDS`, `WAVE_WORDS`; `INLAND_NAMES` keep a room out), or by standing beside a waterfront's water side
  (`readings_place.json` `waterfront`) or a side read as `sea_edge` (`side_kinds`).
- `SeaLevel.sea_level(frame, storey)`: with waterfronts or sea edges, the median of their floors less `SEA_DROP` =
  1.2, or the sea rooms' median floor where lower. Otherwise the sea rooms' median floor, and NAN with no sea. Used
  by `InstanceSurround` (the instance sea) and the waterfront decks.
- Two colours. Rooms of the sea, which can be entered, are `SEA_COLOUR` `#3d5a6b` with a calm swell. Water where no
  room stands is `DEEP_SEA_COLOUR` `#2f5372` with strong waves (`WorldTerrain` `deep_sea_color`, the instance
  surround).
- On the land the sea is told apart from lakes by `sea_mask.bin` (255 on sea), bound as `world_sea_mask`. It is used
  only while `sea_mask.json`'s `classes_sha256` matches `classes.bin`. Otherwise all water is taken as sea.

## What is over a room

`SkyRule` is the one rule. The light, the space rules and the raised rooms all read it. It returns `open`, `roofed`
or `underground`, taking the first that applies:

1. the overlay's stated `sky`. For a room MMapper flags SUNDEATH, only the room's own entry counts;
2. open, for SUNDEATH, unless the room's own `environment` says inside;
3. a deathtrap: rock where its words say so, otherwise the sky most of its joined rooms share, otherwise open;
4. underground, for TUNNEL and CAVERN;
5. for CITY or INDOORS: underground where its words or cave rooms on two sides say it is cut into rock
   (`under_rock()`), or rock walls it in (`enclosed_by_rock()`). Roofed where its words speak of a ceiling;
6. roofed where it is indoors (`indoor()`: terrain, sun flag, or overlay `environment`);
7. underground for a city or indoor pocket of at most `POCKET_ROOMS` = 6 rooms sealed by rock;
8. underground for water whose body (up to `WATER_ROOMS` = 80 rooms) lies under rock;
9. otherwise open.

A room nobody stated a sky or an environment for loses the roof its terrain gives it where it is an open tower top: no
way up, its words match `sky_rule.OPEN_TOP` (the top of a tower, a highest point of one, battlements about you) and
nothing in them matches `sky_rule.OVERHEAD` (a ceiling, chamber, room, window or roof). A statement always wins. The
space rules' reader does not apply it; `open_words()` answers the same on both sides (tests/fixtures/parity/open_top.json).

The bake asks one reader per map, overlay and layout: `SkyRule.on(catalogue, overlay, layout)`, kept on the
catalogue (`SkyRule.forget()` drops it). Its `look_sky()` returns the sky a room is *drawn* under: the overlay's
`look_sky`, else `sky()`. The rooms step writes both (`sky`, `look_sky`); the game reads them from `BakedRooms`. Light, roofs, ceilings and room parts read it. Everything that
decides spaces, frames, storeys or layout reads `sky()`. The space rules' reader (`SpaceRules.GridSky`) still
leaves out the water step and SUNDEATH.

## Light, day and night

`MapLighting` eases the world's light towards the sky of the body's room at `RESPONSE` = 3.4 a second, so a doorway
reads as an eye adjusting. Each sky is a set of values: sun, ambient, background, fog, lantern, darkness, mist,
tint, exposure, zenith, horizon (`SKIES`).

- **Open** is `SkyModel.outdoor()` for the hour and the weather once a `WorldClock` and a `WeatherState` are bound
  and known. Before that it is the old constant, an overcast afternoon. A clear midday equals the constant.
- **Roofed** takes a quarter of the open sky's light (`exposure` 0.25) and lights its rooms with lamps.
  **Underground** takes none and has a soft grey fill. Both use `ROCK_BACKDROP` behind the rooms.
- A cave's mouth takes `MOUTH_SHARE` = 0.35 of the open sky (0.12 one room in), plus daylight standing in the mouth
  (`build_mouth_lights()`). A dark wood (`gloom`, `canopy`) dims the open sky under its crowns (`DarkWood.under_trees()`; its murk begins past the character, FIX.300).
- Lamps are lit only within `LAMP_NEAR` = 24 to `LAMP_FAR` = 40 units of the body. The carried light reaches
  `LANTERN_RANGE` = 26 and follows MUME's light symbol. Under rock, and only there, its strength is `CaveLight.LANTERN` = 3.4, and the floor
  `CaveLight.LANTERN_POOL` = 3 body lengths away gets `CaveLight.LANTERN_POOL_SHARE` = 0.3473 of what the floor under it gets
  (the slant of the light included). The user chose this, the second of three steps, on 2026-12-30 after seeing the first in the game (FIX.2415). Orcs and trolls see in the dark (`DARK_SIGHT_RACES`).
- The zoom never changes the light. `closeness()` (zoom 110 to 220) only thins the falling weather, the horizon's
  relief and the distant map's readable reach.
- The distant map gets no light. It is darkened through `MapHorizon.set_darkness()` and `set_tint()`.
- Compatibility builds a program per light and fog combination, so lights are never hidden (`IDLE_ENERGY`) and fog
  stays on at zero density. The lantern's spot light never lights anything; only Compatibility keeps it
  (`lantern_spot.visible`), since on Forward+ and Mobile every object in its reach would get a "one spot light" shader.
- Fog with nothing to be seen of it is one kind, depth fog at density 0 (with the enhanced atmosphere's aerial
  perspective), so a clear sky or a zoom far out does not switch the renderer's fog shader (`apply_fog()`).
  Shader warm-up is in the world-streaming doc.

**The clock** (`WorldClock`; MUME runs 60 times real time, an hour is about a real minute):

- **Sources.** `MMapper.Time.State` sets the hour once its `precision` is "hour" or better, along with this month's
  dawn and dusk hours, the season and the moon (`zenithMinute`, level 0 to 12, waxing). `Event.Sun` (`rise`, `light`,
  `set`, `dark`) fixes the hour at each change of light. Without the clock, dawn and dusk are taken as 6 and 18.
  `Event.Moon` says rise or set.
- **Between messages** the clock runs on by itself. The moon's zenith drifts `MOON_DRIFT` a minute (a synodic month
  of 42,524 minutes), and the moon is up 6 hours either side of its zenith.
- **Outputs**: `phase()`, `daylight()` (an hour-long change at each end), `twilight()`, `warmth()`, `sun_arc()`,
  `moon_arc()`, `moon_fullness()`, `ticks_to_night()`, `next_moonrise()`, `next_moonset()` (-1 while unknown). `date_known()` and
  `moon_known()` are false while MMapper's `precision` is `unset`: its date is then only a guess, and the clock's card does not show it.
- **The blue hour** (ADR 0538). `twilight()` lightens the sky, the ambient light and the distant map for `TWILIGHT_HOURS` = 1.5
  before the dawn hour and after the dusk hour, by at most `TWILIGHT_SHARE` = 0.25 of the way from night to day, and runs
  into the dawn and dusk hours without a dip. It adds light only. The sun, the moon, the carried light and the glow of
  windows and lamps (`night_glow()`) do not follow it, and neither do `phase()` and `ticks_to_night()`: MUME still calls these hours night.
- **The sky.** `SkyModel` places the sun east to south to west, higher in summer, and turns the same light into a
  blue moon at night. Night stays readable: `AMBIENT_FLOOR` = 0.34.

## Weather

`WeatherState` reads:

| Package | Field | Becomes |
|---|---|---|
| `Char.Vitals` | `weather` `" " ~ ' " *` or null | `sky` clear/cloudy/rain/storm/snow; null means `exposed` false |
| `Char.Vitals` | `fog` null `-` `=` | `fog` none/light/dense |
| `Char.Vitals` | `light` `* ) o !` | `light` sun/moon/dark/artificial |
| `Event.Darkness` | start, grow, shrink, end-soon, end | `darkness` |
| `MMapper.Weather.Event` | kind: lightning, thunder, fog, storm, snow, frost, ice, darkness | `weather_event`; a storm with snow, or lightning in snow, makes `storm_snow` (a blizzard) |
| `MMapper.Weather.Ground` | snow, frost, ice, room | `ground_changed`, for `GroundCover` |

A `<weather>` XML element is only counted. A key absent from `Char.Vitals` says nothing; a key present and null
does.

**How it is shown:**

- `MapLighting.follow_weather()` waits `WEATHER_DELAY` = 0.6 s. If a step and the change come within `WALK_WINDOW` =
  1.5 s, the character walked into it, and it follows over about eight seconds (`WALKED_RESPONSE`). Otherwise it
  follows over about half a minute (`SETTLING_RESPONSE`). A preview answers at once.
- The Darkness rolls in over a quarter minute. A flash shows in a blink, at most one every `STRIKE_GAP_MSEC` = 4 s.
  A lightning line from a side lights that side of the dome instead (`distant_strike()`). Flashes can be on, soft or
  off, and are remembered.
- `WeatherView` draws rain (`RAIN_AMOUNT` = 2,400 drops), snow (1,600 flakes), a blizzard (3,400 flakes driven by
  `WIND`) and bolts. They fall in a box `REACH` = 40 units each way round the body, only under the open sky the body
  sees, and scaled by `weather_presence()`. A bolt lands 26 to 70 units away, never between camera and body. A bolt
  called on a point (`strike_at()`, the spell) stands in the room.
- `GroundCover` lays MUME's reported snow, frost and ice on the reported room. It lends a share to rooms up to
  `SPREAD` = 3 away, half across an area's edge. A report is trusted for 15 minutes.
  - A cold region's snow lies only on the high tops (`HIGH_TOPS`, room floor 125 to 150) and in rooms whose own words
    say snow. On the land its edge is a wide ramp that the snow noise breaks up; weather snow keeps the narrow one.
    The land's map holds which of the two a room's snow is.
  - Rain soaks rooms within 2 over `SOAK_SECONDS` = 45 and dries over 300.
  - Only open rooms are covered. A floor takes `cover`, and the land takes `cover_land` for the rooms it holds.
  - What stands in a room is dusted through the global `cover_map` (`PROP_SHARE` = 0.4).
- `SkyDome` (`sky.gdshader`) is the backdrop above the horizon. Below it is the plain background, so a camera
  looking down sees no change.
  - It takes the hour's zenith and horizon colours, with the sun and the moon at true height.
  - The moon is a sphere lit from the sun's side, which is its phase. Stars turn about the pole.
  - Clouds cover as much as the weather says. The Darkness is a brown shroud.
  - The clouds are one flat noise layer on every renderer; there is no clouds setting. The ray-marched look of
    FEAT.378 was retired by the user (ADR 0527); a stored `sky_clouds` word is ignored.
  - Under a roof or rock the flat backdrop takes over.
  - The shader keeps no clock of its own: every value comes from the game, so a capture shows the game's frame.
  - `SkyDome.update(delta, state)` takes, each optional: `shown` (MapLighting's applied light: zenith, horizon,
    background, fog_color, mist, exposure, sun_color), `closeness` (1 unless given; MapLighting gives none since
    2026-10-02), `sun` and `moon` (true directions from `SkyModel`), `daylight`, `warmth`, `moon_light`,
    `moon_fullness`, `star_turn`, `cloud`, `storm`, `snow`, `darkness` (MapLighting.mix) and `flash`. Only a value
    that changed is sent to the material: once the light has arrived only the drift and the stars' turn move.
  - The colours are authored in sRGB, as Compatibility runs the sky shader, and turned linear once at the end on
    Forward+ and Mobile (`colour_space.gdshaderinc`). The shader applies the weather's fog itself as `haze`
    (`render_mode disable_fog`), so a roof's or rock's haze leaves the plain backdrop below the horizon unchanged.
  - Nothing is lit or reflected by the sky (the ambient light is MapLighting's own colour), so its radiance map is
    the smallest (32) and redrawn only when something changes.
- `SkyPreview` (Settings › Developer › Sky and weather preview) takes over the clock, weather or ground until "Follow the game",
  the list's "As MUME says" or the developer options going off. Whatever MUME says meanwhile is kept. The clock, the
  weather and the ground each keep the name of the page's choice (`preview_choice`); a preview made without one (the demo
  studio's, the offline world's) is not the page's to end.

## The horizon

`HorizonView` draws past the window, in first person only (`MapExplorer`: `horizon_view.set_enabled(first_person)`;
the first-person camera's far plane is 12,000).

- `build()` makes one relief mesh and one mesh per landmark part on a worker, once per map. A step only shows and
  hides parts.
- Heights ramp from `RAMP_NEAR` = 200 to `RAMP_FAR` = 600 units from the camera, so nothing rises inside the window.
  They are capped at `MAX_ANGLE` = 8° on screen, and hazed out to `HAZE_DISTANCE` = 2,500.
- Everything sinks with the dome's presence, under a roof, under rock or reading the map.
- The ranges' relief is off where the rooms stand on the world surface (`set_ranges(not world_terrain.absolute)`),
  since the land's mountains are there. The landmarks are drawn either way.

`HorizonLandmarks.visible()` chooses parts on each step. A part is chosen when the viewer:

- is outdoors;
- stands in or within `MARGIN` = 3 rooms of a region whose words see the part;
- and the part lies within 45° of the words' direction.

A range marked `open` is also seen within its sight distance. A part the viewer stands in, or whose every cell lies in
the rooms built in detail, is not drawn. `data/landmarks.json` holds `schema`, `world` and `landmarks`, each with
parts (`shape` ridge, line or box, `height`, `open`, `sight`) and seeing regions. `HorizonLandmarks.load_file()` and
`resolve()` define the format. A room of an instance that `looks_out` shows its anchor's landmarks
(`InstanceSurround`).

## Contracts

1. No weather, hour or ground state is drawn that MUME or MMapper did not report. Without a session the open sky is
   the old constant (`MapLighting`, `SkyModel`; `tests/weather_smoke.gd`).
2. One sky rule serves light, spaces and elevation (`SkyRule`; `tests/room_sky_smoke.gd`, `tests/look_sky_smoke.gd`).
3. A room's water is drawn once: by its own floor, or by the land's reach where the land holds it
   (`WaterReaches._cell_drawn`, `GroundHeight.land_holds()`; no test names it).
4. Joined reaches make one sheet with no vertical steps. A curtain hangs only at a named fall (`WaterSheet`;
   `tests/water_sheet_smoke.gd`, `bake/tools/water_spikes.py` with
   `tests/test_water_spikes.py`).
5. A figure in water is never sunk to the head (`tests/water_depth_smoke.gd`).
6. Sea rooms, deep sea and the instance sea each take their own colour (`SeaLevel`; `tests/sea_colour_smoke.gd`,
   `tests/instance_sea_smoke.gd`).
7. The zoom changes only legibility, never the light (`MapLighting.closeness()`; `tests/lighting_smoke.gd`).
8. The horizon never rises inside the window (`RAMP_NEAR`; `tests/horizon_smoke.gd`).

## How to verify

- Fast tier: `weather_smoke` (clock, weather, sky model, dome, cover, previews, headless), `look_sky_smoke`, `room_sky_smoke`,
  `call_lightning_smoke`, `waterfall_addons_smoke`.
- Map tier: `lighting_smoke`, `horizon_smoke`, `water_sheet_smoke`, `waterfalls_smoke`,
  `water_depth_smoke`, `waterfront_smoke`, `sea_colour_smoke`, `instance_sea_smoke`,
  `hud_log_clock_smoke`.
- Python (`python3 -m unittest`): `tests.test_water_bake`, `tests.test_water_spikes`,
  `tests.test_readings_water`.
- Pictures (off screen, only when asked): `tools/sky_capture.gd`, `tools/horizon_capture.gd`.

## History

`git show docs-archive-d6:docs/horizon.md`, `…:docs/weather.md`.
