---
id: "FEAT.505"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.505 — Living world and render speed POCs (Fable's Godot hunt, 2026-12-04)
## Goal and scope

One ticket for the five proofs of concept ranked by Fable's Godot hunt (the user: "FEAT ticket for all of this at once"). Each is a numbered
slice on its own branch; slices append a "Slice N" block to the Handoff and never rewrite Next action. Price = sessions of one Opus worker at
medium effort plus the coordinator's landing; pictures and clips are taken serially on the test machine, never in parallel.

Fact and owner: new: `wind` (P1: owner src/runtime/render/wind.gd, with its drawn_check in the same branch); P2 adds a row for who darkens the
land (one function in a shared include).

### Slice 1 (P1): one wind, crowns, grass and thicket move with MUME's weather (nature; 2 sessions)

- Step 0 (first, before any shader): find what MUME's weather really carries. The user: "The game weather provides wind information and clouds
  afaik." Fable's report says MUME sends no wind direction. Check it: `src/runtime/session/weather_state.gd` (Char.Vitals `weather` symbols
  clear/cloudy/rain/storm/snow, `fog`, `light`; MMapper.Weather.Event fields kind/direction/level/changing/text, where `direction` is today the
  side fog drifts in from), `src/runtime/session/protocol_decoder.gd` (the MMapper.Weather.* shapes), `docs/current/water-sky-weather.md`
  ("Weather"), MMapper's `WeatherLines` reader and the weather prose it matches, and the knowledge repo's scrapes and readings (MUME's own help
  and weather messages, wind or breeze lines, any wind strength, direction or cloud field in GMCP or the prompt). A quick search by the
  filing worker found no wind field in the client's session code or in MMapper's weather mesh code (Weather.cpp is rendering only), so the
  expected result is: clouds yes (the `cloudy` sky, the rain/storm share), wind only as prose if at all. Record the finding in this
  ticket. Use whatever MUME sends (strength and direction, from fields or from parsed lines); a prevailing west wind that wanders slowly
  +-30 degrees only where nothing is sent.
- Goal: at room framing the wood and the meadow move with one wind whose strength is the weather's; gust bands cross the grass; the map view
  stays still; captures stay repeatable.
- Design (Fable's, to record as an ADR when it lands): one owner `Wind` (facts.json row `wind`; src/runtime/render/wind.gd fed by
  MapLighting's weather mix); shader globals `wind_field` (xy direction, z strength 0..1, w the wind's own clock) and the existing `sea_noise`
  sampler reused as the gust field. The clock is integrated on the CPU (`clock += delta * speed(strength)`), never `TIME * speed`, so a speed
  change never makes leaves jump and the capture console can pin it (FEAT.381). Strength from the reported weather: clear 0.15, cloudy 0.3,
  rain 0.45, storm 1.0, eased as MapLighting eases the sky; indoors, caves and under a dark wood's roof 0. Readers: `crown_vertex()` in
  palette.gdshaderinc (leaf surfaces only, weight 0 at the crown's foot to 1 at its top), cover_clutter.gdshader (blade bend by height plus a
  faint lightening: the visible travelling band), side_piece.gdshader for thicket and tufts only (never fences or rocks). Amplitude times a
  presence that falls with the zoom (`dial_zoom`), as MapLighting.weather_presence() does for rain. The same owner replaces weather_view.gd's
  `WIND` (rain slant, snow drift) and later feeds FEAT.454's wind bed, the sea's heading and chop, and the sky dome's cloud drift.
- Files: project.godot (global `wind_field`), new src/runtime/render/wind.gd wired in map_lighting.gd, docs/contracts/facts.json (row `wind`
  with drawn_check), palette.gdshaderinc, cover_clutter.gdshader, side_piece.gdshader, src/runtime/render/weather_view.gd (drop `WIND`),
  tools/lib/capture_console.gd (`#wind strength clock` to pin it); tests: shader_compile_smoke (three renderers) and a headless rule test
  "strength follows the weather mix; indoors 0; the clock never runs backwards".
- Test scene: tools/bush_lineup.gd's line-up plus Dense Grove 1578 and a meadow room; one 10 s clip per wind strength (`--write-movie`, off
  screen); motion is judged on a clip, not a still.
- Success: `tools/perf_quick.sh --room=1578` GPU total within +0.3 ms on the test machine and +1 ms on the laptop (Mobile); two captures with
  the wind pinned differ under the FEAT.381 tolerance; the user's look at the clips (first visible change: it gets a look).
- Risk: low. Shimmer at distance (answered by the zoom presence); MultiMesh boxes do not grow with the sway (keep amplitude under the parts'
  margin or set `extra_cull_margin`). Also try SMAA as a Graphics row with these pictures (0.25 session).

### Slice 2 (P2): cloud shadows drift over the land with the same wind (nature; 2 sessions, after Slice 1 and FEAT.375)

- Goal: under a broken sky, soft shadows of the dome's clouds cross hills and water with the wind; none when clear or overcast. The cloud
  share comes from MUME's reported sky (the user: weather provides clouds), moved by Slice 1's wind.
- Design: the dome's own cloud function (sky_dome.gdshaderinc, shared) sampled at the land's world XZ, moved by the wind owner, multiplies the
  land's SUN term only (never ambient), strength by the weather's cloud share; 0 under a clear sky and in full overcast. First slice: land,
  water and cover clutter only (palette meshes are lit by Godot's lights and cannot take a sun-only factor cheaply). Depends on FEAT.375
  (feat/375-sky) owning the cloud layer.
- Files: sky_dome.gdshaderinc (cloud field as a shared function), world_terrain.gdshader / terrain_body.gdshaderinc (sun term),
  water_reach.gdshader, cover_clutter.gdshader, map_lighting.gd (strength from the cloud share), facts.json.
- Test scene: the wide view over Bree at zoom 150 and one coast room, clear / cloudy / rain; a 20 s clip.
- Success: perf_quick wide view within +0.2 ms GPU (one noise read a pixel on the land); the clip; no visible tiling at zoom 220; a capture
  with the wind pinned is repeatable.
- Risk: medium: a second writer of the land's light, so one function and one fact.

### Slice 3 (P3): side pieces arrive as whole MultiMesh buffers (performance; 1-2 sessions)

- Goal: the 500-900 ms `side_draw` frames in Bree fall; first slice of PERF.20 / PERF.36. Only map_horizon and surround_cover assign
  `MultiMesh.buffer` today; side_draw, side_kit_draw, terrain_dressing, wood_crowns and map_filler call `set_instance_transform` per piece
  (the bake already computes 552,668 side pieces).
- Files: src/runtime/world/side_draw.gd (the per-piece `set_instance_transform` loop at about line 649 becomes one PackedFloat32Array built
  on the existing plan worker and assigned to `MultiMesh.buffer`; transform 12 floats + colour 4 + custom 4), the same in side_kit_draw.gd
  if the first pays; tests: instance_cache_smoke and the side smokes unchanged, plus a rule test comparing the buffer with per-instance calls
  on a fixture (bit-equal transforms).
- Test scene: the long-frames probe walk of the features study (wood 1578 into Bree, 964 frames).
- Success: frames over 250 ms owned by `side_draw` fall by half or more; no picture difference (capture_diff under noise); with Slice 5a's
  engine-Tracy build the zone shows where the rest goes.
- Risk: low-medium (colour and custom-data layout; float order must match). Coordinate with whoever holds FIX.761 (instance cache, sides
  hidden): same file.

### Slice 4 (P4): the forest band's far level as clustered crown blobs; PERF.44 rewritten (performance; 2 sessions)

- Goal: Fangorn's band (82 M of its 121 M triangles, over 60 units away) draws within the far ring's budget with no cards, on all three
  renderers. Rewrite PERF.44 and close the flat-card (octahedral impostor) form of PERF.8 with the hunt's reasons (card-less voxel/cluster far
  levels per the GodotCon 2026 talk "The long road to a million trees"; our camera looks down on crowns; 12x12 view atlas per model, 30+ species).
- Before starting: a worker watches that talk (30 min) and writes ten lines.
- Files: src/runtime/rooms/far_levels.gd (one coarser level and a per-species merged crown), wood_crowns.gd, far_tree / map_filler.gd (use it
  past 120 units), docs/tasks/backlog/perf/PERF.44.md and PERF.8.md.
- Test scene: perf_tour's Fangorn stop and Dense Grove 1578 at zoom 150.
- Success: primitives drawn past 120 units fall five-fold or more on the tour's census; GPU ms on the Fangorn stop down; A/B pictures at zoom
  60/150/220 show the wood reads as a wood (the user's look).
- Risk: medium (silhouette at mid distance; the crown-opening sight rules must still apply to the blob).

### Slice 5 (P5): profiling and an error ring (tools; 1 + 1 sessions)

- 5a, Tracy engine build and py-spy for the bake. Goal: any GDScript frame spike or bake step shows its functions without hand-placed zones;
  the Python stages show a flame graph. Files: tools/build_tracy.sh (an `--engine` mode: clone Godot 4.7.2, scons `profiler=tracy`),
  tools/tracy_capture.sh (pick that binary through GODOT_BIN, profiling runs only), docs/manual/profiling.md (the 2026-11-27 reasoning
  corrected: Godot 4.6 added GDScript Tracy support), tools/requirements-dev.txt (py-spy; needs ptrace rights on the test machine). Test:
  capture `bake/steps/bake_edges.gd` (the 208 s step with no clock) headless and one perf_quick room; deliver the top ten functions of each.
  Success: the edges step's cost is named to the function; the build is reproducible from the script. Limits: docs pin Tracy 0.13.0, ours is
  0.15.0 (two viewers or one tag); GDScript zones add overhead (read shares). Risk: low; 20-30 min of build; never ships. A decision line in the
  ADR index is due (ADR 0220 allows a debug tool that never ships and starts through the slots).
- 5b, custom Logger error ring. Goal: engine errors with GDScript backtraces kept in a ring and attached to a player's report. Files: new
  src/runtime/core/error_ring.gd (a Logger; engine 4.5 custom loggers and release backtraces), the report dialog, tests/test_support.gd
  (assert no engine error was logged). Writes `user://logs/errors-<session>.jsonl`; no transcript lines, nothing sent without the player's
  click. Success: a forced error in a release export shows file and line in the ring. Risk: low; privacy wording is the user's.

## Acceptance

- Slice 1: Step 0 finding recorded; one Wind owner (facts row, drawn_check), crowns, grass and thicket move with the reported weather, still in the map
  view, indoors 0; clip shown to the user before landing; GPU budget met.
- Slice 2: cloud shadows on land, water and clutter with the same wind; none when clear or overcast; budget met.
- Slice 3: side_draw long frames at least halved, pictures unchanged, bit-equal buffer rule test.
- Slice 4: far-band primitives down five-fold, PERF.44 rewritten, PERF.8 flat-card form closed, A/B pictures looked at.
- Slice 5: engine-Tracy build and py-spy flame graphs delivered with the top ten functions; error ring with backtrace in a release export.
- Each slice lands as its own branch (a slice may land alone); the ticket stays open until all five are done or dropped.

## Validation

Per slice: tools/quick_gate.sh on its branch; shader_compile_smoke on all three renderers (Slices 1, 2); tools/perf_quick.sh and the named probe
scenes with the success numbers above; clips and A/B pictures captured serially on the test machine. NO SLOT is incomplete, never a pass.

## Decisions and evidence

Source: <storage>/coordinator/FABLE-godot-hunt.md (Fable, 2026-12-04; top-5 section and sections 3.1, 3.2, L1, L2, O4, T1, T2). The user's words:
"FEAT ticket for all of this at once" and "The game weather provides wind information and clouds afaik."

User decisions still open from the report:
1. Wind: how much motion fits the muted, readable look at all, and how alive a calm day is. A clip is shown before Slice 1 lands. The prevailing west wind
   is now only the fallback where MUME sends no direction (see Step 0).
2. Cloud shadows (Slice 2): wanted or not; they touch the land's light. The user's remark on clouds suggests yes; confirm when Slice 1 is seen.
3. PERF.8 / PERF.44: agree to close the flat-picture form in favour of clustered far levels (Slice 4).
4. A profiling engine build (Slice 5a) reverses the 2026-11-27 choice (our own MumeTracy extension only); ADR 0220 allows a never-shipping tool.
5. Licences: nothing here brings third-party code into the game (technique ideas only; hexaquo and hdrsniped have no usable licence; py-spy MIT,
   Tracy BSD-3 are developer tools that never ship).
Not in this ticket, ready if wanted: SMAA row (0.25, rides with Slice 1), FLIP in capture_diff after FEAT.381 (0.5), accessibility audit (0.5),
PERF.22 cut to code-made occluders (2). Related: FEAT.375 (sky), FEAT.381 (pinned clock), FEAT.454 (sound), FEAT.376/377 (water), PERF.20/36/44/8, FIX.761.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: Slice 1 Step 0 (what MUME's weather carries), then the shader work; one slice per branch, one track at a time
Blockers / unverified: Slice 2 waits on Slice 1 and FEAT.375; user decisions above

Slice 5b (branch feat/505b-logger-ring, 2026-12-04): ErrorRing (src/runtime/core/error_ring.gd, facts row
report.engine_errors), a Logger added by MapExplorer in the game only, 12 entries of at most 400 characters, SCRIPT ERROR
words dropped, quoted values blanked, folders and user names redacted. The user, relayed by the coordinator, verbatim: "Yes,
plus attach the game version (setup versions), useful system information, drivers version, hardware. Though. We probably need
different buttons and different types of tickets - bugticket, which collects all this info and changerequest, which may be
good off with just software version." So (ADR 0250): only a bug ticket (MapeditRequest kind "bug") carries `engine_errors`
and `system` (SystemReport, row report.system_info); #createticket stays a change request; the consent text names what a
bug ticket sends. The bug button, the list shown before sending and intake are FEAT.506. Unverified: a release export's
backtraces (test machine), a live bug ticket (no button yet).

### 2026-12-04: slice 3 is a slice of PERF.50

Slice 3 (side pieces as whole MultiMesh buffers) is the means of PERF.50's first slice with PERF.14 (side_draw long frames); take it first of the performance work.
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

## Dependency taken from this record's own text, slice 2 (2026-12-25)

Depends on: FEAT.375

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
