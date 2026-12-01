# TODO

Open work for mume3d and the MMapper side behind it: what is not built, what was laid back, and
what waits for a decision, an asset, a live MUME session or a look on the real screen. Compiled
2026-09-25 from `CHANGELOG.md`, `docs/`, `README.md`, the working notes of the last rounds and the
project's standing rules, and tidied on 2026-10-01: what was done is out (`CHANGELOG.md` has the record)
and each item holds what is still open. Little was re-checked against the code while writing it, so
read the pointer before starting and expect a line to be slightly out of date; "(check: ...)" marks a
line nobody verified. When an item is done, delete it here and give it a `CHANGELOG.md` entry with its
reason.

**Toward the final image (the coordinator's assessment, 2026-10-03, asked by the user; read this first).** The
framework now has the shape we wanted, in layers that can each be redone and reviewed as diffs: MMapper's grid as the
map's truth; the rules' findings stored as data (R.4, `found.json`, `rule_settings.json`); hand and Pandora layers on
top (NOC, the Warrens, the Old Orc Caves, Moria, the block's six spaces, Hobbiton); the room readings as a fact layer
(the whole map read once, MMapper's flags as hard facts; `docs/readings-overview.md`); the relief and the bake from the
heightmap, Pandora's order and the texts, with the cliffs drawn from them; and the drawing on top (instances built
whole, path rules instead of lines (R.6), figures on the drawn ground, the batching's groundwork). It is applied end
to end in ONE place only, the mountain block (B.1, landed 2026-10-03, 2b3cc4d0). What separates it from the final
image, in the order to do it:
1. **The readings proofread and fed in** (docs/tasks/heavy-work/TASK.md tasks 0-2): the check map-wide, the escalation
   (the rr-6 supplement over the rr-5 rooms' guessed elevation), the user's review by class; then a proposal per
   consumer with a dry run and pictures (heights map-wide, skies and indoor rules, props, fog, sound and water,
   provenance for materials and wear, doors' looks, the surroundings as renderer hints). Until then the rest of the
   map looks as it did before the readings.
2. **The same recipe rolled out area by area**, the block as the model: Pandora's layout where Pandora has the rooms
   (spaces and outdoor rooms; west first, the user's grown-from-anchors method, B.3, is the outdoor form), heights from
   the texts with the per-side kinds (sheer, steep slope, scree, chasm, waterfall: B.4), the cliffs, the path rules on.
   Next candidates: the other mountain and hill areas (the Redhorn, B.5, has no Pandora 3D: flat on both maps), then
   the rest.
3. **The outdoors inside instances** (1.16): relief, the surround's ground and dressing, mazes not as a tidy grid.
4. **The rendering cost**: the batching's L3+ (P.1); the warm-up on Intel (P.14); the cliff rooms' iGPU round.
5. **The look sweep** (T.10) over all of Arda, pointed first where the readings disagree with today's rules, to find
   what still looks wrong.
6. **Seen on the real screen**: most of 2026-10-02/03's visual work has not been looked at in play; the pictures owed
   are listed in docs/handover-2026-10-03/*.md (taken on the laptop).
Later, last: MMapper as a headless backend and a Go service (6.9).

**The plan:** first the tools for editing the map (section 1), then reshape the map with them
(section 2), then let the filler run. The geometry is not there yet, so work that depends on final
room positions (the filler, the horizon's relief, explorer mode's fog extents) waits for it.

**Now (2026-10-08):** the work moved to the user's Arch desktop on 2026-10-08 (`docs/handover-2026-10-08/desktop.md`
is the state; `docs/handover.md` the rules for sessions). origin/main is f9acde8b. Landed on 2026-10-07/08, all in
`CHANGELOG.md`: the quick gate, the result cache and the verifier (T.18); the place readings' layouts (the orc mine,
the Dwarven hall, the catacombs valley, the troll cave, the mountain path, the chasm of Unqalome's third design:
B.6, FEAT.16); the Meshy community batch's first import group, the hobbit homes outside the Shire, the deathtrap's
post (FEAT.11) and `below: shown`; the map-editing block of the user's walk (MAPEDIT.16); the way kit (FEAT.12); the
camera kept out of the land (MAPEDIT.12). The full run on 22f68653 was 279 of 280; the one red test, `reach_preload_smoke`, is green since b245ad85,
where the user had its readiness threshold lowered from 90 to 70 % (T.18, P.15). Nobody has seen any of the night's work drawn: the looks, and the decisions that wait, are in U ("The
landings of 2026-10-07/08"). Open and next: the block's Bruinen move (MAPEDIT.16; its dark tower is made, branch
meshy-two, to land and to be looked at), the rule for a dwarven way with no leaf (U; the archway needed no model, A.15), the soil skirt's cost in a room built ahead (P.15, T.18), the next world
bake (B.6, FIX.90). Standing
from the "Now" of 2026-10-01 and not re-checked: the rest of section R, the user's iGPU round 6 on the laptop. The
major map study and the land-aware elevation fixes stay parked (Z).

## Paused 2026-10-11 (the user: "We have to save the tokens for the coming week. Can you wrap up the testing?")

Landed 2026-10-10/11 and waiting for the user's look: HUD rounds 2-4 and the map areas; the prioritised Log with its
combat/arrival filter (MMapper 5df7db64) and bleeding/wounds (MMapper f0cfba24, rebuild MMapper when not playing); the
arrow fixes (498 -> 349); the Farm House, MAPEDIT.26-27, Fornost's houses in half cells; facing ways; the forest band;
play-time writes on IoQueue. Next, nothing started:
- MAPEDIT.28 (Road to Fornost tower, miniature, gully moves) if not handed over; then terrain_smoke red on main.
- fill-stalls (forest fill reads models on the main thread; pre-warm) if not handed over; then MultiMesh build on a
  worker; the room data cache: Discovery forgets only the rooms beside, kept on disk between runs; C++ for the
  hotspot the fill sub-scopes name (step.land, scatter).
- The tree trial's 2k set: the user's walk (`MUME3D_TREE_TRIAL=1 ./run.sh`), then keep, tune or drop.
- The stack proposals (docs/tasks/arrows/PROPOSALS-stack-2026-10-11.md, 222) and the 31 held arrow fixes, for the user.
- HUD open: sentences cut beside the portrait; lowercase `[west]`; the prompt letters' order (R vs S, H).

## How to read an item

The architecture refactoring (R) is under way and comes first. Sections 1-12 follow the user's
priorities, 1 highest. The user's map requests queue first as MAPEDIT entries (triaged into FIX or FEAT items).
Cross-cutting lists come after them:
gameplay needs from the logs (G), performance (P), tests (T), assets (A), docs (D), the weather session (W), the live-session
checklist (L), screen checks (V) and the decisions waiting for the user (U). Each item has an id
and a rating:

- **F** feasibility: H can start now; M needs design, research or another item first; L blocked.
- **U** urgency and **I** importance: H, M or L.
- **C** complexity: S under a day; M a few days; L a week or more; XL several weeks.
- Tags: *user* waits for the user's decision or an asset they fetch. *live* can only be settled
  by a real MUME session. *screen* needs a real window on the user's screen, so ask first.
  *other session* means another session owns those files. *refine* means the user asked to talk the
  item through and shape it with them before anything is built. An item's **Open questions** line
  holds what the user still has to answer; U lists them all by item.

## Rules every item respects

- Verify headless: `./run.sh --headless --script tests/<name>.gd -- --map=/home/db/mume/adra.xml`.
  Off-screen captures with `xvfb-run` are fine, but say so. Anything that opens a window on the
  user's screen needs their OK first.
- MUME parsing goes in MMapper and is surfaced through GameObserver as an `MMapper.*` package. The
  client consumes it, with labelled stubs where the use comes later. The protocol spec
  is `docs/specs/mmapper_frontend_protocol_spec.md` (in git since 2026-09-29; the old path
  `/home/db/mume/mmapper_frontend_protocol_spec.md` is a symlink to it on the first machine).
- Local spaces and the project's own coordinates live in mume3d, never in MMapper. Positions are
  floats in a parent frame. Edits are overlay lines with their origin and stay easy to revert. The
  minimap stays a plain 2D view of MMapper's grid, with its closed list: terrain, roads, shops,
  guilds, walls, doors and one-ways.
- Every prop keeps the reason it is in the room: seeded, read from the words, placed by hand, or
  observed live.
- Use a muted, earthy Tolkien palette. Strong regional looks are only for places like Moria and
  Mirkwood, and nothing is cartoonish or modern. Nothing may darken or hide the map at the expense
  of reading it. Screen text stays small and restrained, and play mode gets no new tooltips, except the hover cards the user asked
  for on 2026-10-01: a mob's known stats and an inventory item's stats (12.7), and the zone name on hover (2026-10-06, FEAT.6).
- Letter keys and Tab are for play. Camera, view and interface functions go in the menu.
- Nobody in the player's room stands behind the player or the camera.
- The player's vitals live in the player's frame, top left (`src/hud/unit_frame.gd`, 8.1); the
  vital orbs are gone. What comes next for it (affects, mood, the status panel) attaches to it or
  under it rather than elsewhere on screen.
- Every change gets a `CHANGELOG.md` entry with its reason and what is unverified. Commit and push
  mume3d and MMapper after each big change, leaving other sessions' files out. Never stash, reset or
  check out. Run no review pass unless the user asks.
- Commit assets as they are, except the EmacEArt town pack, which `tools/install-town-pack.sh`
  installs. Record every pack in `data/asset-provenance.json`. Raise any licence that forbids
  redistribution before committing.

**Context:** `README.md`; `CHANGELOG.md` (newest first, with reasons); in `docs/`: the geometry
(geometry-review, geometry-ops, geometry-editor, room-rectangles, local-spaces, editor, map-report,
visual-checks, handover), the world (map-loader, world-surface, horizon, weather, explorer-mode,
props, room-content-survey, map-variety-plan, performance), the people and the fight (combat,
combat-messages, notables, mob-data, socials, player-needs, collector), the interface (inventory,
powwow-ideas), the models (models-pipeline, model-coverage, packs-wanted) and `docs/history/` (the
2026-09-18 map-integration proposal and the abandoned MMapper reshaping spec);
`assets/creatures/README.md`. The working notes of the 2026-09-24/25 rounds are outside git in
`~/.claude/projects/-home-db-mume/03894334-3dc5-4363-98e7-6f299335ed0c/scratch-backup/`: `notes*/`,
`perf/answer.md`, and `mapsurvey/survey.md` with its JSON and `run_all.py`.

---

## R. The architecture refactoring (under way)

- **R.1 Modularize mume3d** (F M · U H · I H · C XL) *user, refine*. The code review of 2026-09-30
  (`docs/review-2026-09-30/report-part1.md` §4, `report-final.md` §7) found the load pipeline hand-copied in 11
  places, a 35-file dependency cycle, 72 string lookups on `app`, ground height, colour and lighting in 3-4 copies
  (the root of the seams), and no frame budget or CI. `docs/architecture-plan.md` is plan v2, adopted by the user
  with D1-D5; its Progress table has every package. Landed: phase 0 (`tools/land.sh`, `claim.sh`, the test tiers,
  the lint, enforced since 27a5da8), phase 1 (1.1-1.13, 1.8, 1.8b) and phase 2 (level 0 kept in memory, steps 0-8).
  Open:
  - the cut-over (0.6/D4): the lint is enforced; `CLAUDE.md`'s landing rule is still to be pointed at
    `tools/land.sh` (the text is drafted; the coordinator or the user applies it);
  - 1.12c: `placed_ways()` taking the new layout, so that `relayout()` can prepare the vertical ways; the overlay
    reload's worst frame is about 635 ms, about 525 of it `LayoutPipeline.commit()` seating them on the main thread;
  - the cycle's last edge, `map_overlay` → `MapTerrain.accent_draws` (with phase 3's move of the seeded props);
  - phase 3, the big files by extraction (map_room_view, map_playground, map_layout, map_overlay, geometry_ops);
  - world_terrain's own budget into `FrameBudget`;
  - D6 *user*: `adopt_overlay` onto the pipeline, or left as it is (plan §7);
  - "Step 7 left" and "Step 8 left" in `docs/level0-resident-design.md` (small);
  - the fold-ins from R5b: the stretch basis, the miniature root's scale and roofs on rectangles (1.19);
  - P.11's follow-ups (measured 2026-10-01: further CPU parallelism no longer waits on it).
- **R.2 After R.1: the straight seams the footprint blend left** (F H · U H · I M · C M) *user, 2026-09-30*. The
  portal-footprint blend (the barrow at 7589; `docs/local-spaces.md` "As built, the portal-footprint blend") wanders
  only where a footprint meets open land; its sides facing a room or another footprint stay straight and keep their
  step of height (the Angmar barrow stands 1.4 over the Strange-looking Hill), the land draws no roads into a
  footprint it paints, and every room's own ground is still a square plate with straight edges against the land
  (review E1, "one GroundModel"). The user, seeing the captures: a TODO for after the refactor.
  The user, 2026-10-01: in terrain with many ups and downs, shrink each room's flat, square plate in general (its
  size following the local slope), so the ground between rooms can blend in smoother edges; with R.3's ledges.
  Captures: `/home/aza/mume/handover-files/todo-handover-session/followups/r5b-blend/`.

- **Next: the map analysis and the imagery analysis** *user, 2026-10-02*. (1) The map analysis: R.5, the room
  reading, every room's text read by a model into structured features (`docs/room-reading.md`; being made run-ready
  by "mume3d performance recheck"). (2) The imagery analysis: T.10, pictures of most of Arda checked by a model for
  anomalies, traced to causes and fixes. The order (the coordinator's recommendation; the user was unsure): first a
  pilot of both on one window, before and after (`docs/tasks/zone-pilot/TASK.md`: 20x20 cells of the Trollshaws south of the
  Warrens, 289 rooms, run on the user's other account); then the reading of the whole map, which needs no rendering and feeds
  the pictures' check; the whole-map pictures after R and P.1 settle, since the batching changes the look.
  - **The surroundings as hints for the renderer** *user, 2026-10-02*: "The height though might be interesting ... As a
    hint for renderer". rr-5 keeps a room's own `elevation` apart from what is around it, and records the
    surroundings with their sides: `relief` rises_toward, falls_toward, drop (side), cliff (side, above or below,
    material, height), slope (direction, steepness), blocked (direction, by what), and `position` view and landmark
    (bearing). Use them to shape the land and the backdrop AROUND the room, not the room itself: a cliff wall on the
    named side, a drop or a valley seen below on one side, a hill rising to the north, a far range on a bearing. Feeds
    the relief solve's cues (docs/relief-reading.md section 7, the grid cues) and the cliff look; waits, like the rest
    of the readings, until more results are in.
  - **rr-6: extract as much as a 3D game can use** *user, 2026-10-02*: "We have to add the fields for stuff like fog,
    mist etc. Note things we can really use in a 3d game", and "We need to extract as much data as possible.
    Procedural reading of the data will then be improved step by step." So the reading gathers broadly now, and the
    client's procedural use of each field (fog volumes, particles, positional sound, light, ground cover, water,
    walls) grows later, one field at a time, from data already stored. For rr-6, with the elevation fix (the user
    dislikes rr-5's guessed elevation, 60% of rooms): the sparse rows proposed in
    `docs/tasks/room-reading-run/TASK.md` (Progress, 2026-10-02): `ambience.fog`, `ambience.particles`,
    `ambience.sound`, `ambience.wind`, `light.look` (the look only; MMapper's flags decide sun and light), `ground.cover`,
    `water.current` and `water.feature`, `blocked`, `door.look` for hidden doors, `height`, `view`, `prop.sign_text`
    and `forage`. Sound in more depth too: sounds heard only now and then (a distant horn), and what the ground sounds
    like underfoot (gravel, wood, water, snow) for footsteps. The rr-5 rooms read so far (about 4,700) and the
    held batches get the new fields in a second, smaller pass.
- **R.3 Ground and height unification** (F H · U H · I H · C XL) *the user, 2026-10-03*. FIX.44-46 were one class of
  fault: two pieces that must meet work out their heights on their own (about ten drifting copies: floor vs drawn land,
  continuous vs triangulated ground, LAND_UNDER four times, swim per room vs water painted per pixel, ground built under
  contents-scaled frames), and floors are open sheets with the land cut away under them. `docs/ground-unification.md`
  holds the design and the user's decisions (one surface query reading the kept floor grid; the land follows the
  settled floors; soil skirts as the step lip generalised along the wandering edge, no bedrock slab, no shadows;
  instances stay in shared coordinates; light stays global). Packages: P0 audit first, then the kept grid, P1 the
  surface query and P1b the land following the floors in parallel; P2 the land frame and P3 the skirts after the
  audit's counts. Also R.3's: FIX.36's three options as the user chose them (see FIX.36), and Y.2b (the bands' and
  hedges' straight runs along cell edges; follows the wandering edge line the skirts use).
  Done: P0, the audit (docs/ground-audit-2026-10-03.md); the pre-step (2026-10-04): every shaped floor's mesh keeps
  the grid it was laid on (MapTerrain.relief_grid(), keep_grid(), grid_height()) and MapTerrain.ground_height() reads it
  once the mesh has its surface, so what stands on a floor cut by holes stands on its triangles (audit c: 0 of 19 cut
  floors in 15 rounds; the whole map had 27 of 1,143). Next: P1, the surface query on that grid.
  - P1 in part (2026-10-04, branch soil-p1): `GroundField.surface(x, z, y_hint)` (src/ground/ground_field.gd) over
    MapTerrain.surface_room() (the kept grid), level floors and LandHeight, with the water kinds (land, bank, shallow,
    open, deck, under_deck) from a CPU copy of the floor shader's pool and river-course channel, read off the floor
    material's own uniforms (tests/ground_field_smoke.gd: constants and formula held to the shader, grid equality on 50
    floors, 5939, a course room, 5375's deck, the land). The eased rooms' builders (plinths' ground_beyond(), the
    ledges' lie, the abutments' bank edge, a space's inside side door) read TerrainFacts.drawn_height() (the mesh's own
    function and triangles) instead of relief_height(); the Solver's ground_at() stays (layout time). Figures: the body,
    the ghost and the crowd take their water from the ground under their feet (Walker.water_at()); the first-person eye
    swimming follows the body's lowering. The ground pile stands on the drawn ground; LAND_UNDER is defined once (the
    land shader's `base` set from it). Architecture rule `relief_height` (allowlisted: shading, the Solver, the audit).
  - P1 closed (2026-10-04, branch soil-p1b): the crowd's stand points and walks on GroundField.stand_y() (level floors,
    bridge decks at the deck, the land within half a storey, the instance sea's surface; RoomOccupants.ground set by the
    navigator); props on the drawn ground (MapTerrain.ground_height(), the same grid) and a boat's ashore() by the painted
    water's margin at its circles; the click pick (RoomMenu.ground_hit(), which the geometry editor's press takes through
    room_at_screen()) marched against the drawn ground, LayoutLand.ray_floor() left for the land and rooms not built;
    a path's walk stood by the field and swum or floated where its course crosses open water (Walker.path_waters());
    MapTerrain.ground_at()/on_ground() gone; the water copy is the shader's whole river branch (rapids' narrowing, a
    course's mouth and marsh stop, lake and wide-river shores, banks along land and straight sides, quay corners,
    funnels), held to the shader's lines by ground_field_smoke; architecture rule `place_read` (layout.floor_of()/
    land_at() outside src/map and src/ground; today's readers allowlisted with reasons). Bands (room_bands.gd,
    side_kind_bands.gd) keep their own reads: built on workers from ctx, they read the room's own drawn floor (the same
    triangles) and the room across by its function (up to 0.19 off its mesh), which GroundField (main thread, built
    views) cannot be asked for. Next for the water: hand the mask to the shader as data (one CPU field, the shader
    reading it) rather than keeping two copies of ~300 lines in step; the copy is now large enough that this is the
    simpler way to keep paint and query from drifting.
    - Open questions: should a figure in a river course's shallow edge (inside the channel by less than 1 unit) wade
      rather than swim, as now, or swim from the painted edge on? Unseen: the eye height swimming (now 0.55 of the body
      over the water treading, about 0.37 swimming along, was 0.32 flat).
  - P3 done (2026-10-05, branch soil-p3): soil skirts and the lower-ground rule. `SoilSkirt` (src/rooms/soil_skirt.gd)
    hangs a curtain of soil from every floor edge, as the shader draws it (its wandering line round span ends and
    corners, the road's fray), that stands more than 0.08 over the ground across, down to under the lower of the two;
    in the room's Ground, no shadow, the ground's tint to earth to rock by vertex colour; the LAND_DROP floor copy is
    gone (fewer triangles than before: 23,852 floor triangles a window of 40 rooms, now 18,907 + 863 of skirts). Walls'
    pieces, seams, hedges, the boundary's stones and the bands onto the land stand on the lower ground they straddle
    (MapRoomView.foot_ground(), reach_to_ground(), RoomBands.beyond_ground()). Audit b, default rounds: 123 open or short
    sides -> 7; `--settled=24`: 211 -> 11; a's "over the land across" 143 -> 23 (default), 124 -> 15 (settled); whole map: b 5,304 (2026-10-03) -> 1,295 (515 up a tree or raised by design; world/world corners 802 -> 1), stone walls over the land 2,287 -> 90.
    docs/ground-unification.md, open item 7, has the rest. Left: bands over a room across (both rooms build the one band;
    69 pieces in the settled rounds), the door leaves (room_doors.gd, another session's), FIX.36 (3) the portal ground
    seated on the land (done 2026-10-05, below), instance skirts (none measured).
    - Unseen (nothing rendered): the skirts' look and colours, the walls reaching down to the land, the road's fray.
  - FIX.36 (3) done (2026-10-05, branch soil-r3tail): a portal's footprint ground seated on the land. A footprint whose
    level stands more than a storey off the land drawn over its cells somewhere (the bake's SEAT_LIMIT rule, over the
    drawn land: the bake lays its texels level, the land falls away between them) lies on that land, its model on it
    (LocalSpaceRoot.seated_space(), seat_of()); every footprint's ground comes down to a lower room or footprint across
    a straight side (across_level()). ground_audit_smoke k: worst 8.90 -> 3.18 (2547805 -> 0.19), 3-10 10 -> 2; 34 level
    grounds within a storey stand 1-3.2 over the land hidden under them. docs/ground-unification.md, open item 10.
    - Unseen (nothing rendered): the seated slopes, the models on them, the eased steps down.
  Built 2026-10-03..05 (P0 audit, the kept grid, P1 surface query, the audit h fix, the ground digests on a fixed test map; branches soil-p1, soil-p1b, soil-r3tail, soil-fixture); history in docs/history/todo-done-2026-10.md.
  - P2 done (2026-10-05, branch soil-p2): the ground in its own land-scale frame. Every room view has a `Ground` child
    (MapRoomView.ground; ground_basis() turns a mild miniature's scale back, identity for any other room) holding
    everything that meets the ground: floor, faces, lips, ribs, corner masses, plinths, terraces, the ways up and down and
    their walk route (MapWindow.in_ground(), ground_placement()), path climbs, steep marks, abutments, a tree's ground.
    A side's faces stand in a Ground holder per side or piece (ground_side(), land_segment) that shows with the wall's
    shell (show_side()). LocalSpaceRoot.is_land_scaled() and its name list are gone; in_room() keeps a mild miniature's
    spot heights at the land's. And FIX.36 (1) (see FIX.36): RoomFacts.land_cell() for the ground's rules, so a group of
    mild miniatures takes the cliff look; a lone one is squeezed (MapElevation.squeezed()). ground_audit_smoke: e 37 -> 0,
    i 203 -> 0 (both now clean checks). docs/ground-unification.md, open item 6, has the rest.
    - Open questions: is "squeezed onto the parent's trail or land" read right as the lone room's ground running on into
      every room beside it as a slope (no face, however high the step; climbs and built rooms keep theirs), or should the
      lone room's floor itself be moved onto its parent's height (a layout change)? Unseen: the group cliffs, the lone
      rooms' slopes (up to 31.6 over half a cell each side at 8223 Mountain Peak), ways and ledges at the land's scale.
  - P1b done (2026-10-04, branch soil-land): the land follows the settled floors. The layout's land sampler is a
    `SettledLand` (src/world/settled_land.gd); `LayoutLand.settled_heights()` stamps the floors settle_surface() moved
    off the baked land (rivers under bridges and their course's dip, banks lifted, town plates; not caves, tunnels,
    the water's bottom or a bridge's deck) into a copy of the baked heights, under the room and one texel round it;
    `height_at()` stays the baked land settle_surface() reads; WorldTerrain shows the stamped copy as the surface's
    heights and texture (`show_settled()`), so the shader, LandHeight, lands_between(), land_edge() and the probes read
    one image. At load in the client rather than in the bake (docs/ground-unification.md, open item 5, says why). And
    FIX.36 (2), the rock face on steep land. `tests/world_surface_smoke.gd` checks it; `ground_audit_smoke --settled`
    measures rounds round the stamped rooms. Unseen: the river dipped and the banks raised in the land, the town
    plates' edges, the rock faces (nothing was rendered). Left to P3: the LAND_UNDER slit (0.3-0.6) where the land now
    meets a town plate or a lifted bank, which a plinth or nothing covered before.

  **Decided 2026-10-05 (left to the Coordinator by the user):** the lone relief room squeezed onto its parent's land
  keeps its ground running on as a slope (no layout change). The new terrain shaders' GPU compile (shader_compile_smoke
  under xvfb, off screen) was left to the Coordinator too: allowed as one off-screen run, named as such.
## MAPEDIT. The user's map requests (queue)

The user's requests from checking the map (offline or live), in their words, as they come (the user, 2026-10-04). An
entry stays here until it is sorted out. If it is only data (a hand placement, an instance, a moved room), the owner
does it as a map edit and the entry is closed here. If a bug in the code is behind it, it gets a FIX item (FIXME,
below); if it needs a capability that does not exist yet, a FEAT item (the list at the end of this section). The
entry then names its ticket. The Coordinator records each request and names the owner; ids are never reused.

- **MAPEDIT.28 The camp and the Decaying Tower on the Road to Fornost** *the user, 2026-10-11: "117950 is a tower, some
  small, decayed tower and it should be squeezed into 117943. rooms from 117803 to 117935 should be a miniature. 117815
  and its adjacent rooms, up to 117818 should be just moved where they belong on the map, without the arrow. Then
  everything should fit."* He chose reading C, the camp (not the 9-room chain, not the id range, which holds 83
  Chetwood and Midgewater rooms). **Done 2026-10-11, branch mapedit28-decaying-tower**: one hand spec,
  tools/place_by_hand/mapedit28_decaying_tower.json. The rule's patch:mume:14342778 rejected; the camp's 28 rooms
  are the hand miniature space:mume:6745393 in the one cell (228,-60) east of 117802 (scale 1/7), 117803 walked west
  to 117802 and 117935 (stretched to the camp's east side) walked east to 117818; the tower house:mume:10765055
  stands by hand in the south half of 117943's own cell, 117951 a storey over 117950; Creek Gap and the 7 rooms only
  reachable through it (117816-117818, 117820, 117821, 117952, 117953) stand in the world beside 117814 as their exits
  say. Arrows 2 -> 0, direction failures 2 -> 0 in the area, none new map-wide. Owed: the found refresh (7 entries,
  all explained). Not seen in the game.
- **MAPEDIT.27 The land under the miniatures flows into their rooms** *the user, 2026-10-11: "Miniatures often have a
  slight issue with this back terrain flowing into the rooms" (13789 Inside the Gate, the Dunland village slot A015,
  space:mume:10514720) and "Same issue with the back texture in the room 13696 or west of it" (a pale sheet of land
  over the water at the Wooden Bridge 13767, A018, space:mume:8752658)*. The user chose (c): (b) the client lays the
  land level now, and the bake clears the classes too, for the next bake. **(b) done 2026-10-11, branch
  miniature-ground**: LayoutLand.settled_heights() lays every miniature standing on the land (211 on adra.xml; the
  64 all caves, tunnels or water left as they were) 0.05 under its lowest floor, its bridges' and rooms' water dipped,
  the land round it eased over a ring of a cell with a wandering line; SettledLand.drawn_classes() lays the footprint
  with the miniature's own ground (the commonest of its open rooms', FIELD for houses alone; not its anchor's, which
  for A015 is the ford). Census: land over the floor in the open part 12 -> 0 (16 counted with the rooms' texels),
  a class not its own 29 -> 0 of the 211 (10 of the 29 are caves, whose land is the hill, left out on purpose).
  **Waiting for the next bake**: tools/world_bake.py clear_footprint_classes() clears forest and water under the
  footprints (unit-tested; no scratch bake run). Not seen in the game: no picture was taken.
- **MAPEDIT.26 Dunland: the Natural Bridge over the fissure** *the user, 2026-10-11: "Room 17898 must be above room
  13812. Its a bridge above a "tunnel", just move it, place the bridge, even without the water"*. **Done 2026-10-11,
  branch farm-and-directions** (39bdc00d): a hand line stands 17898 in 13812's cell with `over: true`, and
  LayoutLand.rivers_under() puts the dry room under its deck as a river under its bridge (no water); 13823 and 13783
  meet it north and south without moving; 4 arrows gone. Owed: found.json's `under` takes 13812 at the next found
  refresh.
- **MAPEDIT.25 The Falls of the Glanduin: In the Rushing Torrent as an instance behind a falling waterfall** *the user,
  2026-10-10: "Make 119476 and room E U an instance, hidden behind the actual waterfall, which is actually falling. You
  can add some hint, that there is something to the east, but otherwise 12353 and 12354 should look like a normal
  waterfall falling into 12353. To the east there might be some dark opening behind the waterfall, nothing else. No
  rendering of the outside rooms. Make it a manual adjustment if needed, remember it."* The rule S-2 ("displaced") made
  patch:mume:14119973 (In the Rushing Torrent 119476, In an Underground Spring 119477, A Subterranean Alcove 119478 in
  its nested cave) a miniature drawn on the east side of At the Bottom of the Falls (12353); and no fall was drawn, the
  readings giving 12353 and 12354 a fall between storeys their up and down exits do not stack.
  **Done 2026-10-10 by hand (branch falls-hand-fixes)**: spaces.json and readings.json entries, tests/falls_hand_smoke.gd; history in docs/history/todo-done-2026-10.md.
  Unseen (nothing rendered): the curtain, the opening's size and darkness.
- **MAPEDIT.24 Buckland's North-Gate** *the user, 2026-10-10, with a picture of 3088 Behind the North-Gate of Buckland
  (mume 102737): "The fence has no visible door or opening."* A low post-and-rail fence ran across the north side with no
  way through: the north exit to East of the Bridge (97501) is DOOR + ROAD, HIDDEN on 3088's side, and door_look() made
  it a fence (the words' "gate") whose gate bay a secret door draws as more fence. The words: "The High Hay runs down to
  the Brandywine here, a tall and thick defensive hedge"; 97501: "a gate in a tall hedgerow to the south - the High Hay".
  **Done 2026-10-10 by hand (branch mapedit24-buckland-gate)**: hand hedge-and-gate entries for 3088, 97501 and 2679, tests/buckland_gate_smoke.gd; history in docs/history/todo-done-2026-10.md.
  Unseen (nothing rendered): the Hay's height (1.4 times the band's), the gate's size (a field gate, 1.2 high) in it.
- **MAPEDIT.23 The ridge over the Old East Road (5558 On a Ridge) stands barely above the road** *the user, 2026-10-10,
  in the game: "Shouldn't this room be higher the surrounding? 5558"*. Its words: "The view is spectacular up here on the
  ridge and down below, to the south, lies the Old East Road." After the one bake (cb9184de): 5558 at 6.81, its only exit
  north 5559 Rising Plains 5.08, the road south 5543 4.80, 5542 5.00; its neighbour 5572 "Ridge" at 4.80, lower than the
  plains beside the road (5573/5574 5.3-5.9). Y.1's per-room cap (2.3) could not lift it. Fix by hand (a single odd
  place): raise the ridge line (5558, 5572 and the ridge's other rooms east and west by their words) clearly over the
  road, a storey or so, in terrain_facts_hand, with the next bake (with the falls step, Y.15). Owner: the Open area
  session when the user says go for that bake.
- **MAPEDIT.22 Durin's Chimney: the vast chasm, and the tower out in it** *the user, 2026-10-09: "The durins chimney
  shouldn't look like this i guess. Also the issue is that the chimney apparently goes up in a wast chasm, right? So we
  likely need to rework the layout and exteriors of the room to show the wast chasm and then somewhere there on every
  level should be the chimney going up. May be it should look exactly like right now, but be more distant from the
  rooms, out there in the chasm."* Today (landed 05505397) the tower is seven sections, one a level, stood by hand in
  each level's room (data/overlays/readings.json `hand` chimney_tower), at the bridge's middle or beside it, inside the
  room's own frame. Wanted: the Chimney's rooms laid out and dressed as ledges, bridges and galleries round one vast
  open shaft (open sides, the depth below, the dark above), and the tower standing once in the shaft's middle, away
  from the rooms, seen from every level. Rework of layout and exteriors (docs/durins-chimney-and-tower.md has the
  levels and the rooms' words); likely a FEAT.

  - Open questions: the shaft built in code (open sides over a void, the levels as ledges) or a generated model of the
    chasm's walls; and whether the seven sections become one tower standing once in the shaft.
- **MAPEDIT.21 The statuary door of A Great Hall (34276 south, to 38018) needs its own model** *the user, 2026-10-09:
  "The statuary door model must be replaced :)"*. A hidden door named "statuary": today the wall's own slab turning on
  its hinge, with a plain timber leaf and trim laid on the face it opens from (RoomDoors.dress_one_sided()), all built
  in code. Wanted: a model, a door hidden among statues in the dwarven hall (for the Meshy list, with the room's words
  and its culture), and every door named "statuary" drawn with it. Likely a FEAT: door models by the door's name.

  - **Decided 2026-10-09** (the user): a table of door models by the door's name (data/door_models.json), "statuary"
    its first entry; further names one entry and one generated model at a time, each with the user's yes on the cost.
  - **Done 2026-10-10** (branch statuary-door-model): the statuary door model made (about 21 Meshy credits, the user: use this one) and drawn on both doors; history in docs/history/todo-done-2026-10.md.
- **MAPEDIT.20 Columns stand too dense in A Great Hall (34276), Moria** *the user, 2026-10-09: "some columns are
  standing too dense, like 34276. Even if it should be a circle, it should be wider"*. The room says "Two parallel
  lines of large pillars march down the centre of this major road"; PropArrangement reads that as rows ("march down"),
  not a ring, and stands 4 a row, 3.7 apart along the hall and 3.5 either side of its middle (ROW_ALONG, ROW_ACROSS in
  room units of a full cell), the same in a hall drawn smaller. Not looked at yet; the same rule stands every "rows"
  room (42 of them). Likely a FIX: rows and rings spaced from the room's drawn size, wider in the great halls.

  **Done 2026-10-09** (4039ec3f): rows of three, 5.4 apart, 4.0 either side of the middle, in every room of rows (42).
- **MAPEDIT.1** done 2026-10-08: A Watery Cave as an instance with its visible mouth north of the Grey Havens model; see docs/history/todo-done-2026-10.md
- **MAPEDIT.2 Rocks along the gulf where the words say deep water and huge waves** *the user, 2026-10-04, same
  screenshot*: "the walls in the water - they should be replaced by something. There is no exit, but the
  descriptions clearly state that there are no wall, but deep water with huge waves. So we need to replace the rocks
  with that too." The water rooms' exitless west sides are drawn as rock banks. Ticket: FIX.69(a) (the `sea_edge`
  side kind: open water beyond, no wall; deep water and breaking waves where the words say so). Owner: Map Analysis
  (the FIX.69(a) + FIX.73 package).

- **MAPEDIT.3 Rooms aboard big boats and ferries drawn as a walled paved yard on bare land** *the user, 2026-10-04,
  screenshot inside Aboard a Large Fishing Boat (#1725, ship:hand:fishing-boat, CITY)*: "Add TODO to fix the room n
  board of big boats and ferries. They cannot be like this, without water outside too." Inside the ship instance the
  room is drawn as a town room: stone paving, stone walls, a gap north, bare grassland round it. Ticket: FIX.77.

- **MAPEDIT.4 A Grey Havens block stands apart from the city across water** *the user, 2026-10-04, screenshot by
  Starlight Garden (#1636, 44,-79, in patch:mume:10231973)*: "This has to be part of the city, not some separate block."
  North of the garden and its plank deck, a walled block with two roofed houses stands alone across a strip of sea
  that runs between it and the town's paving. Ticket: FIX.78.
  The user, next: "Also 1633 and its easter rooms cannot be separate instances. They got to be part of the city", and
  "Dammit and 1709, it got to be all ALL ROOMS IN THE CITY part of the city, just up there, nbot in some field as a
  single room!" So FIX.78 covers every room of the Grey Havens drawn as a separate instance or a lone room outside the
  city, and the same pattern in the other towns is counted. Done on branch fix78-havens-block (FIX.78), unseen; the
  other towns (Bree, Ost-in-Edhil, Fornost) on fix78-towns, unseen.

- **MAPEDIT.5 The sea's sides: an explicit list, the shoreline rule dropped** *the user, 2026-10-04*: "That would be:
  104384, 104385, 104386, 104387, 104388, 104389, 104390, 104391, 104392. Rooms like 108298, 1368, 1367 should have a wall
  to the west, where it is due. Shoreline rule is a mistake and only exceptions should be treated differently. A few
  more exceptions: 110691, 110690, 110701, 110700, 110698, 110699, 110704, 110563" (with 104383 named before). So
  FIX.69(a)'s inferred sea_edge sides go; only the listed rooms are open sea (or a sea cliff with rocks along its top,
  like 255, where the words say cliff); every other room keeps its usual walls. Owner: Map soil (soil-crag amendment).
- **MAPEDIT.6 Two underwater rooms under the sea** *the user, 2026-10-04*: "110719 and 110720 should be an underwater
  rooms UNDER the sea, below 110683": stacked under 110683 (up is up), drawn under the water's surface. Hand data in
  spaces.json, after FIX.78's Grey Havens pass (same file).
  Done on branch fix78-havens-block (tools/place_by_hand/gulf_wreck.json): a hand stack of the Shallow Gulf (110683)
  in its own cell, the Sunken Wreck (110719) and Inside a Sunken Ship (110720) a storey under it in its north and
  south halves; every exit meets. Unseen: how the stack draws a water room and the rooms under the water.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/MAPEDIT6-110683-before.png, MAPEDIT6-110719-before.png): from the Shallow
  Gulf only the water's surface shows; in the Sunken Wreck a sea-bed floor with caustics, rocks round it, a boat. Two
  thin straight brown lines lie on the water at 110683 (one more at 110690): with the sea's rim (MAPEDIT.5).

- **MAPEDIT.7 Out of the Small Hut (7730) the body sinks into Base of a Cliff (7623) and the view goes through the ground**
  *the user, 2026-10-04, screenshot from under the hut*: "When going in and out of the 7730. After you walk out the
  small hut, you land in the souther room, but a bit closer to the northern edge. And in this case you "sink" a bit and
  start seeing through. No soil also?" 7730 (405,-57, exits south to 7623 and up, CLIMB, to 7731) stands over 7623's
  north edge; the hut is drawn floating with no soil under it, and the body's landing spot near 7623's north edge is
  below the drawn ground. Ticket: FIX.79.
  **Built on soil-hut (Map soil), unseen:** map-wide, not only the hut (the user: "happens all over across the map"):
  every arrival ended on the room's floor plane; Walker.player_spot() now stands on the room's own drawn ground
  (Walker.on_drawn_ground()). A survey of 574-652 rooms found 420-526 of 2870-3260 arrival spots more than 0.1 under or
  over the drawn ground before (field, forest, hills, mountains, roads, shallows; up to 2.8), 0 after
  (tests/walk_ground_smoke.gd --survey=N). The hut standing over the hillside with nothing under it is P3's (soil skirts).

- **MAPEDIT.8 The Redhorn Pass drawn as a path in a valley, not a cliff serpentine** *the user, 2026-10-04*: "What
  happened to redhorn pass? According to the map and descriptions it should be the scarries serpantine with dropping
  down cliffs. somehow from the room 15166 and further deeper to the east it goes lower and lower and lower. It is a
  path in a valley instead of cliffs." 15166 The Redhorn Pass (372,-151): "If you leave the Redhorn Pass, you may
  certainly find a bad end at the bottom of a cliff." Its package (TODO B.5; the first try, branch worktree-agent-a6b9c747390b1ba72, is retired as tag archive/worktree-agent-a6b9c747390b1ba72,
  plan doc 2.12) never landed. Ticket: B.5 (the pass on a ledge winding along the mountain, the land falling away in
  cliffs beside it, by the words and the readings' heights).
  **Looked at 2026-10-08 (worker "mountains"; captures-2026-10-08/mountains/mapedit8-15166-wide-north/-east-before.png, the afters are the
  same picture: nothing here changes without a bake).** What main draws: the road climbs as the words say (floors
  82.6 at 15164 to 123.4 at 15255, the crest 126.4; tools/redhorn_probe.gd), but it runs on a broad smooth ridge:
  the land beside it follows the rooms (area_land()'s membrane), so a face stands only at the 12 hand drops and
  where two lanes stand apart. Not a serpentine between cliffs. **For the next bake, exactly:** (a) more hand drops
  in `data/world/bake.json` `facts.areas.redhorn.drops` (the shape of the 12 there; each a side with no way):
  `{"room": "15161", "side": "south", "depth": 10, "reach": 2.0}` ("a steep slope covered by fallen boulders blocks
  your way south": a slope, so the longer reach); `15166` north and south, depth 14 ("you will be sliding down the
  mountain side among tons of loose rocks ... a bad end at the bottom of a cliff"; no side is named, both have no
  way); `15256` south, depth 12 ("the valley between Caradhras and its nearest southern neighbour"; today 6.1 and no
  face); `15259` south, depth 14 ("compared to the mountain side west and south"; today 9.2); (b) drop_land() only
  lowers ("the land is never raised"): the words that say the mountain RISES beside the road need its mirror, a
  `walls` list of the same shape raising the land past a side: `15167` north 12 ("To the north, the mountain side
  is too steep for climbing"), `15279` north 10 and west 10 ("the rock walls rising high to the west and north";
  its west is the fall 15252's cell, see MAPEDIT.11 and U), `15254` north 8 ("the mountain races upward in the
  northeast"); (c) one order fact in `data/world/terrain_facts_hand.json`: `{"id": "hand:redhorn-16292-16350",
  "kind": "order", "a": <16292's key>, "b": "mume:11552335", "value": 4.0, "evidence": "MAPEDIT.13: Threshold of
  Moria: Moria's eastern gate stands proudly at the top of this aged, marble stair"}`: the Threshold stands in a pit
  today (56.9; the rooms west, north and south of it at 69 to 71).

- **MAPEDIT.9 The Redhorn Pass drawn as a round rock dome, not a pass** *the user, 2026-10-05, screenshot standing in
  The Redhorn Pass (#15161, mume 6842039, 369,-151, after the Redhorn re-bake c9f5bd7a and R.3 P1b-P3)*: "Add this map
  bugs to todo" (no words beyond that; read from the picture, to be confirmed). The room stands on top of a smooth,
  faceted, sand-grey rock dome with a lone dark boulder on its crown and a few bushes stuck to its flank, steep slopes
  falling away on every side; no path is drawn, nothing reads as a pass, and the "steep slope covered by fallen boulders"
  that blocks the way south is not there as boulders. The words: "You can travel along a mountain pass north or west,
  but a steep slope covered by fallen boulders blocks your way south." Wanted (MAPEDIT.8's sense): a path on a ledge
  winding along the mountain north and west, cliffs or a boulder-strewn slope beside it to the south. Owner: Map soil
  (B.5 / R.3). Open questions: is it the dome shape, the missing path, the rock material, or all of these?

  Triage FIX.81 (Map soil, 2026-10-05) in docs/history/todo-done-2026-10.md.
  **Built on fix81-82-redhorn (2026-10-07), unseen (nothing rendered).** By the rule, map-wide: a road or trail of
  hill or mountain country (a way flagged ROAD between two rooms of one cell, one of them HILLS or MOUNTAINS, no
  secret door, no ledge; `TerrainFacts.way_sides()`) keeps a level bed through its rooms: 2.3 either side of its line
  the ground stands as the way's own line does (the even run from the room's middle to the side's middle), no hills
  on it, eased back to the ground as it lay by 5.4. 553 rooms, 970 ways (tools/pass_ground_probe.gd): rooms with
  hills standing on a way's line 508 -> 0; ways tilted across by more than 0.6 within 1.5 of their line 199 -> 68
  (those left at a bend's turn round the room's middle), over 2.0 18 -> 0; the rule moves a room's ground by more than
  1 in 184 rooms. 15161: its trail's bed is level across west (-2.0 at the side) and north (+2.0), where it tilted
  0.76 and 1.75; its south scree band is drawn (14 batches, 27 stones, drawn as scree). NOT changed: the room's span,
  66.5..80.0 as before -- that is the land's (the bake stands the land south of it 5.7 under its floor, 64.9) and the
  cliff's north-east corner, 9.3 over, where its floor meets 15162, 15163 and the cliff top 15164; and the trail's
  colour (a stony road's 0.30-0.43 grey on the mountains' 0.46 grey rock), which may be why "no path is drawn".
  **Open questions:** does the bed read as a pass now, or should the land south of 15161 rise (a bake hand entry,
  as B.5's drops)? Should a stony trail on rock be drawn paler or with a worn edge so that it shows?
  **Looked at 2026-10-08 (captures-2026-10-08/mountains/mapedit9-15161-play-before.png, -wide-before.png; the afters are the same).** No
  dome: the trail is drawn and reads, turning from west to north on a shoulder; a building stands north-west, a cliff
  mass east. Still wrong: south of the room the land is a wide smooth green-brown slope with a handful of small
  stones on its rim, not "a steep slope covered by fallen boulders" (the scree band is 25 stones on the side's line;
  the slope itself is the land's). Needs the bake's drop for 15161 south (MAPEDIT.8, a) and then boulders on that
  slope (a band cannot reach past its side).
- **MAPEDIT.10 The Redhorn Pass (15257): boulders floating in the air, an open green valley instead of a mountainside**
  *the user, 2026-10-05, screenshot in The Redhorn Pass (#15257, mume 16224941, 377,-151; exits [North] by the hidden
  door "looserocks", East, South)*, with MAPEDIT.9's "Add this map bugs to todo" (read from the picture, to be
  confirmed): a cluster of big faceted boulders hangs in the sky over the room, well above the ground; round the room
  the land is a wide, soft green valley with grass, where the words have "The trail twists east and south hugging the
  mountain side ... the top of the would-be treeline; a few haggard firs dot the view, and south there is naught of
  vegetation but low shrubs and harsh grass". Owner: Map soil (props seated on the stamped land after R.3 P1b-P3;
  the pass's relief, B.5). Open questions: the floating cluster is the "fallen rocks" prop or a side-kind band?
  Triage FIX.82 (2026-10-05) and the first part of the build (door seat, branch fix81-82-redhorn, 2026-10-07) in docs/history/todo-done-2026-10.md.
  solid under it (floors, faces, lips, masses; 337 and 286 pieces). Props stand on the lowest ground under their
  footprint (`MapProps.seat()`; 15161's boulder 0.31 over -> 0.08; the audit's default sample: boulders over 0.1,
  10 of 26 -> 1). The beds' banks cost the bands: in that sample 2,179 -> 2,079 band stones (left out on steeper
  ground) and 42 -> 51 with a foot 0.1-1.0 over their own floor. The cave's mouth north-east of 15257
  (cave:mume:16490480, a portal's footprint) has its rocks within -0.4..+0.7 of its ground since FIX.36 (3); its
  dark mouth still stands 0.9-1.3 over the rim that comes down to Mountain Trail: left, LocalSpaceRoot's.
  The valley: the land round every MOUNTAINS room of the world takes the mountains' ground -- the rooms' own rock,
  scree in patches, sparse growth -- whole beside the room and fading out by 3.6 cells along a line the land's noise
  breaks (`WorldTerrain.country_image()`, world_terrain.gdshader's `world_country`): 1,605 cells of open land on the
  whole and 710 in part; 976 of the 1,605 stand under 70, where the land was grass by its height. Rooms of other
  ground keep their own. **Open questions:** is the rock's reach (about two cells whole) right, and should HILLS
  rooms give the land round them their own ground the same way? The GPU compile of the changed land shader is
  unverified (parsed headless only).
  **Looked at and fixed, 2026-10-08 (captures-2026-10-08/mountains/mapedit10-15257-*-before/-after.png).** No boulder floats in today's
  pictures and the land round the room is the mountains' tan rock with snow, not green. What was still wrong there
  and is fixed, by rule: Bottom of a Crevice (15252), the fall north-west of the room, was taken for a hall (the map
  calls every deathtrap INDOORS): it "held" the sides of the three rooms round it (15254's ground dived 8.4 to the
  fall's floor, 4 under the land drawn in its cell; 15279's west side stood bare on a ruled edge), and its cell was
  a square of the land's own colours among the mountains' ground. A fall keeps no level floor
  (MapElevation.level_floor()), has no say in a side (MapPresentation.boundary()), is nobody to a band
  (RoomBands.band_across()), and its cell is open land to the mountains' country (WorldTerrain.country_image()):
  70 falls map-wide. redhorn_pass_smoke holds it (15254's ground within 0.3 of the land along that side; nothing of
  15257 and the eight rooms round it hangs over 0.3). Still wrong: the mountainside itself ("hugging the mountain
  side"): the land north and west is a broad open slope (the bake: MAPEDIT.8, b); a ruled dark edge where 15258's
  and 15279's floors end over lower land (FIX.115).
- **MAPEDIT.11 The "looserocks" door between The Redhorn Pass (15257) and Mountain Trail (15279) drawn as a black cave
  arch** *the user, 2026-10-05, screenshots from both sides*: seen from 15257 (looking north) and from Mountain Trail
  (#15279, mume 16490480, 377,-150; exits [East] by "door", [South] by "looserocks"), the way is a pitch-black round
  hole under a floating stone slab, like a tunnel mouth, between square rock blocks. The words name loose rocks (15279:
  "Many rocks, obviously fallen from the higher mountains, are scattered about and around the small trail here ...
  rock walls rising high to the west and north. To the east you notice a sheer rock face"), and the door is hidden from
  15257 (Flags: hidden:n). Wanted: a heap of loose fallen rocks closing the trail (a rockfall that can be moved), not a
  cave mouth; the trail narrow between rock walls west and north, the sheer face east. Owner: Map Analysis (FIX.65 door
  looks by the words) with Map soil for the walls. Open questions: how a hidden outdoor door should look before it is
  found (Discovery mode hides undiscovered things).

  **2026-10-07, the outdoor doors (docs/outdoor-doors.md):** the door is the rock family's from both rooms, read
  headless from the built rooms: the side a bank of rock, a rolled boulder (`DoorLeaf`, "rock") between two shoulder
  stones, no arch and no cave mouth. An unfound secret builds nothing with Discovery mode on (the rule, as
  outdoor_doors_smoke checks it on synthetic rooms; not checked on this door). Not seen on a screen. Still open: a heap of several loose rocks rather than one boulder, and Map soil's walls.

  Triage FIX.83 (Map soil, 2026-10-05) in docs/history/todo-done-2026-10.md.
  **Looked at and fixed, 2026-10-08 (captures-2026-10-08/mountains/mapedit11-*-before/-after.png).** On main the door is no black arch: a
  boulder between two shoulder stones on both sides (the black hole at the pictures' right is the cave's own mouth,
  cave:mume:16490480 east of 15279, which is right). Done: a door named for several rocks (looserocks, rubble,
  boulders, rockslide ...: RoomDoors.heap_named()) is a heap: six smaller stones lie against the boulder and roll
  aside with it (heap_stones(); redhorn_pass_smoke); and 15279's west side, towards the fall, is a bank of rock now
  as its north side is (it was bare). Tried and taken out again: `side_kinds` crag, high, on 15279's west and north:
  it drew a thin scatter of small stones, less of a wall than the rock band. Still wrong: "rock walls rising high to
  the west and north" is a row of boulders a man high before an open slope: the land must rise there (the bake's
  `walls`, MAPEDIT.8 b). And west of 15279 lies the fall "Bottom of a Crevice", which the words of 15251 put DOWN a
  steep crevice: a wall and a crevice's bottom in one cell (U). Seen from 15279 the door stands on a rise 3 to 6
  over the trail (the two floors are 4.6 apart), dark against the sky.
- **MAPEDIT.12 The camera goes inside the mountain, and from inside the land is an empty shell** *the user, 2026-10-05,
  screenshot in The Redhorn Pass (#15259, mume 1505757, 378,-152)*: "Not sure what to do with it, but if you rotate the
  camera "inside" the mountain". Rotating the camera puts it into the slope beside the pass; from there the ground has
  no inside: a flat dark void fills the view under the surface, the pass's trail, snow and rocks hang above it as a thin
  sheet, and cliff pieces stand in the void. Wanted, the user's own call to make: the camera kept out of the land (pulled
  in front of the slope it would pass through, as the occlusion rules keep it in front of walls), or the inside of the
  land drawn as solid rock. Owner: Map soil and occlusion issue.

  **The user, 2026-10-05:** "Keep camera out" (asked: camera kept out of the land, rock drawn inside, or both): the camera
  is pushed out of the land and the mountains (it slides along the slope or moves in towards the character) and never
  sees inside. Owner: Map soil, after FIX.81/82/84 and with FIX.80.
  **Landed 2026-10-08 (2eda9fe2; two faults fixed 3ccd6f69), unseen:** OrbitRig.keep_out() lifts or draws in the camera in front of the drawn ground; description in docs/history/todo-done-2026-10.md.
  tests/camera_keep_out_smoke.gd: at 15259, 15261, 15260 and 15258, turned all the way round at three angles and two
  zooms, the eye over the ground and the line to the body clear in all 576 poses (before: 13-41 of each room's 144 in
  the land, 54-107 with the line through it); Guild Street untouched. Left for the user's eye: how the lift feels while
  turning and walking (it jumps where a cliff comes into the line); rock that is mesh only (RockMass crowns, cliff
  pieces over a floor, trees) is in no height query and is not kept out of; a reading costs about 2 ms (every frame
  while the camera turns, every 0.35 walked).
  **Two holes of it closed 2026-10-08 (branch camera), unseen on a screen:** (1) the rock that is mesh only: at 15261 in
  the DEFAULT view the line to the body, clear of the heights, ran through the rock of the cave beside the pass
  (RockMass's RockCap, 10 from the body), the cliff face under it and the cave's footprint ground, and the picture was
  a rock surface; the same rock was the "crest 47 out" of 15258's known pose. Those meshes are now marked by their
  builders (SightLand: cliff faces, corner masses and lips, RockCap and its stones, FootprintGround, a ledge's rock)
  and the rig asks their own triangles along the line (OrbitRig.rock): lifted over by halving, moved in where the
  steepest angle does not clear them. (2) the points under the line: read once a reading, 1.6 apart at the most out to
  100 (9 apart 47 out before), every third always and the rest wherever the ground is within 6 of the line. The lift
  is eased in (nine tenths in 0.2 s) instead of taken in one frame, a cut takes it at once, and the eye on its way is
  never in the land. tests/camera_keep_out_smoke.gd holds 15 mountain rooms (the pass, the Grey Mountains climb, the
  Misty block) by the heights AND by a search of every drawn mesh's triangles, and 15261 in the three poses of the
  pictures. A reading costs 1.2 to 2.5 ms (1.0 to 2.7 before, the same rooms). **Left:** the user's look at the feel
  of the eased lift; MultiMesh props (boulders, trees) and a cave portal's hill model are not kept out of (they fade,
  or are small); instance surrounds' rock and sea cliffs are not marked; a blade of land under 4.8 wide and over 6
  high beside low ground can still stand unseen between two points; a mesh's triangles are fetched from the renderer
  the first time a line crosses its box (0.34 ms on average, 5.6 ms the first: a hitch not yet seen in play); FIX.80's
  other half (relief BESIDE the line).
  **The two faults (3ccd6f69; local_spaces_smoke was red from the landing):** zoomed far out the 24 points under the
  line stood 29 apart, so a rise of a few units behind the character tilted the camera to its steepest angle in a town
  (the Grey Havens, 1191): the points are now spaced by a share of how far out they are; and the camera's reading
  replaced the land a walk and a click read (`Walker.land`): it reads through `Walker.land_now()`, which keeps
  nothing. tests/camera_keep_out_smoke.gd (map tier) holds both. Left by the fix: far out the points are up to a
  quarter of the distance apart, so a narrow peak far from the character and tall enough to reach the line could be
  missed; and FIX.92.
- **MAPEDIT.13 The Great Gates (17903) out of the Moria instance, over Threshold of Moria in the world** *the user,
  2026-10-05*: "the room 17903 should not be part of moria instance, its outside and should be visible in the terrain
  (The Great Gates' facts, exits, words and the wanted layout: docs/history/todo-done-2026-10.md.)
  **Done 2026-10-08 (worker "mountains"; captures-2026-10-08/mountains/mapedit13-*-before/-after.png).** By hand and by the area's own
  tool: `"also": ["mume:15422782"]` out of the Moria area's `place` (data/world/pandora_areas.json), its section of
  data/overlays/pandora.json written again by `tools/pandora_place.py --area=moria` (the space's rooms without it;
  nothing else of the section differs), and a hand entry there: position (389, -155, storey 1) in the world, over
  Threshold of Moria. Held: the room is the world's, the Threshold's way up meets it, its door west is the way into
  the instance (MapLayout.side_door(): member 34061), Moria keeps its 1,371 rooms (redhorn_pass_smoke;
  tests/pandora_case_moria.gd says so now, and pandora_areas_smoke knows the room as `released`). found.json wants
  its refresh (the space a room fewer). **Not done, seen:** from the Threshold and the dale the Gates is NOT drawn:
  in the world a storey over the body's is never drawn, so "visible in the terrain as upper room" holds only
  standing in it (U, FIX.114); the Threshold stands in a pit 13 deep (the bake's order, MAPEDIT.8 c); standing in
  the Gates a flat dark slab lies west of it (FIX.114).
  **2026-10-10, the East Gate as one miniature on the ledge (branch east-gate-miniature; docs/great-gates.md, "As built
  (2026-10-10)")**: the user, "I would create a miniature with the gate room and stair room, on the ledge" and "Raise
  16435 to ~79". The hand miniature gate:hand:great-gates (scale 1, `stands: anchor` on the road 16292) holds the
  Threshold (east 10 m, 61.6) and the Gates' terrace (west 6 m, 66.2, up the marble stair); 16435 owns its whole cell
  again; the gate model 11. **Open:** the land's bake (package 6) with the new inputs (16435 at least 17.5 over the road,
  16265 13; the old terrace's facts, climb and drops gone): until then 16435 stands at 69.7, under the gate's top (77.2).
  Not looked at: the walk on the stair (about 44 degrees: the Threshold's 10 m squeeze its run), Discovery, pictures.
  **Baked 2026-10-10 (package 6, p6-the-bake):** 16435 70.8 -> 79.3 (over the gate's top, 77.2), 16265 71.0 -> 74.8;
  the road 16292 61.8; 16350 and 17903 out of the bake's table (the miniature); elevation_smoke no longer raises 17903.
  Not looked at in the game.
- **MAPEDIT.14 A Grey Havens roof floats high over walls that came down: the roof kept its height in a miniature**
  *the user, 2026-10-06, screenshot on Lhun Street (#104481, mume 1356467, 25,-80, in patch:mume:10231973, a hand
  portal space, storey 0)*: "I think this is because of the miniature usage. The roof stayed high, walls got lowered".
  In the picture a building's curved elven slate roof hangs in the air well above the top of its walls (the carved
  open-sky wall and the windowed house wall beside the street, at their usual height), with open sky between. The
  user's reading: inside the Havens' miniature the walls are drawn at the space's scale while the roof (MapRoof) keeps
  the full-size height. To triage: whether MapRoof takes the room's wall height from the scaled sides or from an
  unscaled storey height inside a miniature; the same in Bree and Ost-in-Edhil's spaces. Seen in the tripo-trial
  worktree, whose only wall change is the elven wall pieces' look (same 4 x 4.15 module), so not caused by it
  (unconfirmed on main). Owner: a fresh worker.
  **Fixed 2026-10-08 (branch walls; seen off screen).** Not the miniature: the roof in the picture is the Stables'
  (104483), a room a hand drew at half a cell by half in the Havens' patch. A room drawn smaller than its cell has its
  walls lowered with it (MapLayout.scale_of(): the square root of its area, 2.2 units for the Stables), while the
  window laid its lid at the full height (MapWindow.lid_transform() scaled it east and north only), and MapRoof.fit()
  also read the hidden full-height copy of the wall a larger room beside it shares with it. Now the lid is laid as low
  as its tallest room and fit() leaves out the copy nobody sees. Map-wide 17 lids stand over rooms drawn lower, all 17
  at full height before, 0 after (tests/buildings_smoke.gd, lid_fit_checks()); built in the window, every town's lids
  (355, the miniatures' too, tests/roof_fit.gd in tests/town_sides_smoke.gd): 15 hung 1.4 to 2.5 units over their walls
  (the Grey Havens 5: the Stables, the Bakery, the Courier Service, the Guard's Mess Hall, the Spicy Swordfish House;
  Fornost 9; the Stables 760), 0 after. The miniatures' own lids were sound (they are drawn at the miniature's scale
  with their rooms). Pictures: /home/aza/mume/captures-2026-10-08/walls/MAPEDIT14-*. Left: FIX.101 (fixed since, FIX.103).
- **MAPEDIT.15** done 2026-10-08: elven open archway on the Grey Havens' open ways (branch havens); see docs/history/todo-done-2026-10.md
- **MAPEDIT.16 The map-editing block of the walk of 2026-10-07** *the user, 2026-10-07 night, with screenshots*:
  six requests collected in `docs/tasks/mapedit-block-2026-10-07/TASK.md` (the user's words, the facts looked up,
  and at its end what was done per item) and done as one block. **Landed 2026-10-08 (7b9834f4, on main as a3d74a58;
  CHANGELOG), by hand entries in data/overlays/spaces.json and two rules; nothing baked, and nobody has seen any of
  it drawn** (tests/mapedit_block_smoke.gd, map tier, 63 checks):
  - *Item 1, the ruined temple and fortress east of the Last Bridge:* done. One instance (cave:mume:9260672, 37 rooms
    in its `add`), the nested bell-tower turned down, 5704 and the lost room 120210 in it, the castle model on half
    a room in 5705's north-east quarter, a cave's mouth in 5706's north-west corner (a room's `place` may name
    `exit:west`), the way up at the south end of the shared side. After the off-screen pictures of 2026-10-08
    (branch `looks`, captures-2026-10-08/looks/2-last-bridge-*; TASK.md's last section): the house behind the castle
    (103154's iron-door model on the cell 5704 left) is a small hut inside 103154, the mouth in 5706's corner looks
    at the room's middle, a body come out of the stair stands before it, and the building in the cell the stair left
    south of 5620 fades when it is in the way. Corrected by the user the same day ("The castle icon should have
    replaced the eantrance ... The hut should be for the room s e n ... use the castle icons for the forts"): the
    place is entered by the iron door east of 103154 and its castle stands on the cell east of it; the Entrance Hall
    (5704) is a small hut inside 5705; the gate at Before the Gate (5567) is a castle (`EntranceModels.fort_door()`,
    the one such gate on the map). found.json is stale by the anchor's move until the coordinator refreshes it.
    Left: the user's look; the castle at 5567 is a spot's size (5.5) and seen from its side by the map camera; the cell behind the castle keeps the bake's
    levelled, straight-edged patch until the next bake; the question "Outside 2 entrances should be the same type" (U).
  - *Item 2, a bigger dark tower: MADE 2026-10-08 (branch meshy-two; 21 Meshy credits), to land and for the user's
    look.* The dark keep, `entrance_dark_keep` (assets/props/meshy-entrances/Entrance_Dark_Keep.glb; catalogue
    data/props/meshy_kits/entrances-generated.json; docs/meshy-generation-list.md entry 14): a black fortress, a
    square curtain wall with corner bastions, a gate with steps, a keep in the middle. `EntranceModels.dark_keep()`
    gives it to a dark tower on a footprint of 3 x 3 cells (the user, 2026-10-08: the two large ones; the small
    ones keep the slim built tower): on 48 x 48 it stands 43.9 across and 40 tall with its steps on the southern
    edge at the anchor. On adra.xml only the Barracks takes it: `tower:mume:11479617` is not a portal on a 3 x 3
    footprint under the shipped layers (to look up if the user wants it there: a hand `model` does it).
    entrance_models_smoke and portal_icons_smoke hold it; one off-screen picture from 7727 was looked at by the
    session only. Left: the user's look; Meshy gave the back wall a second gate. The lookup as it was: The space is the Barracks, `tower:mume:10207823` (7 rooms, a
    hand entry, `icon: dark_tower`), entered north from 7642; its footprint is 48 x 48 units (3 x 3 cells), door
    south; the built tower is at most 7 across and stands in the middle, its door about 20 units from the southern
    edge. Three other places are drawn as a dark tower, all by the rules: `tower:mume:10708311` (1 x 1),
    `tower:mume:11479617` (3 x 3), `tower:mume:8928178` (no fit).
  - *Item 3, the climb 7649 - 7645:* done as far as a hand reaches: 7649 sunk 9.2, a `climb` of 2.0 on 7648 and
    7647, 7645 held on its level, the long way 7645 - 7646 straight (`path_course`, a new room field). The rest is
    the bake's: FIX.90 (a storey a way, the baked shelf round 7649, the relief scale 0.70), with the orders to write
    into data/world/terrain_facts_hand.json named in TASK.md.
  - *Item 4, a rock cap whose only way in is a door:* done by rule (`LocalSpaceRoot.cap_door()`: the door is the
    rock's opening; 18 of the map's 102 caps). Left: FIX.89 (about eight of the 18 are huts, a cottage, a mill, a
    tree by name); the cap's rock in the colour the anchor's text names (a lead, not asked).
  - *Item 4b, the Warm Cave (7725):* done: `cave:mume:8899826` an instance, a small cave mouth (3.1 across, 2.4
    tall) on 3.2 x 3.2 units inside 7630 at its northern edge; no rock cap. Left: the land of the cell north of 7630
    stays levelled until the next bake; `Way_Cave_Mouth_Narrow.glb` of the way kit for this mouth (not wired).
  - *Item 5, the rooms north of Rock Face 7972:* confirmed, nothing built: `house:mume:1264144` is `display: portal`
    with all seven rooms (the skies of 2026-10-07, B.6); its levelled 4 x 2 patch stays until the next bake.
  - *Item 6, the Bruinen trail block one west: OPEN, nothing moved; THE PLAN IS SETTLED (the user, 2026-10-08) and
    waits for his word, after the readings.* 112 rooms and five places one cell west; 7516 and 7515 half a cell each;
    7625, 7626, 7627 two thirds of a cell each in the two free cells east of 7624 ("squash the 3 rooms a bit"); the
    made trail from 7627 north and east to 7628, which stays; the stream is not moved. The lines to write (`position`
    with `size.cells`) are in docs/tasks/grey-mountains/BRUINEN-SHIFT.md, "SETTLED". **The plan is the user's of 2026-10-08**, in
    docs/tasks/grey-mountains/BRUINEN-SHIFT.md with the set (98 rooms), the cut's nine exits, the after-plan and one
    question: the pocket with 7624 one west, 7625 - 7627 in a row east of 7624, a made trail north to 7628. **His
    bounds (third message, quoted there)**: 7624 and everything joined to it west and north up to the Hillmen's
    village, cut at 7682 to the south and at 7516 on the river (7516 and 7515 squeezed), 7522 the last room to move.
    Measured: 112 rooms of the world (x 392..407, y -62..-42: the pocket and the Windswept Heights, the Broken Forest
    and Rock Face 7972) and five places, the village whole; six exits across the cuts (7522 - 7519 mended, three of
    the east cut two cells long after). The map disagrees in one thing: 7627 still comes to (408,-58), the stream's
    room 7695, and the way to 7628 leaves 7627. It answers questions 1, 2 and 4 below. As it was: Today the layout there is MMapper's grid (160
    rooms, none off its cell). The moves would be room `position` lines written by tools/place_by_hand.py, and
    without a bake the land keeps the heights, channels and tracks of the old cells: this item is the reason for the
    next bake, or waits for it. Five questions for the user first (U; TASK.md has them in full).
  Tickets from the block: FIX.88, FIX.89, FIX.90.
  - **Item 6 done** (grey-mountains-bake, landed 2026-10-09): the Bruinen pocket one cell west, 7515/7516 and 7625-7627 squeezed as settled.
- **MAPEDIT.19 The Grey Mountains: the block east of 7645, the climb 7649 - 7646, the peak 116257** *the user,
  2026-10-08, with two screenshots*: (A) at Grey Mountains 7645: "This is a very strange abrupt block on the eastern
  side." (B) at Foothills 7649: "I am not sure if it was fixed, but 7649 doesn't have to be that high. Also the water
  room 1s may be lower, aligned with the river. The rooms 1w and then both exits up could on the other hand also
  demonstrate a stronger decrease. May be this whole ansemble togther with 7646 could be more compact, if needed. But
  the exits down should form a real ladder." (C) "116257 Nothing changes about this peak being at the wrong place.
  Why?" **INVESTIGATED 2026-10-08, NOTHING APPLIED** (the user the same day: place readings first, hand edits of the
  map after). The proposal, the measured result and the pictures: `docs/tasks/grey-mountains/PROPOSAL.md`,
  `proposed-sides.json`; before pictures `/home/aza/mume/captures-2026-10-08/grey-mountains/`.
  Built 2026-10-08/09 (branches grey-mountains, grey-mountains-bake 7e7bbfa5): A, B and the climb baked and the trail shift done; the investigation, the proposal, the readings' intake and the bake history are in docs/history/todo-done-2026-10.md.
  - *A trap for whoever reads the block again (the tool refuses it since 2026-10-08):* `tools/relief_read.py` works out its `ring` (the 255 rooms outside
    the block it stands, Eoghha's hills) against the shipped land, `--world`. Run on today's land, which already is
    the reading's, the ring comes out empty and a bake of that output throws 190 rooms of the Ettenmoors up by as
    much as 39 (measured). The reading must be given the land WITHOUT the block: a scratch bake with
    `--areas=<every applied area but misty-block>` as `--world`; then an unchanged re-read gives the shipped ring
    and moves 13 rooms by 0.1 to 2.4 (the spaces list changed since).
  - *The readings' intake, built 2026-10-08 (branch grey-mountains; docs/tasks/grey-mountains/READINGS-INTAKE.md):*
    `tools/relief_reading_sides.py` turns the room readings' stated rises into sides for `tools/relief_read.py
    --sides` (a generated file, apart from the hand's), and relief_read now refuses a land baked with the area (the
    trap below). In the block: 387 sides. A scratch re-read with them supplies four of the seven sides above (the
    foothill under 7648, the ways up in their order) and leaves 7645 where it is: its sentence was read as the
    room's `elevation`, its east way only by context. Turned on for the whole block it moves 874 rooms, leaves 27
    sides unmet and tears 12 walked exits: a new reading of the block to judge, not applied. Every room of the area
    has a room reading; 45 read places hold 579 of its 1,526 rooms; the 919 open-country rooms are in no place.
  - *The trail west of the Dark Tower* is MAPEDIT.16 item 6. THE PLAN is the user's of 2026-10-08 (quoted in
    BRUINEN-SHIFT.md, with his bounds of the same day): 112 rooms and five places one cell west; 7625, 7626, 7627 in
    a row east of 7624; a made trail north to 7628, which stays. Checked: 7627 still lands on the stream's room 7695
    at (408,-58): one question for the user there. Earlier notes: the user's words of 2026-10-08 and the measured set
    (98 rooms, nine exits across the cut, one question) are in docs/tasks/grey-mountains/BRUINEN-SHIFT.md. The
    area's open items in the order to do them: docs/tasks/grey-mountains/NOC-OPEN-WORK.md.
  - *C, the peak:* At the Top 116257 (mume:2780839) stands at MMapper's cell (443,-48) at 143.8, with the two rooms
    of the climb under it at (443,-49) 133.9 and (443,-50) 120.1, two cells west of the climb's foot, Dangerous Climb
    8264 at (445,-51) 106.3. The request to stand them "on 8264's cell and the two empty cells east of it" is FEAT.15
    (d), filed 2026-10-07 and never started: no layer has a line for any of the four rooms but the reading's own two
    `climb` ledges and scales. So nothing changed because nothing was written. And a hand `position` alone would not
    do it: the summit is in the baked height field at those three cells (the relief reading's heights; the cells
    east of the foot stand at 107.4 and 102.5), so moved rooms would stand low on the old land and the empty peak
    would stay where it is. It needs, in this order: the three rooms' positions (hand lines, or B.3's grown layout,
    whose GROWN-0 moved 116255 three cells east), a re-read of the block on those positions (the trap above), and a
    bake. The mountains fixes of 2026-10-08 (FIX.100, 114, 115) are elsewhere and touched none of it.
  - **The bake, tried on the ThinkPad 2026-10-09** (branch `grey-mountains-bake`, 7e7bbfa5; docs/tasks/grey-mountains/TASK.md,
    "ThinkPad session notes"): the climb and the trail shift baked clean (7645 74.2, 7646 92.5, 7647 89.0, 7648 85.5,
    7649 82.0, the ford 79.7; no room outside the block moves against main rebaked), not landed: main's land is stale
    (the Great Gates 07a798e7, Durin's peak 30446b51, the perches and Moria's slopes landed after the last bake
    7a8b0ee0), so any bake moves land outside the block, and on the rebaked land the Gates' terrace (-0.58 over the
    Threshold: redhorn_pass_smoke, ledge_smoke) and 38006 by Zirakzigil (15.7 over its land: world_surface_smoke) come
    out wrong. **The user, 2026-10-09: one bake for all** — the next bake takes main's unbaked landings with the climb
    and the shift, fixes the terrace and 38006 so the three tests pass, and lists with pictures every place outside
    the block that moves.
    - Open questions: the Great Gates' land as docs/great-gates.md has it does not work in the bake (a compass exit
      between mountain rooms is capped at 4.6, so "terrace 7 over the Threshold" came out 3.0; the drops beside the
      terrace barely move, the cells are rooms'; nothing raises land for the cliff west of it; tried lines in
      storage/scratch-bake/gates-trial/gates-land.patch): new bake code, or another design?
      **The user, 2026-10-09: "Bake everything together, may be including the height change work".** So the one bake
      takes, besides main's unbaked landings, the climb and the shift: the Gates' land with the bake code it needs (a
      hand-listed exit may use the climb limit; a hand-listed raise of land for the cliff west of the terrace), and
      FIX.125's height work: P4 (readings_climbs layer, aaff4442), P1 (rule ledges in the solver, 61634826, with
      ledge_smoke reworked) and P3 (world_bake.py consuming relief pairs by the exit's direction). The coordinator
      finishes and lands it (the user, through "Open area room heights": "Ask coordinator to fix this and get it on
      main").
  - **A, B and the climb done** (grey-mountains-bake, landed 2026-10-09): 7645 74.2, 7646 92.5, 7647 89.0, 7648 85.5, 7649 82.0 (was 93.7), the
    ford 79.7. Open: C, the peak at 116257. Pictures (off screen):
    /home/db/mume/storage/captures-2026-10-09/grey-mountains-bake/ (climb-from-south, climb-from-7645, gates-terrace,
    gates-from-road, bluff-7027-over-7051). The Gates' land as docs/great-gates.md has it is done but the cliff west of
    the terrace, which is the gate model's job (the user: "Leave it to the model"; the land there is walked rooms at
    about 71): add rock and a cliff over the gate to the model.
- **MAPEDIT.17 The Endless Stair's layout, a proposal to review** *the user, 2026-10-08 (cloud session)*: "Endless
  stairs in moria ... What is the place like? Is it a spiral stairway up? How does the top look like? What would be
  the best layout?", then "Post proposal somewhere where it may be found and fits, add todo to review."
  docs/endless-stair-proposal.md reads the 24 rooms from the foot (38236) to the peak (38005) and proposes: one
  shaft in Durin's Chimney's east wall (both doors face the chasm), a helical stair round an open well, a quarter
  turn counterclockwise and one storey a room on Pandora's column (its two leans inside the turn), the camera's wall
  cut away, a short polished chamber, a small tower grown out of the summit rock, the peak's three falls as death
  exits. Open: the review's four questions at the end of the doc. Owner: none yet (the user reviews first).
- **MAPEDIT.18 End of the Worn Trail: things hanging in the air, the tower sunk and small beside the stables** *the
  user, 2026-10-08, from a screenshot at End of the Worn Trail (87, mume:5213486)*: "A few issues. Hanging items
  (torch, stone blocks) on the left side, previous room, i think. And huuuge building for the stables next to a small
  icon of the tower, which somehow dropped down quite a bit. And also there are hanging objects on the right side,
  above the castle. I would Raise the level of the room with the tower." Later the same day: "The dark tower may be
  zoomed a bit, for sure. THe room is like a mountain" (read as: the tower larger, its place standing high; the
  words "dark tower" may as well mean MAPEDIT.16's dark keep: **ask the user which**).
  Built 2026-10-08 (branches worn-trail, tower-sizes): hanging props fixed, castle tower floaters dropped, tower anchored, dark keep scaled, wall-less props stand by themselves; history in docs/history/todo-done-2026-10.md
  mapedit_block_smoke. **Open:** a hanged body, a torch or ivy with no wall is now not drawn at all (A Hangman's
  Gallows, 10965, lost its body): they want a thing of their own to hang from (a gibbet, a post, a tree).
  bound. The lister names parts that touch nothing in 79 more of the 783 one-mesh models; none of those was looked at.
  **Open, for the user's eye:** the foot is a plain grey block with straight edges, the footprint's ground shows as a
  cone against its east face and the trail's soil skirt as tan faces at its corner: the land itself should be the
  mountain (a bake that lays the land of (34,-45) and the cells east, north and south of it at the trail's level, and
  tools/world_bake.py's seat rule honouring `stands`), then the foot goes. The stables' north side still stands on a
  bare face 10 over the river. found.json was not refreshed, and whether the entry's two new fields make it stale
  was not checked.

  **Follow-ups on the branch `tower-sizes`, 2026-10-08 evening (pictures: captures-2026-10-08/walls/TOWER-SIZES-*):**
  - *The later note was about the Barracks' dark keep* (the user: "I mean the dark tower is too big atthe moment. Its
    door looks like room. It might be just scaled down a bit"): MAPEDIT.16 item 2, `tallest` 40 to 30. On its 48 x 48
    place, wall paintings 2, carved reliefs 2, chains 1: nothing fits them without a wall). All from pieces that
    exist; no gallows piece exists, so the gibbet is built from boxes: **a Meshy gallows and a torch on a post would
    be better** (the brazier is 0.36 tall, the ivy clump reads as a small plant, the banner post is dark and its
    banner hardly shows).
  - *The rock foot under the Worn Trail tower, a proposal:* draw it as RockMass draws a cave's cap instead of a
    block: a height field over the cell and a margin round it on RockMass's 1.6 grid, level at the trail's floor
    under the model and the strip to the trail, falling outside that by RockMass.flank() to the land's own heights
    (land_between()), its foot wandering with the noise and sunk 0.7, in vertex colours with turf on the flatter
    parts and RockMass's boulders at the toe; the footprint's own ground is then not drawn under it. That needs a
    flat-topped style in RockMass (it now always rises to a crown over the cells). The other way is the land itself:
    a bake laying (34,-45) and the cells round it at the trail's level, with world_bake.py honouring `stands`.


- **FIX.121 Tall falls outdoors: a flat-topped table with sheer straight faces** *the user, of the Grey Mountains
  climb: "This is a very strange abrupt block on the eastern side"; FIX.36 at Broken Trail (8444); the Worn Trail
  tower's straight foot; his rule: nothing natural follows a cell line, the land itself is the cliff.* A trial is on
  the branch `tall-falls`, **off unless the game is run with `MUME3D_TALL_FALLS=1`**, for the user to judge from the
  pictures (captures-2026-10-08/tall-falls/, INDEX.md). Not landed.
  *Who draws a fall today.* The baked land draws the free cells (its scarp rule stands a level up to a midline
  and drops it). The client draws every side of a room: towards another room the ground runs on as one slope
  (`joined`), or a face stands on the cell's line; a face over 2.56 that no way climbs is a cliff side
  (GroundEdges.cliff_side()): the upper floor is cut back along a line that wanders 4.5, a faceted cliff mesh stands
  from a toe at most 5 out, and the two floors lean by their shoulders (TerrainFacts.shoulders(): the upper sags 0.12
  of the fall, 4 at the most, the lower rises 0.15, 5 at the most), only where the room may shoulder (dry land, one
  whole cell, no way up or down, not raised). Towards open land a room eases down to it (MERGED) or keeps its level
  with a face on its edge (FACED: the land more than 10 off). Beside a footprint nothing of the room moves.
  *Counted on adra.xml, the outdoor sides of the world's rooms by what draws them (all, over 2.56, over 4.6, over
  9.2, over 18.4):* two rooms joined as a slope 30,970 / 2,566 / 835 / 81 / 6; two rooms, neither joined nor a face
  nor a way (not looked into) 4,790 / 991 / 427 / 59 / 0; a ledge or a way up or down on the side 526 / 205 / 66 /
  24 / 0; a cliff side where both grounds may move 101 / 101 / 101 / 101 / 30, where one may 212 / 212 / 133 / 94 /
  40, where neither may (a table both ways) 42 / 42 / 25 / 16 / 7; another face (a held wall, a plinth, water
  above) 150 / 11 / 8 / 3 / 1; a room beside open land with a face on its edge 396 / 115 / 110 / 31 / 1 (half the
  cells' difference), easing down 6,078 / 306 / 22 / 3 / 0; a room beside a footprint 448 / 113 / 68 / 26 / 11.
  *The trial* (TerrainFacts.tall_falls(), TALL_FALL, TALL_SAG, TALL_RISE, TALL_BREAK): on a cliff side over a
  storey (4.6) the same shoulders go deeper, 0.42 of the fall each, 10 at the most, so a fall of 20 is two slopes of
  8.4 and a crag of 3.2; each lattice point along the side keeps between half and all of that, so crest and toe run
  in bays 4 across; each room keeps its level middle (radius 3) and a way's bed is left alone. Everything that
  stands on the ground and the cliff's mesh read the same height, so they follow. It decides nothing new: the same
  259 sides over a storey take it, in the rooms that may shoulder.
  *What the pictures show.* At Broken Trail and in the Redhorn Pass the ground itself climbs the first third of a
  tall face and the crag above is shorter; from the play camera's distance the change is slight. **The Grey
  Mountains climb and the Worn Trail tower do not change at all:** the climb's rooms have ways up and down, so they
  may not shoulder, their fall is to water rooms, and 7646's 22.6 to the rapids is drawn as a joined slope; the
  tower is a footprint.
  *Cost:* no more draw calls or primitives (Broken Trail 1,365 and 488,713 off, 1,354 and 479,700 on; Redhorn 2,764
  and 965,198 off, 2,767 and 971,129 on); frame times within their noise (31.7 and 37.0 ms, 79.0 and 70.0). A room's
  build time was not measured apart: the height comes from the same array.
  *Tests with the trial on:* figures_ground_smoke, ledge_smoke, ground_audit_smoke and world_surface_smoke pass.
  ground_edges_smoke and cliff_face_smoke fail, on the bounds they hold for the shoulders as shipped (4 and 5) and on
  four things that are real with it on: two floors along one side part by 0.02 (9813, 9814); the cliff's mesh has a
  fan triangle, 3.0 of steep sheet edge unmet, and a step of 2.55 in its crest at a joint.
  *What a real answer still needs, in the order of what it would reach:* (1) the rooms that may not shoulder
  because a way goes up or down from them (the climb): let the ground lean and keep the stairwell's corner level;
  (2) a fall to a water room: the upper ground may lean, the slope ending at the bank; (3) a room beside open land
  more than 10 off (110 sides over a storey): ease to the land with a short crag in place of the face on its edge,
  which needs the land's own line there; (4) a room beside a footprint (68): the footprint's ground and the room's
  meeting on a slope, which would also carry the Worn Trail tower in place of its rock foot; (5) the 427 sides that
  are neither joined nor a face; (6) a reach wider than the shoulder's 6 units, so that a fall of 20 is not two
  slopes of 55 degrees; (7) the free cells are the bake's.

  **Round 2 (2026-10-09 morning; pictures: captures-2026-10-08/tall-falls/round2/).** Done, behind the switch: (1) a
  room with a way up or down may lean, the corner its way stands in by default (up north-east, down north-west) kept
  level from both rooms that share it; (2) a fall to a water room needed nothing more: the upper ground leans to the
  cell's line and the water keeps its own; (5) the shoulders reach the whole half cell (TALL_REACH 8, carried in the
  edge's array; 6 as shipped); (6) of the four faults one is mended: floors along a side no longer part (9813 and
  9814; the first cut of this round parted floors by up to 9.9 where one room had a way's corner and the next had
  not, found by ground_edges_smoke and mended).
  **Not done:** (3) the joined slopes over a storey (835; 7646's 22.6 to the rapids): nothing built; (4) rooms beside
  a footprint (68): nothing built, the Worn Trail tower keeps its foot and LocalSpaceRoot.build_foot() is untouched
  (what would replace it: the footprint's ground and the room's meeting as one slope over the cell, the model seated
  on a level top the size of its base, which needs the footprint's ground to take a shape of its own); (6) the cliff
  mesh's faults with the trial on, which the wider reach made worse (cliff_face_smoke: what lies behind the top 5.1
  under it, 8 fan triangles, 12.3 of steep sheet edge unmet, a step of 3.3 in the crest at a joint): the mesh is
  built for two level floors and wants its own pass.
  **The 427 sides that are neither joined nor a face, looked into:** no way leads across them and the fall is under
  the height a face needs (10, or 16 between natural ground), so neither room's ground moves and neither builds a
  face: by the code a straight step on the cell's line, closed by the soil skirt. 269 are two dry rooms with no exit
  between, 108 have water in the pair, 27 are over the face's height and still not faced (not understood). Not a slip
  to mend in passing: it is the same table at half the height, and the largest class after the joined slopes.
  **Per place, is the complaint answered?** The Grey Mountains climb: no. Its user's two views do not change; one
  room sags a bowl towards the river and the slab under 7646 and 7647 stands (7646's side is a joined slope, item 3;
  the bake that moves the climb a row north would give the fall a free row, which this rule does not need and does
  not use). Broken Trail: partly: from the room the curtain is a slope now; from above the higher rooms' faces are
  the same. The Worn Trail tower: no. The Redhorn Pass: partly: the straight wall across the pass at 15259 is a
  bank; the tall sides lean but still read as faces.
  **Tests with the trial on, round 2:** figures_ground_smoke, ledge_smoke, ground_audit_smoke, world_surface_smoke
  pass; ground_edges_smoke fails only on the shipped bound (sag and rise 9.95 against 4 and 5); cliff_face_smoke
  fails as above and on the edge array's length (50 with the reach, 49 as shipped).

### FEAT items (features found behind map requests)

  **Built on soil-redhorn (Map soil), unseen, 2026-10-04:** the redhorn area applied (draft off) with its 54 order facts,
  12 hand drops where the words say the land falls away on a side with no way (bake.json facts.areas.redhorn.drops,
  drop_land()), and the bake's footprints seated on the land where they stood a storey off it. The path climbs from
  68.2 at The Hills (15157) to 126.4 at the crest (15266; shipped 88.3 in the trough), the canyon south of 15164 18
  under the road. Open question: does the climb read as the serpentine with dropping cliffs the user remembers?
- **FEAT.1 A developer room info panel: everything that happened to a room** (F M · U M · I H · C M) *the user,
  2026-10-04, after FIX.65's doubtful word hits*: "I think render it per description. if possible with a tooltip
  stating its origin. Or rather, add a TODO, to add a developer quick info screen for the room, which explains all
  the transformations that happened to this room. Rules applied, hand movements, props and their origin, description
  facts applied and not applied. May be as expandable room info panel, per click on some button in the panel in
  developer mode." Builds on FIX.72 (the room panel names the place a room is drawn in) and the props' provenance
  (memory: every prop keeps why it is there). Sources to show: the space and rule that placed it (found.json, spaces.json
  hand entries, Pandora), moves (base_moved report lines), each readings layer's entry with its evidence (sides,
  side_kinds, props, skies, light/lamps, mist, ground, materials, place, water), FIX.65's named openings, and the reading's
  facts NOT applied (with why). Developer mode only; not a play-mode tooltip (memory: no extra tooltips in play mode).

- **FEAT.2** done 2026-10-08: hidden instance with a visible entrance (closed, not wanted); see docs/history/todo-done-2026-10.md

- **FEAT.3 Elven architecture for the elven towns** (F H · U H · I H · C L) *the user, 2026-10-04*, after the Meshy
  frontage buildings (9d03b262 took them out again): "This looks broken. And also this little buildings all over the
  rooms, with no purpose, brings nothing. Remove them. We need elven walls, roofs, the actual cell-buildings and likely
  doors / archways etc", "and this quality is awful". The Grey Havens, Rivendell, Lorien and Valinor are drawn with
  the same room walls, building walls, doors and city walls as Men's towns. Wanted: elven variants of what the room
  renderer itself builds -- a room's boundary walls, the walls of the cell-buildings (rooms indoors drawn as houses),
  doors, archways and gates, town walls -- in the elven style of the user's approved pictures
  (/home/db/mume/storage/openai-elven, prompts in /home/db/mume/storage/meshy/elven-kit/PROMPTS.md: pale stone and
  weathered wood, pointed arches, slender columns, leaf carving, muted). The roofs are the elven roof branch (31d83867,
  MapRoof: slate, flared eaves, gable trim, spires). Whole buildings from Meshy are out: at game size they break into
  shards (docs/meshy.md). Likely clean low-poly modules made for the renderer (procedural in code, or modelled in
  Blender to CaveKit's semantic pieces), chosen by region as MapRoof chooses its covering.
  Open questions: procedural shapes in code, pieces modelled in Blender, or a bought low-poly fantasy kit restyled?
  Which place first (the Grey Havens has the most streets)?
  - Preview 2026-10-05 (scratch checkout .claude/worktrees/elven-walls, not committed, replaced by the wall kits of
    2026-10-06; its edits are kept as /home/db/mume/storage/previews-2026-10-05/elven-walls.patch, where the
    waterfront pieces' wiring and the paving plane are the only parts not on main (the patch is on the laptop only,
    never pushed: docs/handover-2026-10-08/desktop.md); pictures in
    /home/db/mume/storage/meshy/havens-walls and havens-lamp): the Meshy elven wall and gate (jobs
    storage/meshy/elven-wall, elven-gate; re-finished smooth with 1024 px textures), stretched non-uniformly onto the
    dungeon kit's boxes (wall -2..2 x 0..4.15 x -1..0, gate -2.2..2.2 x 0..4.4 x -0.7..0.7;
    /home/db/mume/storage/meshy/fit_box.py) as an "elven" CaveKit family (assets/elvenkit, CaveRule.FAMILIES), the
    elven regions' "worked" masonry switched to it in MapRoomView; and the Meshy elven street lamp in place of
    NatureKit's "lamp_post" (storage/meshy/elven-street-lamp). Both read elven at game scale; the user liked them.
    Faults: every 4-unit panel has a pillar at both ends, so spires come in pairs at each joint (a panel without
    pillars plus a separate pillar is the fix; prompt elven-wall-panel in storage/meshy/elven-kit/PROMPTS-2.md); the
    gate unchecked; corners borrowed from the dungeon kit; the lamp swapped everywhere, not only in elven places.
  - Where they go (the user, 2026-10-05): "make sure to use this elven gates and elven walls where no roof is needed.
    I.e. sort of stone fences, stone walls with archway etc". The elven wall and gate are for sides under open sky:
    courtyard and garden walls, stone fences between open rooms, town walls, gates and archways between open places.
    A side under a roof (a cell-building's walls, rooms indoors) does not get them; the elven house wall is its own
    piece, still to be made. The rule follows the side's sky (the roofed/open readings and MapRoof's lids), not the
    room's region alone.
  Built 2026-10-06 (branch wall-kits, WallKitRule); preview and as-built history in docs/history/todo-done-2026-10.md
  - Also wanted (the user, 2026-10-05: "Can we get something for piers? quays? And possibly the floor? tiles?"): elven
    waterfront pieces for the Grey Havens, replacing parts of what code builds today (ObjectView.build_quay_edge(),
    build_wharf_edge(), the "pier" prop): a quay-edge section, a bollard, quay steps, a jetty section and a pier head;
    and elven floors as seamless top-down textures (paving, plaza, quay) that the ground shader's paving pattern
    (terrain_body.gdshaderinc, paving()/cobbles(); RoomMaterials.dress_floor()) samples in elven places instead of
    drawing its own. Prompts: storage/meshy/elven-kit/PROMPTS-2.md, "Waterfront and floors".
  - Made 2026-10-05 (about 265 credits; the user's ChatGPT pictures in /home/db/mume/storage/openai-elven/{walls,quay,
    floor}): twelve pieces as Meshy models, each finished smooth with a 1024 px texture as
    /home/db/mume/storage/meshy/<job>/smooth.glb: elven-wall-panel (no end pillars), elven-wall-pillar, elven-wall-corner,
    elven-doorway, elven-archway, elven-garden-wall, elven-house-wall (roofed sides), elven-quay-edge, elven-quay-steps,
    elven-bollard, elven-jetty, elven-pier-head; 500-2,300 triangles each; the pillar, garden wall and bollard on
    meshy-6-lite (15 credits), the rest on latest. Unseen in the game. The three floor textures are the pictures
    themselves (floor/), unused yet. Quays and piers are square rooms in the game: the quay edge, jetty and steps are
    4 m sections to tile along a room's water sides (as build_quay_edge() and build_wharf_edge() do today) over a deck
    or paving floor; the pier head ends a pier room; nothing is one room-sized model.
  - Preview 2, 2026-10-05 (the same scratch checkout): the pillar-less panel as street wall with the pillar at corners,
    the doorway as gates, the house wall for INDOORS rooms (family "elven_house"), the quay edge and bollards in
    build_quay_edge() and jetty sections along the pier deck, and the leaf paving texture sampled in
    terrain_body.gdshaderinc's paving() for the elven places. Seen off-screen: the paving read elven but too large and
    too bright; the panel looked flat and dark under the region's stone tint (keep the pieces' own colour); Short Pier
    1731 and Windblown Jetty 1732 showed no quay or jetty pieces (find the rooms that build them). In the user's own
    run the game then hung the GPU (a 55 s frame, Vulkan device lost, Intel iGPU) and crashed; the paving-texture
    shader change, the only shader edit, was taken out of the preview first. A floor texture in the ground shader
    needs a careful step on the iGPU (filtering, one shared texture, P.5's measures), not a sampler added to every
    room's material.
  - The user, walking it: "Elven archway is archway only from one side" (Main Road 1631). A piece made from one front
    picture has a guessed, flat back, and a gate is shared by two rooms; the preview's gate now keeps its carved front
    half mirrored to the back (/home/db/mume/storage/meshy/mirror_front.py), which any two-sided piece (doorway,
    archway, garden wall) wants. Also seen: the game's own door frame and leaf (RoomDoors, sized for the dungeon
    kit's gate) stand dark in the elven doorway's opening; with the kit's own arch only a leaf fitted to its opening
    belongs there.
    Left: (1) the waterfront pieces and (2) the floors, as above, untouched; (3) door leaves to generate
    (docs/meshy-generation-list.md 10: a pair that swings; RoomDoors then hangs two) and (4) a house wall without a
    window (11); (5) the culture is per area or region: Elostirion in the Tower Hills, Lorien's Men-free flets and any
    elven house in mixed country are elven only where their own readings say so, a hand `culture` on a room being the
    way to say it; silvan places take no kit; (6) in a kit's room a door that is a piece of the wall, a cloth or a
    bookcase, the flights of the ways (RoomWaysBuilder), the ceilings and the outside models of instances are still
    the dungeon kit's stone; (7) a face looking into a room with no kit is dungeon stone (a Man's house in the Havens);
    (8) the rebuilt doorway's top face is stretched (fit_box stretched its depth seven times; it wants the piece
    generated 1.4 m deep); (9) the user has not walked it: captures in
    /home/db/mume/storage/captures/wall-kits-2026-10-06.
- **FEAT.4 Forlond's own town outside at its North Gate** (F M · U M · I M · C S) *the user, 2026-10-05*: "place farlond
  city icon where it belongs on the map!", then "Agreed add a TODO for the forlond gate". The Grey Havens is one
  instance of both halves (spaces.json patch:mume:10231973: Harlond entered from Harlond East Gate, Forlond's rooms
  added, entered from Before the North Gate of Forlond as a second way in). An instance draws one outside model, its
  town at its footprint by its anchor (Harlond East Gate, 61,-76), so Forlond shows nothing of its own on the map.
  Wanted: one instance able to show a second outside model at another of its entrances (an optional field on the
  space, schema-validated, drawn like the main outside, the instance's rooms and entry unchanged), used for a Forlond
  town outside next to Before the North Gate of Forlond. Check discovery mode, the editor and the large map's icons.
  Built 2026-10-08 (branch havens, tests/havens_block_smoke.gd); findings history in docs/history/todo-done-2026-10.md
  **Needs the next bake, exactly:** the baked sea runs along straight cell lines at the outer sides of the map's
  last land rooms here, east of column x=50 and south of rows y=-75/-76, so their ground squares end in the sea. As
  `coast` constraints in bake.json (as FIX.69(b) did south of Harlond), land rooms with the coast at least a cell
  beyond their outer side: Before the North Gate of Forlond 146 (50,-75), A Dusty Trail 145 (50,-74) and 97017
  (50,-73), Grassy Fields 97016 (50,-72), Vineyard 415 (50,-71) and 416 (50,-70), On a Tricky Path 384 (48,-75), 383
  (47,-75) and 386 (48,-76), Fields 385 (47,-76) and 382 (46,-75); River Delta 359 (49,-76, RAPIDS) as the river's
  mouth; and LAND under Forlond's own town outside the gate (below), the cell south of 146 (50,-76), with the gulf
  south of that. Until then the town's model would stand in the sea.
  The user, 2026-10-08, asked for an elven town model: "Yes, and one for other elven places too" (the models worker
  generates them; the layer names the piece).
  **Built 2026-10-08 (branch havens), seen off screen.** A space's entry takes `outsides`: a list of {room (the room
  outside the way leaves from), side, icon?, model?, evidence?} (OverlaySchema, schema-validated; a `model` is the
  res:// path of a .glb the project has, as the space's own `model`). SpaceEntries.place_side_doors() gives such a way
  in a side door whatever terrain it leads from and into, with the icon and model named (default icon "town");
  LocalSpaceRoot.configure_side_door() draws it in the free cell across the side as the main outside is drawn
  (PortalIcon), no lower than the room it is entered from. The instance's rooms, entry and main outside are unchanged
  (no room moved). The Grey Havens' entry (data/overlays/spaces.json, patch:mume:10231973) has one: a town south of
  Before the North Gate of Forlond (146), in 50,-76, its gate facing the road
  (/home/aza/mume/captures-2026-10-08/havens/FEAT4-146-before.png / -after.png). tests/havens_block_smoke.gd.
  Where the elven models go: Harlond's outside is the space's `model` on patch:mume:10231973; Forlond's is `model`
  inside that entry's `outsides` item. Until the bake fits the coast the town stands in the sea at the gate room's
  level. Unchecked: Discovery mode (a side door is hidden as any, not looked at), the editor's fields (none for
  `outsides`), the large map's icons (a side door has none).
- **FEAT.5 Dwarven architecture for Moria and the dwarven halls** (F H · U H · I M · C M) *the user, 2026-10-05/06*,
  with FEAT.3's wall kits. (Two entries carry the number FEAT.5: this one is the kits as built and what they still
  lack; the second, below FEAT.7, is the user's brief and decisions for the whole dwarven kit. Not renumbered:
  CHANGELOG.md and the docs name FEAT.5 for both.) Built 2026-10-06 (branch wall-kits): kits `dwarven` (wall, half wall, corner pier at the
  (kits built 2026-10-06, branch wall-kits; details in docs/history/todo-done-2026-10.md)
  grey of stone. Pieces and prompts: /home/db/mume/storage/meshy/moria (job folders, on the laptop), moria-kit/WALL-PACK.md, the plan
  docs/meshy_moria.md (in git). Left: a dwarven door leaf, stone and iron-bound
  (docs/meshy-generation-list.md 9); the two-sided open archway for `gate_open` (entry 15 there; U, "The outdoor
  doors"); more ruined pieces (12) and the half-column and niche walls (13), which want
  more than one variant a kit; the Meshy dwarven stairs (the renderer builds its own flights, in dungeon stone, as it
  does the ceilings and the doors that are pieces of the wall); the orcish and trollish walls and every Moria prop
  (meshy_moria.md C to H); Moria is too dark in the captures to judge the stone's colour: look at it in the game.

- **FEAT.6 Zones on the zoomed-out map: outlines, a hover name, a zone page, found zones** (F H · U M · I H · C L)
  *the user, 2026-10-06*: "when we zoomout, a lot, we do not see much on the terrain level. Our 'map' disappears in
  the terrain around." Wanted, in parts that can land one by one:
  - **a. The map readable from far.** Zoomed far out, the drawn map (rooms, roads, towns) sinks into the land around
    it. Lift it at far zoom: the zones' land a touch more distinct (a soft muted tint or edge per zone, fading in with
    the distance), the map's own rooms and roads kept above the land's noise. Muted, nothing darkened or hidden
    (memories: muted Tolkien look, readability over atmosphere); no grid lines (the zones' edges follow the land).
  - **b. Zone outlines and hover.** Each zone is MMapper's area (`<area>` per room in the map; 43 areas, the same 43
    names as Freyja's paintings, A.11). The mouse over a zone highlights it and its border, with the zone's name as a
    small tooltip in the restrained screen-text style. This is a play-mode tooltip the user asked for, like 12.7's
    hover cards (the rules line above). The outline: the area's rooms' cells grown into a region of land (each land
    cell to its nearest room's area), smoothed along the land, not a cell staircase.
  - **c. The zone page.** A click on a zone opens a page: Freyja's painting (`areas/<normalized name>.jpg`, A.11,
    credited to her as `LICENSE.JPG.md` asks) and the zone's description. This is A.11's "showing the picture",
    wanted now for this page.
  - **d. The descriptions, written and stored.** Per zone, a written text: what the land is like (from the rooms'
    own descriptions), its place in Tolkien's works and its history up to MUME's time (the Third Age as MUME sets it),
    the dangers, and the mobs awaiting the player there (from `data/mobs/mobs.json` and `data/mobs/zone_models.json`,
    the community data, memory: free to use). **Vague, in MUME's own style** (the user, 2026-10-06): hints and rumour,
    the way MUME's room texts and helps speak, never a spoiler. Not "thieves and brigands lurk in the depths of
    Tharbad's sewers", but something like "folk in Tharbad speak little of what moves beneath the old streets". No
    exact places, mob names with their rooms, levels or loot; the dangers felt, not listed. Stored as committed data (proposed `data/zones/zones.json`: name, image,
    text sections, mob list, sources), not generated at run time.
  - **e. Discovery mode.** With Discovery on, a zone is not outlined, hovered or listed until the player has found it
    (proposed: entered any room of it). On finding it, a quiet notice slides in at the lower right, like
    Civilization's ("New zone found: the Trollshaws"), stays a few seconds and is gone; a click on it opens the same
    page. Found zones persist with the rest of the Discovery knowledge (11.1; memory: Discovery decisions).
  Open questions (each with the proposal first): where hover and click work -- only zoomed far out, or at any zoom
  on the land outside the player's room? A zone with no painting (none today, but new areas) -- the page with text
  only? Is "found" the first room entered, or seen from the eyes too? Do the descriptions get written in one pass for
  all 43 zones before the page lands, or zone by zone as each is checked by the user?

- **FEAT.7 Meshy ruins and castles as instance entrances** (F M · U M · I M · C M) *the user, 2026-10-07*: "Some of the
  stair have passageway, it might be a great instance entrance, into some ruins. Also there is a broken castle set, which
  may be used as castles and towers instance entrances". Landed 2026-10-07 (CHANGELOG, folded in by f6e17a94;
  src/world/entrance_models.gd, entrance_models_smoke in the fast tier):
  Landed 2026-10-07 (entrance_models.gd; the castle's tower for every tower that is neither dark nor a lighthouse, the user, 2026-10-07); history in docs/history/todo-done-2026-10.md
  the counts were not taken again after 06fb5b89). Not seen in a picture yet. A dark tower keeps its own built shape:
  the bigger one the user asked for is MAPEDIT.16's item 2.
  - Open questions: are the castle pieces' fronts (assumed +Z) and the models' sizes right in play; is a ruin read only from names (its own, its
    entrance's, its anchor's) too narrow -- descriptions gave false ruins (an inn, a field by a crumbling wall)?

- **FEAT.5 A dwarven kit for Moria, the Blue Mountains and other dwarven places** (F H · U H · I H · C M) *the user,
  2026-10-05*: (the second entry numbered FEAT.5: the brief and the decisions; the first, above FEAT.6, is what was
  built) the user collected Moria's walls, doorways, pillars, props and orcish/trollish dressing in
  docs/meshy_moria.md (from the 1,366 Moria readings); the ranked plan and complete ChatGPT prompts for Meshy T2 are in
  /home/db/mume/storage/meshy/moria-kit/PROMPTS.md, with a folder per picture under /home/db/mume/storage/meshy/moria/.
  The user's decisions (2026-10-05): a plain dwarven base wall with the ruined one as an occasional variant; the
  dwarven family for Moria and the Blue Mountains and other dwarven places (where the crazed dwarves, the overseer
  and the like live); the region's grey tint turned down for these true models so their colours show; landmarks
  wherever any are found (art, known sculptures, specific bridges), as space models like the Grey Havens
  lighthouses or placed centrepieces; new prop kinds (barricade, drum) and replacing the procedural statue,
  campfire, well and bones: yes, not first; dwarven furniture and props at true dwarf size (about 1.35 m dwarves),
  walls and halls on the game's wall grid. First batch 12 pieces (about 180 credits on T2): plain, ruined and
  defiled walls, corner, doorway, pillar, stairs, rubble heap, broken statue, orc firepit, the East-gate of Moria and
  the Doors of Durin. Wired in like FEAT.3: a CaveKit family "dwarven" (and "dwarven_defiled") chosen by region and
  the readings' built_by, used_by and state; tests; a capture for the user before landing.
  - Preview 2026-10-05 built the first dwarven families (replaced by the wall kits of 2026-10-06); history in docs/history/todo-done-2026-10.md
    Lessons: the readings materials layer has no "defiled" state (ruined, abandoned, neglected, worn, forgotten), so
    the defiled wall needs the readings' used_by (orcs, trolls) from the raw readings; ways up and down
    (RoomWaysBuilder) take the generic "worked" kit whatever the room's masonry, so a family must reach them too (in
    the Blue Mountains they showed the dungeon colour map's raw blue once the tint was off); turn the region tint
    off per piece of our own, never per room, or the generic kit's raw colours show.
  - **Props in the Blue Mountains' dwarven city must fit it** (the user, 2026-10-07: "The rustic and timber stuff and
    old stuff do not fit the blue mountains city setting - there things should be well, not new, but not ancient and
    village like"): rooms of the Blue Mountains' dwarven city must not draw rustic, timber or ruined kit models for
    their props. Needs a style tag on the kit items (data/props/meshy_kits/*.json, imported_pieces.json) and a rule
    per place that says which styles its rooms may draw (MapProps.any_piece() picks among a kind's models).

- **FEAT.8 Mobs standing where they are known to live, offline, behind a switch** (F M · U H · I M · C M) *the user,
  2026-10-07*: "Would it be possible to spawn mobs according to that in the offline session as well? Just the models
  in idle or so?", then: "based on option or menu selection". Off unless the user turns it on (an option or a menu
  entry; where it sits and what it is called is the user's to agree, see the no-invented-controls rule), and never
  with a live session: there MUME's own Room.Chars is the only source. What is known today, already read by
  `tools/zone_models.gd` for the zones' model seed: the map's saved room contents (14,242 of 29,991 rooms; 15,560
  lines match a room line of data/mobs/mobs.json), the map's MOB infomarks (39 matched a known name, mostly the
  smobs: Kraken, Witch-King, Mithnaur), and the rooms this client saw a mob in (`sources.seen[].rooms`: 64 mobs, 296
  rooms). Together 611 of 889 mobs have at least one room. Plan: a generated file of room -> mobs from the same
  three sources (the tool shares zone_models.gd's reading); the offline explorer hands a room's mobs to the room
  figures code so each stands in idle with the body play gives it (hand pin, notables, catalogue); a test; a
  capture for the user. Known limits: the contents are a snapshot (a wanderer stands where the mapper met it, a room
  mapped empty stays empty); a mark stands beside its room, so the smobs' rooms are checked by hand; about 280 mobs
  have no known room; some smobs still draw a stand-in. Questions for the user: the switch's place and name; only
  smobs and named mobs, or every known mob; one of each line or as many as the room's contents list.
  **Landed 2026-10-09** (Game > Mobs where they belong, `--theory-mobs`; 0b1c955a). Follow-ups, **left for later by
  the user (2026-10-09)**: a full-map check of where they stand (headless), frame times with the layer on (needs
  rendering, the user's yes), the switch while a character is logged in.

- **FEAT.9 Discovery options: a settings section with dependent checkboxes** (F M · U M · I M · C M) *the user,
  2026-10-07, refine*: "there is definitely a section of 'Discovery mode' and then dependant checkboxes like 'show
  deathtraps anyway' and may be 'show minimap', 'show secrets in room info before learning' - stuff like that. Don't
  know what else might be useful." "RPG" was the user's working name for the settings section. Nothing is built.
  **Open questions:** the section's name and place in the profile; the list of checkboxes (the three named; what
  else); each one's default; whether "show deathtraps anyway" also shows a deathtrap's sign in a room not yet entered.
- **FEAT.10 A switch to hide spiders** (F M · U L · I M · C S) *the user, 2026-10-07*: "we need a flag to hide spiders
  and replace them with something harmless :)". A profile setting; spiders (bodies, and their webs and cocoons if
  wanted) drawn as something harmless. **Open questions:** what stands in for a spider; whether webs, cocoons and
  the spider's name in room lines change too; where the setting sits (FEAT.9's section?).
- **FEAT.11 Exit warnings as signs standing in the room** (F H · U M · I M · C M) *the user, 2026-10-07*. In a trial
  layout of the Unqalome chasm the DEATHTRAP rooms drew as huge red planes; the user: "Make it a little bar next to
  the exit? Or may be make it a 'post sign' at the exit border in each room? Something more lore valid". Landed
  2026-10-07 (ee869237; `death_post_smoke` in the fast tier, green in the full run on 22f68653), seen by nobody: no tile for a
  deathtrap inside a space (MapHorizon.space_rooms()), and `RoomExits.death_post()`, a crooked stake with a skull and
  a red rag beside the deadly exit, in place of the bar; the "⚠ DEATH" words stay. Then: "If the death sign works out
  well, we might replace oneway, climb, norides with such 'road signs'", and: "signs should appear only after you
  learn the room. For DTs we might add a [setting]. Show them anyway when set" (FEAT.9). **Open questions:** does the
  death post appear once the room with the exit was entered, or only once the deathtrap is known (as built: the old
  bar's rule); should a post be seen from afar (as built: only in the body's room and the rooms round it); the
  shapes of the other signs, which must differ clearly from above.
- **FEAT.12 Openings where a way passes through a wall, and their models** (F M · U M · I M · C M) *the user,
  2026-10-07*, walking the orc mine and the catacombs: the opening, the stair and the arrows do not line up ("openings
  might be a bit adjusted"; "May be we need some round, cave natural openings?"); 2026-10-08: "Push the way-kit at
  least, and add todo to link them up and test". **Landed 2026-10-08 (cd6deff2, CHANGELOG; `way_kit_smoke` in the
  Landed 2026-10-08 (cd6deff2, 9f543995; branch looks for the colour and way-placement fixes); history in docs/history/todo-done-2026-10.md
  measures all of it (no picture), with a map the orc mine and the catacombs. **Left:**
  (a) seen off screen on 2026-10-08 (captures-2026-10-08, 09-way-kit-*): the stairs stood as dark blue-grey slabs and
  the narrow mouth grey in brown caves. **Done on branch `looks` (2026-10-08):** the rock and stone pieces, a stone
  Still unseen by the user in the game; not looked at: the timbered opening's joints against the walls, the arch
  (no dressed-stone way on today's map shows it) and the backing behind its slits; the loose stones at a ledge's foot
  (`dress_ledge()`) are still the open country's grey;
  (a2) the user, 2026-10-08: "was this mine's central opening fixed? The stairway leads up at the NE corner of the
  lower room, but there is an opening in the middle in the upper room. I'd like to sort such things out first."
  tests/way_placement_smoke.gd). Left: FIX.98 (such a way and the exit's opening are two openings for one way);
  the timbering is still a frame of timber at another wall of a room that has a timbered opening;
  (b) the cleft is drawn nowhere on today's map (every full-storey way in natural rock leads into a mine, or is laid
  along the face), and a storey up it is 1.71 wide at the feet, 0.84 at shoulder height and 0.46 at 1.8: a figure
  squeezes through; say whether to keep it for a full storey, use it for half a storey, or drop it;
  (c) the lintel is drawn nowhere either (no way wider than 2.5 climbs through natural rock);
  (d) the throne is NOT used: the hole in its seat shows from above (and it is an armchair, not "immense"); redo it
  or take a community model (FEAT.13); the scree slope reads as rough steps: redo it too, or leave it to the few
  rooms whose words name loose rock;
  (e) the 14 pictures are not in the picture library's git record: `tools/images/img.py index` on the laptop, where
  storage/meshy/way-kit/library-index.json is;
  (f) not done: a side with a wall kit of its own (dwarven, elven) gets the gap where the way is and no piece; a side
  cut into pieces (a moved or long room) keeps its gap at the piece's middle; a hand's `place` for a plain way on a
  side does not move the gap; the face's notch still reads the room's own way (`MapRoomView.ledge_head()`), so on a
  one-way climb the two copies of the face differ where the wall no longer does; the boulder banks of open country
  (hundreds of ways) have no opening at all and are untouched;
  (g) read in code, not seen (the adviser, 2026-10-08): where a path is laid along the face, the lower room's wall
  pieces stand 1.08 deep in its top lane all along the side but for the gap, as they did before;
  (h) the mine is told by words (`WayOpenings.MINE_WORDS`) because the place reading's masonry lines are not applied.
- **FEAT.13 A room's main prop where the text puts it** (F M · U M · I M · C S) *the user, 2026-10-07*: the Raised
  Dais (7928, mume:507391) has "Resting against the far wall ... an immense throne of iron"; the throne stood by a
  side wall. "it should at least be placed closer to the northern wall (unless the desc says otherwise)". Today
  only compass phrases place a prop (RoomProps.PLACED_PATTERN). Proposed: "the far wall", "opposite the entrance",
  "at the far end" mean the side opposite the way in where a room has one; and, as a question for the user, a room's
  main prop (throne, altar, hearth) takes the closed wall facing the way in when no phrase says otherwise.
- **FEAT.14 A way called "up" along the ground should feel like a climb** (F M · U M · I M · C M) *the user,
  2026-10-07*: "Sometimes we have huge upwards movements for 'west' and sometimes its just a few meters going up and
  its 'up'"; a full storey (4.6) is welcome "only if the rest works out" ("probably too harsh" as a rule). Where the
  room cannot be raised: "make the slope steeper. Make the right side of the room go slightly up and the almost
  straight down into a slight depression and then back to the normal room level. We just need the justification
  feeling, that there is an actual climb". The lip and the depression are new drawing work. Related fault read in
  code (the mountain path, 99114): when "west" and "up" lead to the same room the pair counts as `joined`
  (MapElevation border_ways()) and the ground eases over the whole cell, a low wedge.
- **FEAT.15 Ways up and down in open country: four places the user pointed out** (F M · U M · I M · C M) *the user,
  2026-10-07*, hand entries (one odd place each), none started. (a) The granite bridge: river 8080 and 8194 are
  joined under A Sloping Bridge (8088) but no room is under it; the Ledge (8207) "should take less place and be
  placed higher", 8194 "moved slightly more to the west", and "a cosmetic link with the water room to the north ...
  the water should flow, it should be visibly under the bridge" (a river strip that is no room: new). (b) Mountain
  Peak 8220 "may be moved west, to be above the up/down connection" (its way down leads to 8219; 8221 lies between),
  "the peaks must be smaller then the rooms below". (c) A Trail 8482 down to A Small Crossing 8483 ("walk up to the
  trail"): a slope north along the ground. (d) Dangerous Climb 8264, 116255, 116256, At the Top 116257: "a mountain
  with a reachable peak" on 8264's cell and the two empty cells east of it. Open country is not read by the place
  readings (no space); the map has about 1,100 ways up with an end outside a space.
- **FEAT.17 Murals: carvings, paintings and scrawls on the walls where the text names them** (F M · U H · I M · C M)
  *the user, 2026-10-08: "may be murals etc?", then "Add Murals to the todo list"*. Nothing draws a wall's carving
  or painting today. The Moria readings alone count 51 rooms with one (docs/meshy_moria.md, section 1: "bas-reliefs
  of heroes and battles, rune lines, silver inlay, frescoes, gem-studded murals; orc scrawls, the Red Eye, red runes
  in ash, skulls"); the Ettenmoors' burial mound has "The walls and floor are frescoed" (the cloud place reading of
  2026-10-08), the Trolls' Door "Red Eye painted on the irondoor". Not designed yet. Wanted: (1) a count map-wide of
  rooms whose text names a mural, relief, fresco, carving, inscription, runes or a daubed sign, by who made it
  (dwarven, elven, Men of Arnor, orcish) and whether it is whole or defaced; (2) how it is drawn: a wall panel that
  stands in place of one plain wall piece of the room's kit (as the kits' wall variants do, chosen by the room's
  words instead of by the seed), or a decal over the wall, for both renderers; (3) a first set of pieces: a dwarven
  bas-relief, a dwarven rune band, a fresco of a battle (Arnor), an elven carving, an orc scrawl with the Red Eye,
  a defaced relief; (4) which wall of the room carries it, from the text where it says ("on the north wall"), else
  the wall the camera sees. With the orc and troll sets (meshy_moria.md E, F, G).
- **FEAT.18 Room heights from the text** (F M · U H · I M · C M) *the user, 2026-10-08*: "Height likely needs
  adjustment in many places", and of the word search: "Make it more automated, and search for keywords and the check
  the room and surrounding. Add todo for the cloud agent. Also what the agent has to do with the information". Nothing
  records how high a room is inside; every ceiling is drawn at one height. `docs/tasks/cloud-room-heights/`
  (TASK.md; `find_candidates.py`, `check_heights.py`, `propose_heights.py`): the search lists 1,205 roofed rooms in
  1,060 halls (LOW 399, HIGH 303, VAST 280, SHAFT 183, MEASURED 168, OPEN_SKY 32; Moria 248); a cloud session reads
  each hall with its neighbours and the proposals script turns the readings into `ceiling_rise` values, not applied.
  The game needs: the `ceiling_rise` field of the branch `memorials`; a ceiling LOWER than the walls for low rooms and
  crawlways (pressing in first person); no ceiling, only dark, where it is out of sight; tall props no longer cut;
  the stair light and the lantern set against the real height. Three halls are read as examples
  (`rehearsal/`); the share of false matches a class is the cloud session's to count.
  **Step 1 applied 2026-10-08** (the user: "Apply heights, no idea how it would look like. Apply"): the cloud session
  Step 1 applied 2026-10-08; step 2 built (branch heights), seams (moria-seams) and step 3 (heights-three) 2026-10-09; history in docs/history/todo-done-2026-10.md
  **step 2**:
  - *Walls rise with the ceiling.* The walls stay 3.1 m and the ceiling springs from their top, so a high room reads
    as an ordinary room with a steep tent on it, not as a high room; where the neighbour is not raised a black
    slot opens between the wall's top and the raised ceiling (Hall of Lore, Durin's Hall). Pillars keep their height
    and end under nothing.
  - *One vault a hall.* The nine rooms of the Hall of Lore draw a ridge a room with dark steps between; a hall wants
    one vault (or one dome, the Dining Hall's "vaulted dome") over all its rooms.
  - *Timber ceilings ignore the rise* (Bree's Towering Stable: the pictures before and after are the same), and a
    cave's rock ceiling barely shows it (Goblin-town's Great Hall); each kind needs its own tall form.
  - *The play camera shows none of it* (ceilings are hidden from it: 0 pixels differ in all six halls): height has
    to be told there another way (taller walls, a shadow, the camera's distance).
  - *Light.* The lantern's pool does not reach a ceiling 8 to 14 m up: the raised part is near black in first person;
    the stair light and the lantern want setting against the real height.
  - *A room overhead.* 106 rooms of the proposals have one by the map, the cap finds 2 (RectIndex.above() in the
    room's own frame): check the Stairwell (37815, risen 14 m under the Mustering Stairs) against the storey above.
  - Still to draw: a ceiling LOWER than the walls (low 181, crawl 39), no ceiling but dark where it is out of sight
    (78 rooms now drawn 14 m), none where it is open (54), tall props no longer cut.
  **Step 2 built 2026-10-08** (branch `heights`, not landed): (1) *the walls rise*: of a said rise the ceiling's own
  form takes a share (a vault 0.3 of it and 4 at most, the rock 0.45 and 6) and its edge the rest, 4.4 at most under
  rock and 2.4 under a roof's lid (`RoomCeiling.outline_of()`: `lift`, `tops`); `RoomSides.raise_walls()` stacks courses
  of each wall piece and corner post up to it (`MapRoomView.stack_courses()`, the stacking of a wall's foot), a lintel
  wall over a doorway, the plain piece over a detailed one, and every room of a house goes up to its highest room; a
  ceiling comes down as a skirt to a lower one beside it. (2) *One vault a hall*: `ceiling_hall` (the reading's hall
  id) in the layer; rooms of one hall, frame and storey share one profile across the hall's rectangle
  (`hall_of()`, `profile()`), a cave's rooms one dome. (3) *Out of sight*: the 78 rooms carry `ceiling_unseen` in the
  rise's place; their walls go up 4.4 and over them is one flat unlit dark sheet, no form and no light (not "no mesh":
  a sheet closes the view into the rooms beside and the backdrop's lighter tone). (4) *Light*: a spot straight up from
  the middle of each risen room (`MapRoomView.build_vault_fill()`), the carried light's as a way's fill is, or the
  room's lamp's. Pictures: `captures-2026-10-08/heights/step2/`, `sheet2-*.png` (INDEX.md). Still wrong, seen there: a
  kit's banded wall repeats its band up the wall (Bree's stable, the caves' wall pieces in two tiers with a seam); the
  skirt over the way into a lower room is a large blank slab (the Dining Hall); pillars keep their height; the far
  rooms of a long hall stay dim; a rise over 4.4 + 4 is only as high as that (a hundred feet is drawn 12); the play
  camera shows the taller walls and nothing of the vault; low and crawl ceilings (220) and the open ones (54) are
  not drawn.
  `sloping_runs_smoke` holds it on the map as the game lays it. Open: two bridge decks on two heights meet at a step
  nothing draws (Mahal's Wells, 37565 and 37568); corner posts and door leaves stand up to 0.5 off the ground under
  their middle on a slope (30 of 5,550 pieces round six rooms); the surround's ground beside an open-sky room inside
  Moria is lit as outdoors (the pale patch west of Azaghal's Way).
  such a room goes dark with height too. Open: elven, orcish and timber kits have no PLAIN_SPAN (their courses are
  the whole plain wall); corner posts repeat whole; a cave's wall wants a tall piece.
- **FEAT.16 The chasm of Unqalome as a shaft** (F M · U H · I M · C L) *the user, 2026-10-07*: "Chasm trails and even
  the rooms before, starting at 60190 go in a counter clockwise downward spiral ... change the layout". The first
  design (a funnel on one storey, 18.4 deep) the user rejected ("looks like a diamonds mine, it should look like a
  chasm"; no stretched rooms); the second (a shaft on three levels, 55.2 deep) he found "much nicer", the rooms round
  the chasm "very good". **The third design is on main since 2026-10-08** (4ef31687, landed with 30768610; the user:
  Third design on main since 2026-10-08 (4ef31687, 30768610); branch mountains drawn and looked at 2026-10-08; history in docs/history/todo-done-2026-10.md
  `"below": "shown"` (0572fb12: the storeys under the body's are drawn too; the user asked for it "as a flag for this
  edges be (3ccd6f69). **Left:** the user's look, from `mgoto 60190` down (the walk list is in DESIGN.md): nobody has
  seen the third design drawn. The known faults, each in DESIGN.md with file and line: pale ground and flags round
  the two floor rooms and 60816, still drawn roofed (three skies to read: 60816, 60220, 60221); cliff end ribs and
  straight edges over the void; ten cuts between the levels and one compass cut at 60819 north; the lower levels'
  lighting, picking and fog never looked at; with Discovery on the void is rock. 60834's "descends southward" is a
  mistake in the text (the user). Not started: the cavern's look (ice, the "eerie glow"), the approach to the chasm.
  **Drawn and looked at, 2026-10-08 (branch `mountains`; before and after pictures in
  /home/aza/mume/captures-2026-10-08/mountains/, INDEX.md there; tests/chasm_smoke.gd on the real map,
  tests/storeys_below_smoke.gd on a made-up shaft).** What the first pictures showed and what was done: (1) the void
  a flat area LIGHTER than the rock round it, with no depth: the backdrop under rock is "a shade under the lit walls"
  on purpose; in a space that shows what lies below it is near black now, with a fog by height under the body's
  floor (MapLighting.over_void), so each level down is darker. (2) Slabs of rock a hundred units tall over the trail
  and the floor (the design's "tall thin slab", the "cliff end ribs"): build_cliff() laid its shelf "over the land" by
  the WORLD's heights at the frame's cell numbers for every sunk room's face against nobody; no land is read in a
  frame now (MapRoomView.land_read()), and a face has no end rib in such a space. (3) Bands 6 to 13 high between the
  levels where the backdrop showed: a room with a fall across a side hangs a curtain of rock under its face, down to
  the head of the room under it or to the shaft's floor (ShaftLiner, Storeys.shaft_span()). (4) A ceiling over the
  floor seen from below: a room the falls stand over has none (Storeys.open_above()), no room overhead shows one from
  under its floor, and through the character's eyes the storeys overhead are drawn too. (5) The blue sky, the grey
  plain, the pale ground and the flags round 60816, 60220 and 60221: three hand `sky: underground` lines in the
  Pandora layer (found.json wants a refresh for them: three `sky` entries). **Still wrong, seen in the after
  pictures:** from the Top (60190) nothing lies under the slot south of it, so the view down there is rock, a face
  and the dark (by the design: "under the other three: nothing"); the floor is seen from the rim only as a strip
  (measured: 16 to 24 % of the two floor rooms' floor at the steepest angle, the void being one cell wide and the
  faces leaning into it); a room under a turn of the trail kept a hewn vault of dressed blocks (60838; ANSWERED the same day, the
  user: "Sounds good, if descriptions back it up": the trail's 26 rooms say `masonry: "natural"` in the Pandora
  layer, each with its quote, none names masonry or a building; rough rock overhead now); a side of the void with no room over it has no curtain; FIX.100 (fixed by FIX.103).
  Not looked at: Discovery mode (the void is rock until the rooms below are known), the Compatibility renderer (the
  fog by height), the ten cuts.
- **FEAT.19 Statues of the eight Aratar, each its own** (F L · U L · I L · C M; **low priority**) *the user,
  2026-10-08*, of the prominent statues' designs: "1-5 are good, skip valars for now, add low low prio todo". Two
  rooms: 1503 Main Hall (the marble house in the Tower Hills: "On the eastern and western side of the hall you can
  each see four impressive statues. The statues resemble the eight Aratar: Manwe and Varda, Ulmo, Yavanna and Aule,
  Mandos, Nienna, and Orome. The statues glow with a pure, white light") and 13349 In the Presence of the Valar
  (Ost-in-Edhil: "four along the southern wall and three along the western and one in the corner ... the statue of
  Aule stands at an angle in the corner with stone benches at either side"). Both keep the built statue shape
  until then (the `statue` kind's `facets.rooms`). Researched, with each Vala's attributes and their sources, what
  is a choice (Varda's star, Mandos' book and hood) and the eight picture prompts, in
  docs/statues/prominent-statues.md section 6. Cost: eight pictures and eight models, about 170 credits on meshy-t2
  or 290 on Meshy's latest; the placing is sixteen hand entries (`statue:<look>` with `at` and `facing`, as the
  other memorials).

### HUD TODOs from live play (the user, 2026-10-11)

- **FEAT.20 Effect tooltips in the avatar bars and notifications** *user requested*. Add tooltips explaining
  effects both in the avatar bars area and on effect notifications.
- **FEAT.21 Strong damage messages on the combat screen** *user requested; see also 9.7b*. Show
  “That really HURT!” and similar important damage messages as part of the on-screen combat presentation.
- **FEAT.22 Room header actions beside the name** *user requested*. Put a copy **icon** button and the
  details button beside the room name; remove the extra line currently used for these actions.

## FIXME

Things that are wrong now, found in use; each says where it shows.

- **FIX.136 Riding a mule has no visible mounted indication** *user report, live play, 2026-10-11*.
  When the player rides a mule, the HUD does not show that they are riding. Make the mounted state visible;
  see also 7.4 and G.12.
- **FIX.137 Fighting mob health uses a strange presentation** *user report, live play, 2026-10-11*.
  Use consistent red health bars with a segment for each condition progression. Unless the game's stages have
  changed, the order from lowest to highest is **Dying → Awful → Bad → Wounded → Hurt → Fine → Healthy**.
  **Dying** is only the final roughly one-pixel sliver, not a full segment.
- **FIX.138 Corpses must appear at the deceased figure's position** *user report, live play, 2026-10-11*.
  When a mob or player dies, place the newly appearing corpse exactly where that figure stood. Label it
  “corpse of <name>”; first check whether this naming already works.
- **FIX.139 Innkeeper and guild actions hidden behind overflow** *user report, live play, 2026-10-11*.
  Keep Innkeeper and Guild buttons directly visible in the system buttons list, rather than behind “...”.
- **FIX.140 Direct innkeeper and Huor clicks do not offer their actions immediately** *user report, live play,
  2026-10-11*. Clicking the innkeeper should immediately offer rent options; clicking Huor should immediately
  offer practice (“prac”) options.
- **FIX.141 Renting turns the filtered Log into a full transcript** *user report, live play, 2026-10-11*.
  After renting, the Log became Transcript and all messages appeared. Preserve the Log's filtered mode across
  rent/session transitions; keep the full transcript separate. See also 9.7b.
- **FIX.142 Excessive spam remains in the Log** *user report, live play, 2026-10-11*.
  Review the remaining noisy messages and their routing/priorities so the important-message Log stays useful.
  Separate this filtering problem from the rent-triggered mode change (FIX.141); see also 9.7b.
- **FIX.143 Climb and swim toggle feedback is inconsistent** *user report, live play, 2026-10-11*.
  Toggling climb produces no message, while turning swim on does. Provide consistent visible confirmation of
  the resulting toggle state.

- **FIX.124 The rings under every figure, subtler** *the user, 2026-10-09: of the rings, "Keep, but subtler"*. **Done
  2026-10-09** (df1c5e74): the ring at the feet is thin (0.38-0.44) and half seen through, and only a figure fighting the
  player or one MUME marks an ally or an enemy wears it (RoomOccupants.ring_matters()); the group's, a follower's and the
  target's own rings are unchanged. Unverified in the game.
- **FIX.122** done 2026-10-09: mob sizes by age and smallness; see docs/history/todo-done-2026-10.md
- **FIX.123** done 2026-10-09: trolls drawn by the briefed bodies; see docs/history/todo-done-2026-10.md
- **FIX.114 A room of the world a storey over the body's is not drawn; a dark slab beside The Great Gates** (F M · U M
  · I M · C M) *the pictures of 2026-10-08 (captures-2026-10-08/mountains/mapedit13-threshold-from-16292-eyes-west-after.png,
  mapedit13-great-gates-17903-play-after.png)*: The Great Gates (17903) stands in the world a storey over Threshold of
  Moria (16350) since MAPEDIT.13, and from the Threshold or the dale east of it nothing of it is drawn:
  MapWindow.window_rooms() takes the body's storey (and a town's under it); the distant map draws the ground floor
  under an upper storey (MapHorizon.show_ground_below()), never an upper storey over the ground. The user wanted it
  "visible in the terrain as upper room". Straight over the body it would cover it from the map's camera: a rule
  would draw it only from the rooms beside, or cut open. And standing IN the Gates a flat dark blue-grey slab with
  ruled edges lies west of it at about the room's height, 30 units across (not traced: the Moria portal's
  footprint as seen from storey 1, or the distant map's tile of the cell west). Described, not chased.
- **FIX.115 A ruled dark edge where a mountain trail's floor ends over lower land** (F L · U M · I L · C M) *the
  pictures of 2026-10-08 (captures-2026-10-08/mountains/mapedit10-15257-from-north-after.png: right of the middle, the
  east rim of 15258; mapedit11-15279-looking-east-after.png: the dark straight line under the character)*: the
  floor's edge and its soil skirt stand as a straight dark line a cell long over the land drawn below it. Nothing
  natural follows a cell's line. Likely FIX.93's kin (two eased grounds that do not meet) or the skirt's own edge;
  not traced.

- **FIX.104 A wall's foot drawn out to lower ground: 618 sides in the towns, 557 of them reaching for a land their
  frame does not have** *met on FIX.103 (A Cozy Bedroom 17532, Temple Ruins 2147: pieces at 2.0 to 2.2 times their
  height); fixed 2026-10-08 (branch walls)*. MapRoomView.reach_to_ground() takes a wall's foot down to the lower ground
  it straddles by drawing the piece out, its top kept. Counted as built over the 37 towns (tests/wall_stretch.gd):
  618 sides with a piece past 1.5 times its height, 602 of them rooms of a miniature inside an instance's frame
  (Fornost, the Grey Havens' patch, Tharbad...), up to 25 times (a quarter of 113504: walls 105 units deep). Cause
  there: SoilSkirt.context() read the world's land for every miniature's room, also one whose frame is an instance,
  where the world's heights at the frame's cell numbers are some other place's (the same fault as the chasm's slabs);
  the foot went down to it under the instance's ground, and what showed over the ground was the top of a piece drawn
  out many times. Land is read in the world's frame only now: 16 sides left, all in the world. For those, past
  RoomSides.FACE_STRETCH_MOST the piece keeps its height and stands on courses of itself down to the ground, each
  near its own height; 0 left but doorway arches, which reach down whole (2101 north, 1.8 times). Held in
  town_sides_smoke. Pictures: captures-2026-10-08/walls/FIX104-*. Unverified: the courses repeat a kit wall's windows
  or frieze under the floor line where the kit's piece has them; outside the towns nothing was counted.
- **FIX.103 A kit wall stretched to a cliff face's height; lids lifted by a wall beside them; the low wall under a
  roofed neighbour's eaves** *the mountains worker, 2026-10-08, at the head of the climb to the chasm's floor (60219
  south: six pieces 4.1 wide and 16.8 tall), with FIX.101's three leftovers; fixed the same day (branch walls; seen
  off screen, /home/aza/mume/captures-2026-10-08/walls/FIX103-*)*. Three rules:
  Fixed 2026-10-08 (branch walls): the stretch, lifted lids, the low wall under eaves; history in docs/history/todo-done-2026-10.md
    the wall of the room above. Seen at the chasm: a thin dark line shows between the wall's foot and the face's top.
    The line: the wall's foot stood exactly on the higher floor's line, where the face ends; it goes WALL_SINK (0.35)
    under it now, so the two overlap. Whether the line is gone could not be seen: the chasm is near black since the
    shaft's darkness landed.
- **FIX.102 S-18 read the hand's "apart" ids by today's name only** *the found worker's note, 2026-10-08; fixed the
  Fixed 2026-10-08 (branch walls); history in docs/history/todo-done-2026-10.md
  tests/big_places_smoke.gd. No finding changes; found.json's header goes stale (the rules' source hash) and wants
  the found refresh at landing. The found tool's note (apart_by_another_name(), on the found branch) can go, or name
  only what stored_apart() does not hold.
- **FIX.101** done 2026-10-08: four town lids off their walls (all fixed by FIX.103); see docs/history/todo-done-2026-10.md
- **FIX.100** done 2026-10-08: dressed wall stretched 17 tall behind the climb at Chasm Trail (gone with FIX.103); see docs/history/todo-done-2026-10.md

- **FIX.113 The Ferry in the Anduin (111275) stands three cells south of its banks, on land** (F M · U M · I L · C S)
  *seen off screen 2026-10-08 (/home/aza/mume/captures-2026-10-08/havens/FIX77-111275-after.png); not chased*. Its ways lead east to Forest of Oaks
  (98049, 455,-173) and west to Light Forest on the Riverbank (98121, 453,-173), but MMapper drew it at 454,-176, so
  it is drawn (since FIX.77 as a deck with bulwarks) on a patch of reeds with no river under it, and both ways jump.
  A hand position in the river between its banks (454,-173 holds 98125: check what it is) would be the layer's answer.
  **Looked at 2026-10-09:** no hand position answers it: between its banks (453,-173 and 455,-173) the only cell is
  the Anduin River room (98125); a ferry half a cell off it overlaps the river rooms and the found layer refuses it
  (`refused: under`). It wants to be drawn as a vessel on the river room's own water (FIX.77's deck), not moved.
- **FIX.112 A room of the sea and the world's sea beside it are two waters on a straight line** (F M · U H · I M · C M)
  *seen off screen 2026-10-08 (/home/aza/mume/captures-2026-10-08/havens/MAPEDIT5-104386-after.png, MAPEDIT5-110690-after.png); not chased*. Along an
  open_sea side (MAPEDIT.5) the room's water, dark grey-green with pale streaks (terrain.gdshader), ends on the cell's
  line against the world's sea, blue-grey with slow waves (world_terrain.gdshader, `water_color`): the user's "the
  whole west edge should already be open sea" wants one water. A looks matter of the two water shaders (one colour
  and one movement for the sea, or the room's water fading into the world's along a wandering line), with 5.13.
- **FIX.111 The Treetop Enclave (110653) stands beside the Dense Grove it is up from, with a flat green rectangle at
  its foot** (F M · U M · I L · C S) *seen off screen 2026-10-08 (/home/aza/mume/captures-2026-10-08/havens/FIX62-110643-before.png); not chased*.
  The grove (110643, 54,-92) has its way up to the Treetop Enclave, which MMapper drew at 54,-93: it is drawn there as
  a plank platform one cell south of the grove, 4.6 over it, with a straight-edged flat green rectangle on the ground
  south of it. An upper room beside its room instead of over it, in the world (FIX.52's kind; a hand stack of the two
  would be the layer's answer).
- **FIX.110 A crate stands on the character at Armazac's Entrance (1761, Forlond)** (F M · U M · I L · C S) *seen off
  screen 2026-10-08 (/home/aza/mume/captures-2026-10-08/havens/FIX59-1761-before.png); not chased*. In the play view of 1761 a large wooden crate or
  shed prop stands at the room's middle and hides the character. A prop's place, or a prop too large for the room.
  **Looked at 2026-10-09:** the props golden holds no prop for 1761 (fp:d9d4a4798b9f), so the crate is no prop of the
  room's words or seed: a way's or a place model's piece. Wants a picture to name it.
- **FIX.93 Six shared sides in the Misty block where two eased grounds do not meet** (F M · U M · I M · C M) *the
  test audit, 2026-10-08; found by making tests/ground_edges_smoke.gd's check able to fail (it was
  `off_sides.size() < 8`); not chased*. Two rooms beside each other that both ease down to the land are to stand at one
  height along their shared side (within 0.01 of where their reliefs alone met). Of 3,453 such sides on adra.xml six
  are further apart with the easing than without it: A Bend in the Road | A Road up a Mountain (7638|7637) 3.26;
  Misty Mountains (8227|8228) 2.43; Mountain Peak | Misty Mountains (8223|8225) 1.35; Narrow Ravine (7897|7898) 0.73;
  On Top of a Mountain (8338|8337) 0.10; Mountain Peak (8233|8231) 0.03. All twelve rooms carry a `relief_scale`
  (data/overlays/relief_scale.json), four pairs at two different scales (1.0|0.75, 0.7|1.0, 0.8|1.0, 0.7|0.8), and
  three of the lower rooms a relief climb (8.1, 13.8, 9.9). Leads: either the eased edge is worked out at each room's
  own relief scale, so two scales do not agree along a side (a seam in the drawn ground, hidden or not by the ledge's
  face there), or the test's ruler (TerrainFacts.ground_height() with the room's relief and edge) leaves the scale out
  and the ground as drawn does meet. Not looked at in the game. The test holds the six by name (KNOWN_OFF_SIDES): a
  seventh fails, one that meets again is said.
  **Fixed 2026-10-08 (branch walls, after the ledger's diagnosis and an adviser's read).** The fade near a ledge was
  the one term of eased_edge()'s mask that was a fact of the room, not of the cells: only the ledge's own room faded
  out near the cell across it. Now TerrainFacts.ledge_between(): a cell beside the room is faded near where a ledge
  crosses the line between the two, drawn by either room, and a cell on the diagonal where a ledge crosses the line
  between it and either cell beside the room that it touches. 36 of the 3,937 eased rooms of the world read a
  changed fade (62 rooms draw a ledge); their ground moves within 4 units of that corner only. ground_edges_smoke
  holds no side by name (KNOWN_OFF_SIDES empty; all six meet); ground_audit_smoke, elevation_smoke (its golden
  raised_rooms.json unchanged), ledge_smoke, redhorn_pass_smoke, terrain_smoke pass. Not seen: the seam was one corner
  over 3 units and does not show in a picture at room size; where the neighbour now keeps its height at that corner
  it stands a step over the open cell beside it, as the ledge's room already did (7638: about 3.3).
- **FIX.94 An angular shard at the elven gate's right jamb** (F S · U M · I S · C M) *the off-screen pictures of
  2026-10-08 (14-wallkit-elven-e, Inside the Grey Havens 1607, eyes east); not chased*. A pale triangular facet
  stands out of the wall between the gate's right pilaster and the wall beside it. Nothing else stands there: the
  side holds four half walls and the `DoorArch` (assets/wallkits/elven/gate.glb), so the facet is in the gate's own
  mesh (a Meshy model). Lead: look at the model's right jamb in Blender; a stray or flipped triangle.
- **FIX.95 A cellar under a trapdoor stands in the open at ground level** (F M · U M · I M · C M) *the off-screen
  pictures of 2026-10-08 (16-stairs-a, Dusty Cellar 11145, mume:6600749); not chased*. The map has the cellar at z 0
  with a hidden trapdoor up to 11110; it is drawn as a cut-away earth-walled room on the grass. A room whose only
  way is a trapdoor up is under what is over it: sink it, or draw it only from inside. Its walls' two-brown
  checkerboard is fixed (branch `looks`: WallPieces.build_earth() shaded quad by quad).
- **FIX.96 A dark vertical line down the cliff and a long spike out of the slope on the Grey Mountains climb**
  (F S · U M · I S · C M) *the off-screen pictures of 2026-10-08 (05-grey-climb-c at 7648, -d at 7647); looked at,
  not found*. In -c a thin dark line runs straight down the cliff east of the body (about 6 east of the room's
  middle, from the floor to the picture's edge); in -d a long thin dark sliver points out of the slope east of 7647.
  7648's south side is built in two pieces (`Ground/Side3/Piece0` and `Piece1`, their `Face/Rock` 14.2 and 13.2
  tall, overlapping from 0 to 1.15 east) and its ground's skirt reaches 10.4 under the floor; 7647's south face is
  19.4 tall. Lead: the end of 7648's face at its east edge, or the seam of the two pieces, seen edge on.
- **FIX.97 world_capture draws a black frame when its first view is inside an instance** (F S · U S · I S · C S) *met
  2026-10-08; not chased*. `--view=h:5620:orbit:0:0.8:21` alone gives a black picture ("primitives 385"); after a
  view in the world it draws. Lead: the first room requested at the capture's start being a room of a portal space.
- **FIX.98 A way up on a side beside an exit along the ground: the stair at the side's end, the wall open at its
  middle** (F M · U M · I M · C M) *branch `looks`, 2026-10-08; not counted, not chased*. Where a room's way up and
  an exit along the ground cross the same side (`joined`, RoomWays.place_on_side()), the way stands beside the side's
  middle and the wall keeps the exit's opening at the middle (WayOpenings.plan() places no piece on a side with an
  opening). Where both lead to the same raised room that is two openings for one way. Count them and say what the
  exit along the ground is drawn as there.
- **FIX.99 The Hidden Camp's rock cap is not seen from the room it is entered from** (F M · U M · I S · C M) *the
  off-screen pictures of 2026-10-08 (07-rock-cap-c, from Narrow Trail 15689; again at zoom 45 on branch `looks`);
  not chased*. `patch:mume:6418369` (two rooms joined to the world only by long exits, drawn as a cave) has its cap
  built (`RockCap`, 18.2 across, 4.6 tall) and is one of the 18 caps with a door for their only way in, yet from
  15689 at zoom 21 and 45 the place is a small roofless grey walled room with the body at its door, and a dark
  smudge lies on the ground south of it. Leads: the cap is see-through or off while the body stands at its door (as
  a lid is); whether a camp is under rock at all (its rooms' skies). Risneth's mound (cave:mume:437789, from 8021)
  is right: its opening is a tall dark cleft facing the room, seen edge on by the map camera south of it.
- **FIX.116 A town's streets that are not paved: what is left after Bree** (F M · U M · I M · C M) *the user,
  2026-10-08: "i think the city doesn't really have that many paved roads, does it? Please, check it out together with
  descriptions and make an exception in this case, if necessary - change the roads. Also, may be change tharbad and emyn
  new city and also the vale city where beorn lives."* **Done on branch `looks`:** an area's (or a room's) `streets`
  (earth, sand, cobbles, paved) stated for Bree in data/overlays/regions.json (64 street rooms by their words); done 2026-10-08 (branch looks); history in docs/history/todo-done-2026-10.md
  Tharbad (15 of 94 street rooms say paved, 6 mud, 72 nothing; a stone town in ruin) and the Beornings' Ingrove (its
  two streets are stone by their words) keep their paving. Left: (a) "emyn new city": the user, 2026-10-08: "there is some new
  settlement in dol guldur or emyn, south east, the only 'city' where black numenoreans get citizenship except
  tharbad". Not on adra.xml: the areas Dol Guldur (246 rooms), Emyn-nu-Fuin (464) and Southern Mirkwood (44) hold no
  room of terrain CITY and no shop, inn or office by name, and no room east of x 520 names a citizen; the map's
  export is older than the settlement, or it is mapped elsewhere under no area. Wulfston (Dunland, 309..316,-249..-243:
  22 street rooms, a Dunlending fort of tents and earthworks) is the one other Mannish town of the south-east; its
  words are "muddy trail", "trampled earth", "Covered in small stones", "Remnants of Paving": a candidate for
  `streets: earth` once the user names the place; (b) the readings' tool has no earth, sand or gravel for a street (tools/readings_materials.py): 24 of
  Bree's rooms say so in words the reader does not take, so the area's statement and 9 hand rooms carry them; (c) an
  earth street meets a paved one on the room's line, and a paved neighbour's ground still blends in at corners (the
  ground's type is still paving: GroundEdges.TYPES); (d) stated cobbles are drawn as cobbles only in a town with the
  statement; map-wide is one gate in `street_floor()`; (e) Tharbad's Snake Alley ("broken and covered with mud") and
  the like have no look of broken paving.
- **FIX.117 A model over a miniature's own rooms: the Prancing Pony's, and better rocks** (F M · U H · I M · C M) *the
  user, 2026-10-08: "Can we get something nice to the prancing pony inn? Either make it an instance and place some
  nice render right there where it is, or somehow place the render, but hide it when people enter it, as a
  miniature? Do we even have such a mode? (if yes, we should replace or create better rocks instead)"*. The mode did
  not exist for a model file (a lid and a rock cap did it with generated shapes). **Built on branch `looks`:** a
  miniature's hand `model` stands over its own rooms and the Pony has its model (Built 2026-10-08, branch looks); history in docs/history/todo-done-2026-10.md
  **Left:** (a) the porch is about 9.6 units west of the door room's door (the model's door 1.1 east of the middle, the
  door room 117079 the east column, 10.7 east): the model is kept centred, since moved east it would stand in the
  Towering Stable (117613); the body steps towards the wall east of the porch and the model comes off as it enters.
  A model with its porch in the east third, or the inn's rooms laid out again under this one, would close it; at
  play zoom (21) from the street only the inn's foot is in view; (b) the ground behind the inn (14 deep, where its north rooms are) is a plain plate of the street's colour; (c) rocks: the 102 rock caps (18 with a door) are generated per place from its cells and mouths
  (`RockMass.build()`); a cave miniature given a `model` already takes it in place of its cap, so better rocks are a
  few rock-hill models with a mouth, by footprint (1 x 1, 2 x 1, 2 x 2 cells), and a rule or hand entries that choose
  and turn them to the place's way in; odd shapes and several mouths keep the generated cap. Not built.
- **FIX.118 The release build crashes at exit: "double free or corruption"** (F H · U M · I M · C S) *the user's run
  of the release 20e8c90b on the ThinkPad, 2026-10-09 01:38*. After a normal session (`play.sh -- --warm-up=on`, the
  explorer and the land, no MUME login), closing the game printed the exit leaks (a `GeometryInstanceForwardMobile`
  page in use, 1 `SceneForwardMobileShaderRD` shader never freed, RIDs leaked: 2 meshes, 1 material, 1 shader, 2
  instances), then `double free or corruption (!prev)` and an abort with a core dump (pid 107290). Nothing in
  `data/` was being written. The leaks alone are the usual exit lines (docs/perf/test-audit-2026-10-08.md); the double
  free is new: a node or resource freed twice in the shutdown, perhaps the one whose instances leaked. Look at the
  core (`coredumpctl info 107290`) and at what the game frees by hand on quit. Seen on the same runs, both starts:
  `Attempt to disconnect a nonexistent connection from 'root:<Window>'`, signals `focus_entered` and `tree_exited`,
  callable empty (a disconnect of a lambda or freed callable, after the first view's discovery frame); and, with the
  warm-up on, three "shader requires tangents with a mesh that doesn't contain tangents" warnings (a mesh the
  warm-up shows, before the map loads).
- **FIX.119 Columns the words set out drawn as one piece at a random place** *the user, 2026-10-08*: "Another remark.
  Very often descriptions mention "columns at the walls" and in the room there is like exactly one column randomly
  somewhere".
  *Done on the branch `columns` 2026-10-08/09:* arranged columns stand as the words set them out; measurements and rules in docs/history/todo-done-2026-10.md
  *Still wrong or open:* a tall pillar is the 4.2 file stretched in height, so under the Bronze Hall's 11.6 its foot
  block is a tall box (a shaft to stack is wanted: **a pillar in three pieces, foot, shaft, head, for each kit**); the
  elven, mannish, orcish and timber kits have no pillar and their rooms draw the generic dark column; the count does
  not grow with a room larger than a cell; a reading's count (`n`) reaches the rule only where its words say the
  number; the columns of an arrangement cannot be dragged one by one in the editor.
  *The same fault in kin, counted and not fixed* (rooms whose words set several along or on the walls, and how many
  pieces they draw today): torches, sconces or lamps 109 (none 5, one 30, two 74); shelves or bookcases 109 (one 91,
  two 13); tapestries, banners or hangings 36 (one 34); benches 24 (one each); alcoves or niches 18 (none drawn: no
  such kind); tables 16 (one 11, two 5); statues 12 (one 9, two 3); arches 9 (none 6). The same reader would serve
  them by a `words` pattern a kind; benches, tapestries and sconces along the walled sides are the cheap ones.
- **FIX.120 Other things the words set along the walls drawn as one piece** *the coordinator for the user,
  2026-10-09, on FIX.119's remark* ("very often descriptions mention ... at the walls and in the room there is like
  exactly one ... randomly somewhere"). *Done on the branch `wall-kin` (pictures: captures-2026-10-08/walls/WALL-KIN-*):*
  Built 2026-10-09 (branch wall-kin): torches, shelves, benches, tables, statues, banners stand as sets along the walls; history in docs/history/todo-done-2026-10.md
  *Left, listed:* alcoves and niches (18 rooms; no kind) and arches (9; a side's architecture). *Still wrong:* the
  sets are of the kind's ordinary pieces, so six lanterns in a hall are six of the same few models; a table at a wall
  has no chairs; the pictures show little at the play camera's size, and the banners not at all.
- **FIX.92 A click reads the land of the last walk; two picks near a miniature's footprint land in the wrong room**
  (F M · U L · I M · C S) *left open by the fix of the camera keep-out's faults, 2026-10-08 (3ccd6f69's body;
  CHANGELOG); leads, not chased*. (The number 91 was a ticket filed and taken out the same night, bd9f6e76, and
  CHANGELOG names it; it is not used again.)
  (a) A click reads the land as of the last walk, not as drawn now: `Walker.land` is what a walk under way stands on
  and what the click reads (`Walker.ground_field()`, `RoomMenu.ground_hit()`), and it is kept only when the walker
  reads it (`Walker.land_height()`). That is the documented contract; whether a click should read the land as drawn
  each frame is the user's call (U).
  (b) With the land as drawn each frame, a point 0.6 outside a miniature's footprint rectangle still picks a room of
  it (`RectIndex.pick_in_spaces()` asks by cell; patch:mume:14342778 seen from 117063), and at the camera's steepest
  angle a point on house:mume:1758033's footprint picked 103346 at 1191. Both showed only because the keep-out had
  moved local_spaces_smoke's points; neither is from the night's landings. To do: reproduce each with a fixed camera
  in a test, then decide whether the pick asks by rectangle.
- **FIX.88 `found run` fails its own step-5 check on main with nothing proposed** (F H · U M · I M · C M) *met on the
  map-editing block, 2026-10-08, desktop; described, not chased*: on an untouched worktree of origin/main (ead09fa5)
  `tools/found.gd -- --map=adra.xml run` ends "the diff has 0 entries" and then "the migration check FAILED, 3
  differences: the fit answers differ; the layout's fingerprint differs (the rules' ids matched to the stored ones);
  the moved differ", exit 1. So the map laid out from the stored form does not stand as the rules lay it out, or the
  check compares wrongly, and a run that proposes nothing cannot bring found.json's header up to date ("a run that
  proposes nothing brings the header up to date by itself" never happens). On the block's branch the run's entries
  were accepted (`accept --all`, which writes the header), the two hand rejections that followed changed the layers'
  hash again, and the header's `layout_inputs` and `placements` were then set by hand to the values the last run
  wrote into `.found/found.next.json` (its diff was empty); `found bake-input` and tests/found_fresh_smoke.gd pass.
  To find: which of fit answers, fingerprint and moves differs first and since which landing (found.json on main was
  made 2026-10-08T00:56).
  **Done 2026-10-08 (branch found):** one cause for the three: the run laid its reference out under the rules' names of
  the day, where a hand's statement under a stored id does not bind (tools/found_tool.gd lay_out(), adopt_ids off). The
  reference is now this run's spaces under its own matched ids (`matched_rules()`, `LayoutPipeline.Options.rules`);
  eight `placed` answers the file had kept from the wrong reference accepted (no room of the map moves); a failed
  check names the spaces and rooms. A run with nothing proposed refreshes the header itself (2.22's guard closed), and
  `tools/found_refresh.sh` is the one command after a layer changed (docs/r4-found-layer.md, "The refresh").
  Left, said by every run: S-18 reads the hand's apart ids by today's name (SpaceRules._apart_ids in run()), so eight
  hand entries under stored ids that are not today's do not keep their space apart from the one-place merge.
- **FIX.89 Rock caps over places that are no caves** (F M · U M · I M · C S) *met on the map-editing block,
  2026-10-08; a lead*: of the 18 rock caps whose only way in is a door (tests/mapedit_block_smoke.gd prints them) at
  least seven are built things by their names, drawn as a hill of rock because their room reads as underground: Crazy
  Wizard's Hut (cave:101335), A Wooden Cottage under the Three Trees (cave:111195), Inside a Tree
  (cave:mume:6447809), Inside the Old Hobbit Mill (cave:mume:8611828), An Abandoned Sheepfold (cave:mume:7662748), A
  Hobbit Hole (cave:mume:6305497, from 2545), Foyer (cave:mume:3984532), Dimly-Lit Lounge (cave:113482). The user read
  the Warm Cave's cap as "the hut" (2026-10-07). To decide: their sky (a reading's or the rule's), or a hand entry each
  as the hobbit homes outside the Shire got (2026-10-07).
- **FIX.90 What a hand cannot say about a climb in the relief block** (F M · U M · I M · C M) *met on the map-editing
  block, 2026-10-08; leads*: (a) data/overlays/relief_scale.json lies over spaces.json (MapOverlay.DEFAULTS), so a
  hand line cannot set a room's `relief_scale`: Foothills of the Grey Mountains (7649) is still drawn at 0.70 for a
  step of 13.8 to the river that the hand's `elevation` -9.2 has made 4.6; (b) a room raised more than half a storey
  over the room at the other end of a long way loses the way's trodden path (PathRules, "same band"): the two hand
  climbs from 7648 to 7646 are 2.0 each for that, where the words want a storey each, and the rest waits for a bake
  (terrain_facts_hand.json orders, as the Redhorn's); (c) the rule that raises rooms of one name with a raised room
  lifted Grey Mountains (7645) with the top (7646): held off by hand (`elevation: null`).
  - **Done** (grey-mountains-bake, landed 2026-10-09): the climb is the land's own (ledges at 3.5).
- **FIX.86 Findings of 2026-10-07, not looked into** (the evening batch; each is a lead, not a diagnosis):
  - **Caves placed by rule on steep land under the land's surface.** The surface stands well over the floor of
    cave:mume:8635837 "Dark Cave" (+16), cave:mume:13034223 (+14) and cave:mume:14549253 "Troll Cave" (+8); the probe's
    log is /home/db/mume/storage/captures/combe-miniature/probe/all-miniatures-surface.log. A lead only: which caves,
    by how much and whether it shows are not established.
  - **A town wall along Cobble Street's east side?** After the hobbit homes outside the Shire became small models
    (ae165641) a town wall may stand along Cobble Street (117082) between the street and the home's square: check,
    and decide whether it should.
  - **Archet: the cottage row north of the well without roofs.** Seen in one capture, at 235..237,-90; not looked at again.
  - **The log hut inside-the-hut-11187317** needs the next world bake before its skies can ship (TODO B.6: a 2x3
    footprint in baked land that holds 2x2).
    **2026-10-10, package 6:** nothing to write: U1 (0e75e22f) put the three rooms' `sky: roofed` in
    readings_places.json, and found.json holds the hut as a roofed building on its 2x3 footprint since (a hand entry
    in readings.json too breaks test_readings_places: taken out again); the bake took nothing of it (a local space). Its drawing on the slope (the Sleeping Quarters' wall 3.46 over the land) is not
    measured again.
  - **A dark slate-blue flat patch beside the Stone Hallway's cave mouth** at the Rock Face (stone-hallway-1264144,
    a portal since the sky changes): unexplained.
  - **The chest kind has the crate kind's fault** (found with the fix of stairs_smoke's Dusty Cellar, 11145): its
    footprint is 0.5 (1.0 across) and its piece has no `widest`; `decor_crate_iron_bound` stands 1.31 wide at the
    kind's 0.75, `single_chest_dark_iron_bound` 0.99. No test fails on it. Hold it to 1.0 as the crate is held to 0.9?
  - **`found run` header refresh:** closed 2026-10-08 with FIX.88 (branch found); see docs/history/todo-done-2026-10.md

- **FIX.87 A hidden door on a way along the ground shows as an opened wall in Discovery mode** (F H · U M · I M · C S)
  *found 2026-10-07 applying the orc mine's layout; read in code, not seen*. The mine's third way up, Collapsed
  Mineshaft (mume:15577975) up to Collapsed Mine (mume:15884516), is a HIDDEN door ("rocks"). Since the layout
  landed it runs north along the ground as a ledge. With Discovery on and the door not found, DiscoveryPolicy.exits()
  drops the exit (no path, arrow, label or upper room), but the lower room's wall on that side is still opened and
  the rock face built: MapElevation.across() reads the map's raw targets (`climb`, map_elevation.gd ~228) and
  RoomSides.build_side() opens the wall on `through` (room_sides.gd ~246) with no Discovery check. A hidden stair
  straight up leaves no such trace. Fix: `through` (and the face) only for an exit Discovery lets the player know;
  a test with a hidden climb on a side, found and not found. Check the same for the other places with ways along
  the ground (the Dwarven hall, the catacombs valley) and any later one. Whether it applies to this very wall is
  inferred (it depends on the side being a kit or stone wall and on `face`).
  **Partly fixed 2026-10-08 (landed with the way kit, cd6deff2):** `through` is now false, and the face plain (no ledge look, no notch),
  where every way up or down joining the two rooms is a secret door not found (`WayOpenings.way_between()`,
  `hidden`); tests/way_kit_smoke.gd builds a hidden climb found and not found. Left: whether the room across is
  built again when the door is found (the copy shown may be its), and the same check in the game at the mine.
- **FIX.85 A prop taller than its building's lid: what is left** *landed 2026-10-07 (397f94b8)*: buildings_smoke is
  green; a prop under a lid is drawn smaller to stay under the eaves (one prop map-wide: the tree the game lists in
  Ranger's Quarters, 8040, at about 0.8). For the user: keep the small tree indoors, or judge the `indoor: false` prop
  rules by the room's roof instead of its terrain, which removes it and changes other roofed CITY rooms' props (not
  counted)? buildings_smoke still samples every fifth building (the whole survey takes about 3 minutes).

- **FIX.84 Bridges: what is left after the fix of 2026-10-07** (F M · U M · I M · C M) *the user, 2026-10-05: "The
  bridges are broken"*. Landed 2026-10-07 (branch fix84-bridges; CHANGELOG): every bridge's deck is brought to the
  ground its ends lead to (MapLayout.settle_bridges()), stone where the neighbours' words say stone, and
  tests/bridges_ground_smoke.gd guards all 143 (21 stood with an end off the ground, 5 are left). Open:
  - **Seen on the screen: nothing.** The Redhorn's Bridge in the Pass (15265, by 15264) and Hobbiton's Bridge over the
    Water (2434, by 2433) are the first to look at.
  - **Hobbiton's bridge arches** (the user, 2026-10-07; branch fixes-batch-1): its ends stay 1.5 over the river, on
    its roads, and its middle rises 3.5 to BRIDGE_CLEARANCE, 5.0, by rule for any bridge whose banks cannot rise
    (MapLayout.arch_of(), BridgeArch; 1 of the 143). Not seen on a screen: the hump is steep (3.5 up in 8, about 35
    degrees at its steepest), the deck is a thin arched ribbon with no spandrel under it, and what else stands in an
    arched bridge's room (a way down beside the deck, things on the floor) is not lifted with it.
  - Five still stranded, named in the test's KNOWN_STRANDED: the Arching Web Bridge 108045 between its two Platforms
    above a Wide Chasm (107120, 108046; 1.9 and 2.1 off, cause not found) and the rope bridges High in a Tree
    (118068, 118069; 0.9 apart, one in the world and one in a miniature). Two ends lead nowhere over a drop (107120
    north, 3474 west).
  - Banks now take the whole step within half a room (the Redhorn trail drops 4.6 to its deck east of the bridge):
    steep, to be looked at. Under a dry bridge there is still a dark floor 4.5 below the deck.
  - LayoutLand.bridges_among() took 715 ms once, cold, on the loader thread: into P.15's check.
  - Map tests the change can reach and nobody ran: ledge, ground_model, ground_build, ground_diff, rectangles,
    seat_vertical, geo_tool, the pandora_* tests, town_sides, discovery*, roads, minimap, horizon, waterfalls,
    map_report, room_moves, overlay_keys, found_fresh, found_live_area, way_placement.

- **FIX.80 High mountains between the camera and the character do not go see-through and block the view** (F H · U H ·
  I M · C M) *the user, 2026-10-05, screenshot from above The Redhorn Pass (#15261, mume 2491160, 380,-152)*: "high
  mountains which are distant to the character, but close to the camera do not go transparent and block the view". A
  tall rock face and slope stand between the camera and the body and fill the right half of the screen, solid, while
  the walls and props close to the character fade as the occlusion rules make them. The fade seems to pick by distance
  to the character, so land far from the body but near the camera is never faded. Wanted: whatever stands between the
  camera and the character and hides them goes see-through (or the camera is kept in front of it, MAPEDIT.12), the
  land's relief included, by the line from the camera to the body rather than by distance to the body; never darker,
  readability over atmosphere. Owner: Map soil and occlusion issue (with MAPEDIT.12, the camera inside the mountain).
  **The half that keeps the camera in front, landed 2026-10-08 (2eda9fe2, mended by 3ccd6f69), unseen** (MAPEDIT.12's
  keep-out, tests/camera_keep_out_smoke.gd in the map tier): the line from the eye to the body is clear of the drawn land in every pose
  measured, so the land no longer hides the character. Still open, for the user's look and whoever holds
  src/world/map_window.gd: relief beside that line can still fill part of the screen and is never see-through (the
  land's shader has no see-through path; fade_walls() fades walls and lids only), and mesh-only rock (RockMass, cliff
  pieces) is not counted. Decide after seeing the keep-out whether a fade of the land is still wanted.
  **The land's cut along the line of sight, 2026-10-08 (branch camera), its firing look unseen:** the world land's
  shader (world_terrain.gdshader, `cutaway`) took the land within 20 + 0.3 a unit of the line that stood over it less
  2, three of its four limits planes: with the camera keeping the line itself it only took land BESIDE a clear line
  and opened straight-edged wedges onto the background (7972: 852 square units, none within 1.5 of the line; 7630
  after the catch-up bake). Now the last resort: off while the camera keeps the line to the body (OrbitRig.keeps(),
  CameraController.land_cut()), on (eased) when it is panned or drawn off the body or the body is under the land;
  the body's own width (4 + 0.06 a unit); no plane (three soft limits, two moved by the land's noise, a noise
  threshold, a tinted rim). **Left:** no picture shows the new cut opening the land (no view found where it does); a
  cut over a body under the land can still show the background through its core (nothing is drawn under the land).
  **2026-10-08 (branch camera):** mesh-only rock is counted now (MAPEDIT.12's note: at 15261 the default view showed
  only rock, which was the cave's RockCap in the line, not relief beside it); the fade of the land beside the line is
  still the open half, for the user's look.

- **FIX.79 Stepping out of the Small Hut (7730): the body lands under the ground of Base of a Cliff (7623), no soil under
  the hut** (F H · U H · I M · C S) *MAPEDIT.7*: the walk out of a small building lands the body near the next room's
  edge at a height below the drawn ground (GroundField.surface()), so the eye sinks and sees through the land; the hut
  stands with no soil skirt under it on the slope (R.3 P3). Find why the landing spot's height is not the drawn
  ground's (the walk's end point, the room's floor vs the eased land at the edge, the cliff's relief), fix both ways,
  and give the hut its soil. Owner: Map soil.
  **The soil (R.3 P3, 2026-10-05):** done, the hut's south edge meets Base of a Cliff's ground; see docs/history/todo-done-2026-10.md
  **The landing height is fixed on main since 2026-10-04** (08808d7f, CHANGELOG "FIX.79: a body walking into a room
  stands on its drawn ground"; the paragraph above predates its landing): Walker.player_spot() stands on the room's
  drawn ground, map-wide. tests/walk_ground_smoke.gd holds 7730 -> 7623 and back within 0.1 (green on a3d74a58,
  2026-10-08). Left: the user's look at the hut (nothing rendered); a view through the land from a low camera there is
  MAPEDIT.12's keep-out.

- **FIX.78 A Grey Havens block cut off from the town by the instance's sea** (F H · U H · I M · C S) *MAPEDIT.4*: by
  Starlight Garden's block was drawn across open water. Done 2026-10-08 (branch fix78-havens-block, hand data), seen off screen; history in docs/history/todo-done-2026-10.md
  - Open questions: the rules' side ("both ways") is not changed: S-7 fits a house whose rooms MMapper strung out
    into the one free cell at its door, and below about half scale it becomes a separate instance (the Courier
    Service at a fifth); S-7 seats a lone room up from a street as a keep beside the street (the Observation Post).
    A rule change belongs with 2.21 (up is up, its design first) and the towns pass. The same pattern among the
    rule spaces standing directly in the other town instances: Bree 2 (Seer's Lodging, a house drawn as an instance
    at half scale; Ashep's Study Room seated by a stairwell), Ost-in-Edhil 1 (The Drowning Pool cave, drawn as an
    instance), Fornost Erain 2 (A Dwarven Hall and A Low, Damp Tunnel, caves seated by a
    stairwell); Rivendell, Lorien and Tharbad none. Fix these by hand like the Grey Havens, or wait for the rule?
  - The towns: done by hand on branch fix78-towns, unseen (tools/place_by_hand/bree_city.json, ost_in_edhil_city.json,
    fornost_city.json; five rule spaces rejected, the rules not changed). Bree: Seer's Lodging (117687) in its own cell
    239,-115 between the cemetery and Mason Road, its crypt and resting place a storey under it as MMapper has them;
    Ashep's Study Room (119721) a storey over Mahadewi's Garden in a stack (stack:119366, with the Simple Bedroom).
    Ost-in-Edhil: the Drowning Pool and the Daunting Grotto a storey over Watery End, in the east halves of the Deluged
    Chute's and the Fluvial Aqueduct's cells. Fornost: A Dwarven Hall's nine rooms under the Old Ruins (storeys -1, -2,
    216,-5 and round it); the Low, Damp Tunnel's three a storey over the Small Pond (the instance's own stacking); the
    twelve rooms added to the Fornost instance's hand room list (they had fallen into the world). Every exit meets.
    instance_cache_smoke and reach_preload_smoke now take Fornost and Minas Brethil as their town with an instance
    inside it. The census found nothing more of the kind; left by earlier choices: Fornost's hand instances Minas
    Brethil and Arnor Park (FIX.52) and A Long Hallway's house (patch:mume:1621419, FIX.64), and the old city's ruins
    west of the palisade, which stand in the world.

- **FIX.77 Rooms aboard ships and ferries: a deck with water round it, not a paved yard on land** (F H · U H · I M · C M)
  *MAPEDIT.3, the user, 2026-10-04*: inside a ship instance (the White Ship's moorings ship:hand:white-ship-havens and
  ship:hand:white-ship-valinor, the fishing boat ship:hand:fishing-boat, FIX.74) and on ferries map-wide (rooms whose
  words or names say aboard / on board / deck / ferry / raft / barge), the rooms are drawn as their terrain says (CITY:
  paving, stone walls, house fronts) on the instance's or world's bare land. Wanted: the rooms drawn as the vessel's
  deck (planks; rails or gunwales instead of walls; the openings where the exits are; masts, rigging and hatches by
  the words: "four masts reaching up into the sky"), the decks below as a hull's inside, and the water all round
  outside: the instance's sea (InstanceSurround/SeaLevel, the ship at sea level as FIX.74 placed it) or the river for
  a ferry. Both ways: a rule for ship and ferry rooms, and the three hand ship instances as its first cases. Unseen
  until a capture or the user's look.
  **The user, 2026-10-05 (again, screenshot aboard A Large Fishing Boat #1725, ship:hand:fishing-boat, still a paved
  walled yard on bare grass):** "Add TODO to fix the ferryies everywhere." So map-wide, every ship, boat, ferry, raft and
  barge room, not only the three hand ship instances; raise it in the queue.
  **Built 2026-10-08 (branch havens), seen off screen:** vessel decks as a `waterfront` kind "vessel" for ten hand-listed rooms; history in docs/history/todo-done-2026-10.md
  Left, seen in the pictures: no masts, rigging or hatches by the words (props, later); round Below Decks the
  surround is bare land, not the sea with the hull in it (a storey with no waterfront has no sea level); the Ferry in
  the Anduin stands on reeds with no water (FIX.113); the decks are square cells, a ship's outline only from outside
  (FIX.74's model). Open questions: U, "The White Ship's decks".

- **FIX.76 The Dwarven Guard Tower by End of the Worn Trail (87): up is up, the tower east, the Stables squeezed, the
  Blue Mountains as a city** (F H · U H · I M · C S) *the user, screenshots 2026-10-04*:
  - Inside the tower, Top of the Tower (759, "the flat roof of the high Dwarven tower") stands beside the Dwarven Guard
    Tower (758) on one level, though 758's way up leads to it: "Why is exit up not UP in the instance? Nothing bothers
    us here, just move it really up." Stack 759 over 758 (and the hall below, 17806 down, under it).
  - Swap: the tower (entered east from 87: "an ornate archway to the east leads inside") takes the cell east of 87
    (34,-45), where The Stables (760) stand today; the Stables (north of 87) become a small room squeezed into 87's cell
    on its north side.
  - The Blue Mountains' city two cells west of 87 (down the Marble Staircase 86 / An Inlaid Stone Walkway 85) gets a
    city icon instead of the gate.
  Hand data (the tower is the rule space tower:mume:5213486 anchored at 87); both ways: say which rule laid 759 beside.
- **FIX.75 Roofs drawn with an offset from their walls** (F H · U H · I M · C S) *the user, screenshot 2026-10-04 at the
  Fish Quay (#1723, Grey Havens)*: "The roof is drawn with a strange offset". Several house roofs round the quay stand
  shifted from the walls under them (overhanging one side, short of the other). Likely where the roof lid of a building
  (MapBuildings / MapRoof, the lid over a group of roofed rooms) is computed from rooms whose drawn rectangles differ from
  their cells (hand positions, half cells, squeezed rooms) or from a building's member list that includes a moved room.
  Measure headless, for every building with a lid in the towns, the lid's rectangle against the union of its rooms'
  drawn rectangles, list the misfits per town, and fix the cause (both ways).
  **Done 2026-10-04 (branch fix75-roofs, look unseen):** the window stood each lid at its anchor room's drawn middle
  while MapRoof lays it cell by cell from the anchor's cell, so a room a quarter cell off its cell took the lid with it.
  Now MapWindow.lid_transform() stands it on its cells; lids measured 2026-10-08 (roof_fit.gd), none off; the heights were the fault: MAPEDIT.14; history in docs/history/todo-done-2026-10.md
- **FIX.73 Piers, jetties, quays and docks drawn as paved walled yards** (F M · U H · I M · C M) *the user, screenshot
  2026-10-04 at Fishing Pier (#1618, Grey Havens)*: "it totally does not look like a pier. What can we do? Do we have
  models for that? Special flag for such rooms? No output of the room description reading on such special rooms?"
  Reading, proposal, agreed split, built (47206d2c; second step branch fix73-decks2) and the open questions with what was seen, 2026-10-04..08: history in docs/history/todo-done-2026-10.md
  **Approved by the user (2026-10-04):** "Yes, please do at least this two things": piers, jetties, docks and landings
  as plank decks over water, quays as a stone edge with the water along one side. Map Editing builds it together with
  FIX.69(a)'s sea edge, reading the place kind and ground from the readings (agreed with Map Analysis).
  Agreed with Map Analysis: the place kind and the ground come through a small generated layer of Map Editing's own,
  tools/readings_place.py -> data/overlays/readings_place.json (a `place` field), modelled on tools/readings_mist.py
  (quoted rows only, evidence per room, OverlaySchema constant and validator, MapOverlay.DEFAULTS entry under
  readings.json, a python test).
  **Built, landed 47206d2c (Map Analysis, 2026-10-04), with FIX.69(a):** a pier, jetty, dock or
  landing on land under the sky is a deck over water (14 rooms: "bridge:pier" planks on pilings with no rail, or
  "bridge:jetty" a mole of dressed stone; no walls but doors, no house fronts, water under the deck across the cell); a
  quay keeps its street floor and gets a stone face, coping and bollards along its open water sides (Grand Quay 1651
  west). readings_place.json's water sides now include the sides with no room across and no way through (the Grey
  Havens' gulf has no rooms); 37 waterfronts. Nothing looked at yet: a capture needs the user's OK.
  Open questions (answered below): (1) 12 of the 18 quays read planks as their ground (the Grey Havens' Fish Quays 1660/1664/1723/1724,
  Ferry Quay 1661, Herb Quay 1662, Textile Quay 1726, Grand Quay 1727, Small Ship Dock 1721, Broad Pier 110637; Upon the
  Lamplit Quay 95764; Tharbad's On the Docks 119659): they get the stone edge as approved; should a plank quay be a
  timber wharf (planks to the edge on pilings) instead? (2) Landings and docks that are rooms of water (The Natural Pier
  on Celebrant 17143, A Small Pier 113467, A Ruined Log Dock in the River 105885, Small Landing 118302) keep their water
  and get no deck: want a deck standing over the water there too? (3) Indoor or underground waterfronts (By the
  Stinking Pool 4015, Tharbad's A Landing 11653, the cave's Landing 110036) keep their walls, no deck or edge: leave
  them? (4) Left out of the data as no waterfront: 8 landing places with no built ground (6220, 6221, 8557, 11640,
  12825, 13448, 21601, 105269), On a Landing 5615 (a stair's landing), The River Bank 11553 (its quay is south of it):
  right?
  **Seen 2026-10-08 (branch havens, off screen):** the Fishing Pier reads as a plank pier on posts, the Fish Quays as
  timber wharves (/home/aza/mume/captures-2026-10-08/havens/FIX73-1618-before.png, FIX73-1724-before.png). Seen and
  fixed: the water under the pier drew its bank along the pier's water sides, a straight green strip under its east
  edge; MapPresentation.water_edges() now counts a waterfront deck's sea-edge sides as water (FIX73-1618-after.png).
  The strip on its west side stays: a room stands there (Rocky Crag 1619), and a bank against land is the rule.
  **Answered by the user (2026-10-04):** (1) "Timber wharf where it says planks": the 12 plank quays become timber
  wharves (planks to the water's edge on pilings, no stone face); the stone edge stays where the words say stone or name
  nothing. (2) "Yes, a deck over the water" for the four rooms of water. A ruined log dock looks ruined by its words.
  (3) "Give them a small landing": a short plank or stone landing at the water inside, walls kept, no sea outside.
  (4) Left as is: the 8 natural landing places, the stair landing 5615, The River Bank 11553.
  **Second step built (branch fix73-decks2, 2026-10-04; headless, nothing rendered or looked at):**
  open sky. (4) unchanged. Left: the reeds and stumps the words put in 17143 stand on its deck; the look is unseen.
- **FIX.71 Atop the City Wall (1710) drawn as a lone walled box on bare land, not on top of the city** (F M · U H · I M ·
  C M) *the user, screenshot 2026-10-04*: 1710 is up from Rampart Road (1611) and the coordinates say so (X 48→47,
  Z 0→1, in the Grey Havens instance), yet standing in it shows only that room, a walled square, on bare land: the
  instance's storey 1 is drawn alone, so the city under it is missing and it reads as a place of its own. The user: it
  should not be its own place. Wanted: on an upper storey that stands over the town (a wall walk, a roof, a tower top,
  an observation post), the storey below is drawn too (the town round and under it), and a wall walk is drawn as the
  top of the city wall (a walkway with a parapet; its words: a barricade with holes at the eastern edge), not a box.
  Look at MapWindow's drawn storey (map_window.gd `drawn_storey`, the frame cache) and the stacks of FIX.52. Both ways.
  **All cities** *the user, 2026-10-04: "check other rooms in the cities for the same issue"*: count headless every room
  of a town (instance or world) that stands on a storey above the town's own (wall walks, roofs, tower tops, upper
  floors of stacks) and is drawn without the town under it; list them per town and fix them the same way.
  **The town under it, done 2026-10-04 (branch fix71-upper-storey):** 123 rooms in 12 instances now draw their town under them; history in docs/history/todo-done-2026-10.md
  before (floor_storey()). Left: 39 rooms of the world (tree flets, Lórien's surroundings at z=0 over z=-1), whose
  ground floor the distant map draws under a storey over it (MapHorizon.show_ground_below()), left as they are; the
  wall walk drawn as the top of the city wall (a walkway with a parapet, not a walled box) is still open.
- **FIX.72** done 2026-10-04: the room panel names the place a room is drawn in (developer view); see docs/history/todo-done-2026-10.md
- **FIX.70 Harlond's gate: Near a Dock into the cave instance, the Grey Havens as an elven-city miniature west of the gate**
  (F H · U H · I M · C S) *the user, screenshot 2026-10-04 at Near a Dock (#104402)*. Today Near a Dock (104402, WATER,
  61,-76: "the ocean opens up to the west ... a hollow in the rocks to the south might provide a safe landing") stands in
  the cell west of Harlond East Gate (1122, 62,-76), entered from A Watery Cave (1124, 58,-77) to its south. The user:
  - 104402 belongs to the instance to the south (the watery cave's: 1124, Tunnel's End 1125 ...) and is squeezed in
    one cell north, as a cave mouth or similar;
  - 1122 stays a single room, and the cell west of it, freed from 104402, holds the Grey Havens drawn as an elven-city
    miniature (today the city is a portal instance anchored at 1122, patch:mume:10231973).
  Hand data in spaces.json; both ways (the user): say which rule put 104402 there. Open questions: "squeezed in 1n" read
  as into the cell north (61,-75, The Gulf of Lhun 104383) as part of the cave's place; confirmed by the user (2026-10-04).
- **FIX.69 The Gulf of Lhun's shore: rooms walled to the west and the land drawn where the sea is** (F M · U H · I H · C M)
  *the user, screenshot 2026-10-04, the coast by the Grey Havens*: "We are at the gulf. So there is no west only because
  it gets too deep. No stones or similar ... the whole west edge should already be open sea. The same applies to the
  'land' texture to the west - it should be sea and our rooms should be the sealine." Two joined issues; fix both ways:
  - **The shore rooms' sea side.** A room on the shore whose missing exit faces the gulf (its words: deep sea, strong or
    crashing waves, the gulf, rough waters, breakers; 111 rooms map-wide carry such words, 30 in the Grey Havens, 59 with
    no area) gets an open edge onto water there: no hedge, fence, stone or rock, and the water drawn out from it. Needs a
    "sea edge" side kind in the wall decision (MapPresentation.local_boundary/boundary, which today give hedge for
    FIELD, rock or stone) chosen from the words and the neighbouring WATER/SHALLOW rooms, plus the readings where they
    say "the shore". Check the room words one by one along this coast.
  - **The land behind.** The world surface (the heightmap/land texture under and beyond the rooms) shows sand and land
    west of these rooms where the gulf should be. Either the surface's coastline does not line up with the rooms'
    world positions here, or the surface has no sea there. Measure headless where the surface's water line runs against
    the shore rooms' cells along the gulf, then either carve the sea into the surface where shore rooms say so, or move
    the surface's frame for this region; the rooms are the sea line. The land and the surface belong to "Map soil"
    (R.3); the sea-edge side kind to Map Editing; agree the split.
  **Measured (Map soil, 2026-10-04):** the surface's gulf (the ME-GIS coastline) stands 1-4 cells west of MUME's own
  gulf water rooms (104377-104391, x 61-62, y -67..-76) and 3-6 cells west of the shore rooms (1367, 108298, 256, 257,
  1153/1158/1159), leaving a strip of land, sand and river paint between the rooms and the sea. Cause: the bake's fit
  is poor along the Lhun (15.8 km median). Proposed: refit the bake with the gulf and shore rooms as constraints, then
  carve any gap left; it re-bakes the west, so it waits for the user's go. The sea edges (a) face west/south-west on
  those rooms. Open questions: go for the refit of the west?
  **(b) Done on branch soil-gulf (Map soil, 2026-10-04; the user's go "Re-bake, then carve gaps"), to land:** bake.json
  `coast` (20 sea and 13 shore rooms, each read one by one) is fitted to ME-DEM's coast as a local correction of the
  warp (CoastWarp, faded out by 45 cells, so nothing further moves). Coast line median 0.0, p90 1.0 km. Every listed sea
  room's cell now holds the sea; 6 were carved by the hand layer `coast.carve`. FROZEN_PATHS and elevation_smoke are
  refrozen. Answered (the user, 2026-10-04): A Watery Cave (1124), which with its cave's footprint now stands in the
  gulf 2-3 cells west of the beach, "should be instance, together with the room 1n of or so, where the city of harlond
  now sits. Invisible instance, off the map." Map Editing does the hand data (FIX.70, MAPEDIT.1); nothing for Map soil
  to place.
  **The instance sea (Map soil, branch soil-isea, 2026-10-04; accepted by the user through the Coordinator):** the
  surround of an instance (InstanceSurround) gets a third kind besides rock and ground, the sea. It lies beside open
  WATER/SHALLOW rooms under the open sky, beyond a waterfront's water sides (readings_place.json `waterfront`) and beyond
  sides read as `sea_edge` (readings_sides.json `side_kinds`, read once FIX.69(a) lands). It is a flat sheet at
  `InstanceSurround.sea_level(catalogue, space, storey, overlay = null)`, runs out over the skirt, and its shore follows
  the surround's wandering line. GroundField.surface() answers kind "open" there. For every shore instance. Unseen: how
  it looks.
  **One sea level (Map soil, branch soil-sealevel, 2026-10-04):** sea_level() and its word rules live in SeaLevel
  (src/map/sea_level.gd, map layer; InstanceSurround forwards its old names), and FIX.73's decks in an instance
  (MapTerrain.waterfront_drop() with the overlay) lay their water at that level, never less than 0.6 under the deck, so
  deck water and surround sea meet. SeaLevel counts FIX.74's moored ships as fronts (Map Editing's rule, moved with it).
  The sea stops at a nested space's footprint as at a room: the Watery Cave's instance (FIX.70) has the sea beyond Near
  a Dock (104402) and none round its cave rooms (the Coordinator's decision).
  **Also beaches by other water (the user, 2026-10-04):** Small Beach (1770, Grey Havens) is a beach on the far shore of
  the Sparkling Pond (1716); its walls should give way to the same open shore edge as the coast.
  **(a) Built, landed 47206d2c (Map Analysis, 2026-10-04), with FIX.73:** `side_kinds` sea_edge
  (OverlaySchema) with `boundaries` none on 58 sides, from the readings' water beside a room, the room's words of the
  sea on a side, a room of the sea across (Tall Cliff 110681 over Roaring Surf), a waterfront's water side, and Small
  Beach 1770 south by the user's word; MapPresentation.boundary() keeps such a side open from either room. Map soil's
  InstanceSurround reads the same sides (soil-isea). Of Map soil's 13 hand-read shore rooms 10 have their sea side; 257
  (a bridge, its water a river), 110595 and 110563 (their water sides are ways into the gulf's rooms, open already) none.
  Open questions: (1) Rooms that only see the gulf from afar get no sea edge (Fields 377-382, "to the south you can see
  the Gulf of Lhun"; Worn Trail 248 has one, "not possible to reach"): right? (2) A cliff top over the sea (Bend in the
  Cliff Path 255, Path above the Cliffs 256, Tall Cliff 110681, High above the Gulf 110680) is now an open edge with no
  rock; its face down to the water waits for Y.10's cliff kind: fine until then?
  **The user, 2026-10-04:** (1) right, rooms that only see the sea from afar (Fields 377-382) stay without a sea edge;
  (2) "Yes, cliff face to the water". **Built on branch soil-crag (Map soil), unseen:** a sea edge whose room is a cliff
  top (its name says cliff, or a sentence names a cliff or sheer drop with the room above it) carries `cliff` true
  (7 sides: 255 N and W, 256 W, 110681 W, 110680 W, 110593 N, 7442 S); SeaCliffs builds a face
  of rock from the floor's edge down past the sea beside it (the water rooms across in the world, the frame's sea in an
  instance; at least 3 under the floor), ragged lip, jutting by fields, boulders at its foot, no shadow.
  **The user, 2026-10-04 (after the sea cliffs were built on soil-crag):** "Also, shore line like in 255 SHOULD have a
  wall to the west. there are rocks": a cliff top over the sea gets a rocky edge along its top (natural rocks, not a
  built wall) besides the face down to the water, not an open side (Map soil, soil-crag). **Built on soil-crag, unseen:** a rocky edge of natural boulders and broken rock along
  the cliff top (SeaCliffs.edge_rocks()), with gaps, on every sea_edge cliff side; the face below as before.
  **The user, 2026-10-04, later:** "Shoreline rule is a mistake and only exceptions should be treated differently":
  the sea edges inferred from words, readings' water rows and the sea across are dropped (108298, 1368, 1367 get their
  usual west side back). Only the hand list data/overlays/sea_sides_hand.json (rooms, sides, treatment open_sea or
  sea_cliff; extend it there) and the waterfronts' water sides (FIX.73, 38 sides, kept) are sea edges: open sea for
  104383-104392 and 110691, 110690, 110701, 110700, 110698, 110699, 110704, 110563 on their sides without an exit;
  sea_cliff for 255 N/W, 256 W, 110681 W, 110680 W, 110593 N, 7442 S (kept from the user's "cliff face to the water"
  and "255 SHOULD have a wall to the west. there are rocks"; drop them from the list if plain walls are wanted).
  Rooms off the list (e.g. 104378, 104402) keep their usual sides. **Built on soil-crag, unseen.**
  And: "the actual rooms with the sea like 104383, should have no rocks. If needed we can just list all rooms with this
  speacial treatment, the others just get walls as always": rooms of the sea are open water on their exitless sides;
  an explicit hand list of the special rooms (open sea / sea cliff) is fine; every other room keeps its usual walls.
  **Seen 2026-10-08 (branch havens, off screen), and the rim taken off.** The hand list is on main (all 18 rooms the
  user named, the six sea cliffs, 1770) and 108298, 1367 have their west hedge back (/home/aza/mume/captures-2026-10-08/havens/MAPEDIT5-108298-before.png,
  FIX69-1367-before.png). But the fault still showed: no rocks, yet every open_sea side of a room of the sea carried
  a straight rim of bank on the cell's line (MAPEDIT5-104386-before.png, MAPEDIT5-110690-before.png,
  MAPEDIT1-104383-before.png). Cause: MapPresentation.water_edges() counted only a room of water across a side, so
  the room drew its bank where the sea runs on with no room. Now, for a room of water, a sea_edge side with nobody
  across counts as water (the -after pictures: the rim is gone); tests/waterfront_smoke.gd. Left: FIX.112 (the room's
  water and the world's sea are two colours on that line).
  **Needs the next bake, exactly:** the gulf's rooms of the sea stand at their own baked land, not at one sea level:
  most at -0.60 (coast.carve), but The Gulf of Lhun 104383 (61,-75) -0.18, Amidst Rough Waters 104381 (62,-74) -0.03
  and 104382 (62,-75) +0.15, Gradually Deepening Waters 110684 (52,-86) -0.17, Shallow Gulf 110683 (52,-85) -0.21,
  Estuary 110685 (53,-87) and River Mouth 110714 (52,-87) -0.07, Roaring Surf 110694 (54,-84) -0.01, Above the Waving
  Fronds 110682 (53,-84) +0.03, Gulf of Lhun 110689 (52,-84) +0.05, and lower 104377-104380 (62,-70..-73) -0.66 to
  -0.75, Sheltered Bay 104401 (63,-73) -0.90. Between two of them the step is drawn as a thin face of soil, a straight
  brown line on the water (MAPEDIT6-110683-before.png, MAPEDIT5-110690-before.png). The bake's `coast.carve` should
  take every one of these cells to the sea's level, -0.60.
- **FIX.74 The White Ship at the Grey Havens is drawn as rooms, not a ship** (F M · U M · I M · C M) *the user,
  2026-10-04, screenshot at Grand Quay (#1655)*: "The rooms to the west of 1707 is actually a Ship. Make it an instance
  and replace by some middle age wooden ship. Possibly elven ship." The ship's rooms: midships Upon the White Ship
  (1708, "the great mainmast of white timber"), The Foredeck (1841), The Aftdeck (1840) and Below Decks (95615, down
  from the aftdeck), moored west of At the End of the Pier (1707). The same ship lands at Avallone in Valinor (1814,
  1842, 1843, 95624, south of the Lamplit Quays 1802): treat both alike. Make the four rooms one instance (a ship model
  at the pier, its decks the rooms) in data/overlays/spaces.json; draw it as a wooden sailing ship, white-timbered and
  elven where a piece allows. Owner: Map Editing (spaces, the Grey Havens). No ship model is in assets/.
  Open questions: may we download Quaternius' Pirate Kit (CC0, wooden sailing ships) or another ship pack you prefer?
  **Notes, 2026-10-04.** The Quaternius Pirate Kit is on branch pirate-kit (4396b914, res://assets/props/quaternius-pirate-kit/:
  Ship_Large 15.4 m three-master, Ship_Small boat, dock pieces). The user, after its previews: "pirate kit is so
  cartoonish, be careful using it": hull and masts at most, muted to the palette, flags and skulls hidden, no pirate
  characters, treasure, palms or bright props; checked in pictures with the user's go before it ships, and a better ship
  listed as wanted (A.1) if it still reads as a cartoon. Also a boat: Aboard a Large Fishing Boat (1725, Grey Havens,
  27,-82, south of the Fish Quay 1724; four masts in its words), and the city has many piers and quays (FIX.73).
  **Built, unseen, 2026-10-04** (ShipModel, `icon: ship`): the three moorings are instances (ship:hand:white-ship-havens,
  ship:hand:white-ship-valinor, ship:hand:fishing-boat; tools/place_by_hand/ships.json) drawn outside with the kit's
  hull, masts and sails only (flags, skulls, red trim and cannons cut out by their atlas colours), in plain colours:
  pale timber and white sails for the White Ship, weathered brown and canvas for the boat. Not to land before the look.
  Open questions: does the muted Ship_Large read as the elven White Ship, and Ship_Small as the fishing boat, in your
  pictures, or should a better ship be listed as wanted (A.1)? Avallone (patch:mume:6007578) is entered from the ship,
  so it now nests in the Havens' ship instance instead of the Havens: fine?
- **FIX.68 An archway the words say leads somewhere stands loose in the room instead of being the exit's doorway**
  (F H · U H · I M · C M) *the user, screenshot 2026-10-04, Bree's Entrance Hall (#120172, exits east with a door and
  west)*: the prop "Archway (worked)", read from "...a low archway, beaming warm light, leads to a bigger ...", stands
  free in the middle of the room. The user: "The archway literally states that it leads to a bigger room, so the
  archway is a DOORWAY ... This should be fixed across the map." An archway, gate, door or opening whose words say it
  leads somewhere (leads to/into, opens onto, through which) is the doorway of the exit it leads through, on that side
  (the exit whose room matches "a bigger room", or the only exit without a door), drawn as that side's opening, never a
  free prop. Fix both ways (the user): the prop rule (data/props/rules.json, the readings, docs/props.md "sided" kinds,
  3.10's "a gate or door that the words put on one side is not a sided kind") and the rooms' readings already shipped;
  count across the map how many such props stand loose. Owner: the prop rules sit with Map Analysis (Y.4, FIX.48) —
  agree with them before changing them.
  Also Back Yard (#1686, Grey Havens): its archway now stands on the south exit's line but with no wall round it
  (FIX.65 has the side's part).
- **FIX.67 Bree: the Westhill block two cells south, An Old Garden and its house squeezed into Westhill Way** (F H · U H ·
  I M · C S) *the user, screenshot 2026-10-04 at Westhill Way (#117674)*. Today Entrance to the Westhill (117667,
  241,-103) jumps south to Hill Road Passage (117666, 241,-106), with the two parts of the city apart. The user:
  - the user's two asks (garden and house as one miniature; the block two cells south): done as hand data below; history in docs/history/todo-done-2026-10.md
  **Done as hand data 2026-10-04** (tools/place_by_hand/bree.json): the 22 rooms of the block outside a space (Chazan's
  house follows its anchor) two cells south; Westhill Way (117674) in the north third of its cell (240,-105), the hand
  miniature nook:map:120170 (An Old Garden over A Cluttered House, a third each) in the two thirds south of it, door on
  the street's south side (by=hand, parent Bree's frame). `geo verify --area=Bree`: jumps 1 → 0; every exit of the block
  meets; no room overlaps another. The footprint is 10.66 units deep, not 10.667: at a third exactly, float error made
  its claim reach the Mayor's Office's cell south of it and halve that house. Unseen: no picture.
  - **FIX.67b Both ways: the rule that left the gap** (F M · U M · I M · C M): the towns pass's "large group off its way"
    (docs/tasks/town-placement/DESIGN.md, Appendix B, "a quarter, 30 rooms") moves a quarter whole only where it lands
    on free cells; Westhill would have landed on An Old Garden and A Cluttered House, so it was flagged and left, and
    the layout kept MMapper's cells (placed_by map) with the 3-cell jump. The code fix: before giving up, pack a short
    dead-end branch of side rooms that stands where the quarter would land (here 2 rooms off a street) into the street
    room's own cell (one room: a squeeze; more: a miniature), then move the quarter.
    **Built 2026-10-04 (rule only; found not accepted)**: the towns pass is the detection script in DESIGN.md
    Appendix D (no game code moves quarters, so the found tool sees no change; and it never moved a quarter, free
    landing or not). Its new step Q (`quarter_move()`, described in DESIGN.md section 1) moves a quarter by
    (E+dir)-P where every room lands free of rooms outside it, after packing the smallest dead-end branch (at most
    3 rooms off one CITY/ROAD room) for each taken landing into that street room's cell. Over adra.xml 3 of the 7
    quarters move: Westhill by (0,-2) with 120170 and 120171 packed into Westhill Way 117674 (as FIX.67's hand entry
    has it), Hummock Lane by (0,-1) with Elysian Sanctum's 3 rooms packed into Cobblestone Avenue 117712 (FIX.52's hand
    shift too), Dunland's tents (14429 → 14425, 36 rooms) by (0,-1), nothing packed, no hand entry yet. Still flagged:
    Arnor Park, Narrow Path, Ingrove, the Ruins.
  **The user's answers, 2026-10-04 (to the Coordinator):** Dunland's tents (36 rooms, 14429 -> 14425) move one cell south as hand data.
  **The user, 2026-10-04 (later):** the literal move, not Map Editing's two-cell Winding Track (83d0d49c, not landed):
  move the quarter one cell south (about 20 room lines in compact:mume:4220235) and re-seat Training Ground (14421) and
  the Ancient Monument trail (14428) so their exits meet.
  **Done 2026-10-04 (CHANGELOG)** as hand data (tools/place_by_hand/dunland_tents.json, 18 lines in the camp's frame):
  the quarter's rooms one cell south (the cave under 14417 and the inn's house follow their anchors); Trail before the
  Gates (14429) and Between the Gates (14423) stay; Training Ground (14421) and Rough Barracks (14422) stay in their
  cells under 14429; Trail through an Ancient Monument (14428) and the Stables (14420) half a cell north of the moved
  quarter's row (full size), the Grocer's Tent (14432, a dead end) squeezed into the north half of its cell. Every exit
  of 14429, 14428, 14421 meets; `geo verify --area=Dunland` jumps 31 -> 30, nothing new. Left as it was: the same
  one-cell jump on the west side, Track through the Tents (14415) south to Open Square (14416), which moves with the
  quarter. Unseen: no picture.
- **FIX.65 Fornost's west gate: a door standing alone with open gaps left and right** (F H · U H · I M · C S) *the user,
  screenshot 2026-10-04, The King's Road by the Palisade (#102568, 215,-6)*: its west exit leads out through the
  palisade to Gate in the Palisade (3902). The side is drawn as a door piece in the middle with nothing either side of
  it, so the town's edge is open there. A side with an exit must be closed apart from the opening itself: the
  palisade (or the town's wall) runs up to the gate on both sides. Look at how a door's side builds its wall pieces
  beside the opening (src/rooms/room_sides.gd build_segments/build_side, MapPresentation.boundary(), the "open across
  half the side" case for ways under the sky) and at the 2.1b moves round this room; count such sides headless.
  **Both ways** *the user, 2026-10-04*: the Fornost cases are general; fix the rule or drawing code that produces them
  and also move the actual rooms as hand data where that applies.
  **Same in Bree** *the user, screenshot 2026-10-04 at Westhill Way (#117677, 238,-102)*: along Westhill Way's north
  side the doors of the houses there stand as lone door pieces at the street's edge with open gaps beside them and no
  wall round them. So it is the general case of a side with a door: the wall must run up to the door on both sides.
  **And a doorless way with words for an opening** *the user, 2026-10-04, Back Yard (#1686, Grey Havens, only exit
  south: "a small yard ... left open by the surrounding houses ... A low archway leads out to the street to the
  south")*: the yard is drawn open on its south side, with the archway standing near the middle and no wall round
  it. Not the right case: a way the words give an archway (or gate, door) is a wall with that opening, even between two
  open town rooms; the "open across half the side" rule for ways under the sky must not apply when the words name an
  opening. The yard's other sides face houses (closed).
  - Open questions (readings-FIX65, 2026-10-04): (a) 102568's words ("a passage through the wooden wall which lies just
    west") now wall its west side with a passage, and Gate in the Palisade (3902) west is the gate's wall: two walls a
    cell apart. Keep both, or is 3902 itself the passage (then 102568 west stays open)? (b) A Small Obliterated House
    (9093, FIELD) "leaving a large breach in the wall" north is now a stone wall with a gap in a field ruin: right?
    (c) Lethorien's tree house (17805 north / 17221 south) "the opening in the north wall" is now a wall with an
    opening between the alcove and the living area: right, or should a tree house stay open?
  **The user, 2026-10-04, on the three doubtful hits (105464 west, 9093 north, 17805/17221):** keep them drawn per the
  description; their origin goes into FEAT.1's developer room panel.
- **FIX.66 A gap and a stray wall beside The King's Road by the Palisade where there is no exit** (F H · U H · I M · C S)
  *the user, same screenshot*: to the right (east) of the road the paving stops short, and a piece of wall stands by
  itself after an empty strip, though no exit leads that way. Probably from 2.1b's stretched and half-cell rooms
  (Arassuil's Way over 215,-5..-1, half-cell neighbours) leaving part of a cell unclaimed. Fix with the 2.1b redo
  (sections moved together, rooms using their whole cells, the user's rule); check headless that no strip of a cell
  in a town is left unclaimed between rooms.
  **Both ways** *the user, 2026-10-04*: the Fornost cases are general; fix the rule or drawing code that produces them
  and also move the actual rooms as hand data where that applies.
Hand data done 2026-10-04 with the 2.1b redo (d5fc76b5): the cell east of the King's Road by the Palisade is the Overgrown Garden and the Arcade of Shops; tools/town_strips.gd counts 0 partly covered cells (Fornost, Bree, Grey Havens); history in docs/history/todo-done-2026-10.md
  - **FIX.66b Both ways: the drawing side** (F M · U M · I M · C S): a room's side facing a part of a cell that no room
    or footprint claims gets a wall piece of its own (src/rooms/room_sides.gd), which stands alone where the neighbour
    beside it is shorter; such strips should not arise from hand squeezes now, but a code fix would draw a town room's
    side facing an unclaimed strip as the frame's ground (or close the strip with the neighbour's wall) and count them
    in map_report, so a layout that leaves one is caught without a picture.
- **FIX.64 A town's instance drawn from outside as a bare wall with a door** (F H · U M · I M · C S) *the user, screenshot
  2026-10-04, The King's Road (#3910, Fornost)*: east of the road, the instance "A Long Hallway" (patch:mume:1621419, 9
  rooms, a rule patch) shows only as a wall with a door, because the rule named its look after its entrance kind
  (`icon: door`). The user: it should read as a bulky building, a tower where it has many ways up and down. Write a
  hand `icon` per space in spaces.json (house, keep or tower by its storeys; the icon set is in MapLayout.ICONS), not a
  rule. Ten town spaces carry the door look today: In an Ancient Crypt, Burial Crypt, Overgrown Valley, The Circular
  Temple, A Modest Temple, Osse's Temple, Columbia's Condo, The Tube, A Long Hallway and one more (count with a script
  over found.json, icon door, anchor in a CITY or INDOORS room); crypts and valleys may rightly keep a door or take a
  cave or barrow look, so check each one's words.
  **Inside it, a jump too** *the user, 2026-10-04*: A Long Hallway's own rooms are joined by a jump; close it with a
  few squeezes (half cells, shifted rooms inside the space), by hand, not by stretching a room over the gap.
  **Both ways** *the user, 2026-10-04*: the Fornost cases are general; fix the rule or drawing code that produces them
  and also move the actual rooms as hand data where that applies.
Hand data done 2026-10-04 (tools/place_by_hand/fornost.json, town_icons.json: A Long Hallway a house, its jump closed, ten door-look spaces checked) and FIX.64b rule built 2026-10-04 (SpaceRules.building_icon(), 12 icon changes proposed; the user's answer below); history in docs/history/todo-done-2026-10.md
  - **FIX.64b Both ways: the rule's icon** (F M · U M · I M · C S): the displaced and house rules name a space's look
    after its entrance's kind (`icon: door`, "drawn as a door (its entrance)") when the rooms are a building; the code
    fix: a space of roofed rooms whose words say house, temple, hall, condo takes `house` (`tower` with three storeys
    or more), keeping `door` for a single doorway into the ground (crypts, barrows).
  **The user's answers, 2026-10-04 (to the Coordinator):** accept all 12 icon changes into found.json, "with a TODO to generate/find models for
    different cultures and ages (elven ruin, orcish new building etc)" (A.9).
  **Seen 2026-10-08 (branch walls, off screen at 3910):** A Long Hallway stands east of the King's Road as a small
  thatched house model, no longer a wall with a door; 16 rule spaces map-wide keep the door look.
- **FIX.62** done 2026-10-04: rooms round the Dense Grove of Trees (110643) drawn (plans stall fix, seen 2026-10-08); see docs/history/todo-done-2026-10.md
- **FIX.63 The Narrow Stone Bridge (110559) belongs outside the Grey Havens instance, over the river one cell east**
  (F H · U H · I M · C S) *the user, screenshot 2026-10-04*. It is drawn inside the instance ("In Cobblestone Street",
  Type Instance) as a paved square at the town's edge with no river under it; its exits are west to Cobblestone Street
  (110560) and east to Field above a River (110558). The user: it should stand outside the instance, across the river,
  one cell east. A hand entry: take it out of the instance (`remove` on patch:mume:10231973 or its sub-space) and
  place it as a bridge over the river between the street and the field; check headless that both exits meet.
Done 2026-10-08 (branch havens; tools/place_by_hand/lhun_village_bridge.json), seen off screen: the Narrow Stone Bridge stands over the river one cell east, river troughs no longer dip under the sea; history in docs/history/todo-done-2026-10.md
  Waits: found.json's refresh (3 entries: the instance's fit with eight rooms, the river found and placed under the
  bridge) and, at the next bake, bake-input's new river under a bridge.
- **FIX.60 Rebuild the dungeons of Tharbad as the Pandora map has them** (F H · U M · I M · C M) *the user, 2026-10-03*.
  The user's 2015 Pandora map lays the dungeons under Tharbad out properly; place them by it with the existing
  per-area recipe (docs/terrain-pandora-plan.md, "the same recipe rolled out area by area", steps 1-6: a `place`
  block, `tools/pandora_place.py --area=<name> --draft --out=tests/fixtures/pandora_<name>.json --check`, a smoke
  modelled on `tests/pandora_warrens_smoke.gd`, `tests/pandora_outside_rooms_smoke.gd -- --layer=<fixture>`). Its
  output is generated data in `data/overlays/pandora.json`, so it fits the user's "positions as data". Measure first
  against what the game draws today (step 3). Step 6's TODAY | PANDORA pictures render, so they need the user's OK.
  Done with the towns pass's Tharbad package (docs/tasks/town-placement/DESIGN.md), so Tharbad's streets (the
  skeleton) and its dungeons below agree; the dungeons' entrances stand under the rooms they open from (2.21).
  **Dry run, 2026-10-04 (branch fix60-tharbad), stopped at the open questions below.** The area `tharbad` is a draft in
  `tests/fixtures/pandora_areas_tharbad.json` (out of `data/world/pandora_areas.json`, where a draft must be listed in
  world.json's bake), matched into `tests/fixtures/pandora_match_tharbad.json`: 110 rooms (the sewers, the Tube, the red
  rooms and the Guild, the catacombs, the smugglers, the thieves' tunnels, the Assassins' halls), 98.2% high or medium,
  T1-T4 at high. `tools/pandora_match.py --area=tharbad --areas=tests/fixtures/pandora_areas_tharbad.json
  --pandora=/home/db/mume/pandora_map.xml --out=tests/fixtures/pandora_match_tharbad.json`, then `tools/pandora_place.py
  --area=tharbad --draft --areas=... --match=tests/fixtures/pandora_match_tharbad.json --out=tests/fixtures/pandora_tharbad.json
  --check`. The placer lays its entry over the keep of The Tube (keep:mume:6049569, all 110 rooms), the town
  `"layout": "named"`; the client then fits the dungeon under The Cellar ("fit under its anchor"): Entrance of the Sewer
  stands under The Cellar. Measured headless on those rooms (probe and logs: /home/db/mume/storage/
  worktree-probes-2026-10-04/fix60-tharbad): today 219 exit ends a step, 13 lines, 8 stairs to far storeys; Pandora 232,
  4 lines (Pandora's own, kept with reasons: Hidden Pit / Ascending Passage 5 cells apart, the Red Way's twisted east,
  the bridge's one-way drop), 4. Ways in and out, today vs Pandora, in town cells: Cellar to Sewer 15.8 vs 0.25; Illusionist
  to Corridor 15.3 vs 1.9; Muddy Cellar to the Long, Dark Corridor 20.0 vs 3.7; Dark and Damp Cave to Under the Tower
  3.2 vs 5.6; Catacombs to the Greyflood 9.4 vs 6.5. Not committed: the placement fixture and its smoke (no clean
  layout until the questions are answered). Step 6's pictures (TODAY | PANDORA, off screen) are owed.
  - Open questions: (1) Three rule spaces inside the dungeon (keep:mume:8041985 Hall of the Assassins, house:mume:7606722
    A Landing, house:mume:2856013 A Small Landing) are fitted by the client over Pandora's rooms (12 rooms in one place
    when held); rejected (probed in a layer) Pandora's places are drawn. Reject them in spaces.json (Map Editing), or give
    the placer a `place.rejects`? (2) Map Editing's stack of A Dark and Smelly Pool (stack:mume:8541907, the user's of
    2026-10-03: its three caves storey under storey in the pool's cell) stands where Pandora puts the thieves' tunnels
    (Deep Shaft, Dead-end Tunnel, A Dark Niche: 7 rooms in one place). Pandora draws the caves under the pool too, but
    half a cell aside and toward the tunnels: take Pandora's (reject the stack) or keep the stack and move the tunnels?
    (3) Only the Cellar's way down stands under its room; Pandora's dungeon is wider than the town's streets, so the other
    ways stand 2 to 6 cells off: accept them as crossings, or cut the dungeon into parts each under its own way in? (4) With
    the area the town's instance is drawn one cell further east and at 0.0333 for 0.0357 (all 118 of its other rooms move
    together; the same cells in its frame): pandora_outside_rooms_smoke fails until the placer can say `keeps` and
    `leaves` for one space (they overwrite each other today) and the shift is found. (5) /home/db/mume/pandora_map.xml
    (sha1 13b29d9f, 22,228 rooms) is not the file the shipped match was made from (8ce36dc8, 23,812): landing needs that
    file, or every area matched again against this one.
  **The user's answers, 2026-10-04 (to the Coordinator):** (1) drop the three rule places (keep:mume:8041985, house:mume:7606722,
  house:mume:2856013): Pandora wins; (2) Pandora's caves win over the A Dark and Smelly Pool stack; (3) "Keep oneways
  as they are (long jump without arrow, may be with a text like in moria) other entrances - keep them as is now, i'll
  take a look"; (4) the 2015 Pandora file is /home/db/mume/pandora_mume.xml (sha1 8ce36dc8, 23,812 rooms, with the
  secret doors' names): match Tharbad against it.
  **Placed 2026-10-05 (branch fix60-pandora; not landed, headless only).** The area `tharbad` is no draft in
  data/world/pandora_areas.json, matched against pandora_mume.xml into data/world/pandora_match.json (114 rooms with the
  pool and its three caves, 98.2% high or medium, T1-T4 high) and placed into data/overlays/pandora.json (97 by Pandora,
  17 derived, storeys -1..3); the dry run's two fixtures are gone. (1) the three rule places are turned down by the
  placer's new `place.rejects` (in the Pandora layer, so they go with the area's section); (2) Map Editing's stack of the
  pool is withdrawn from tools/place_by_hand/tharbad.json and spaces.json; (3) the four lines kept with their reasons,
  the other ways in stay crossings. (4b) the town's shift: "layout": "named" counted every room the town names, also
  those its own inn, towers, houses, Inner Yard and Warehouse hold, which widened its box two cells west and one south
  (1/30 for 1/28, a cell east); with the area's space inside the town, the placer now writes `taken_by` (`leaves`
  {"space", "inside": true}) and the town counts only the rooms that space took (LayoutPlacement.counted_rooms()); a
  space both left and kept gets both fields. Measured over the 114 rooms, main vs the branch: 207 exit ends a step or a
  stair vs 235 of 248; 15 drawn as a line vs 4 (kept); 8 stairs to a far storey vs 4. Ways in or out, town cells apart,
  without the area vs with: Cellar to Sewer 15.3 vs 0.3, Muddy Cellar to the Long, Dark Corridor 20.0 vs 3.7,
  Illusionist's House to The Corridor 15.0 vs 2.4, Dark and Damp Cave to Under the Tower 3.2 vs 5.6, Catacombs to the
  Greyflood 9.4 vs 6.5. tests/pandora_tharbad_smoke.gd (map tier). Step 6's TODAY | PANDORA pictures are owed (they
  render: the user's OK first).
  **The user, 2026-10-05:** step 6's TODAY | PANDORA pictures "may be later"; A Storage Cave (11668) half a storey up by
  Pandora's z is left as placed until then.
- **FIX.59 Armazac's house and the Crystal Chamber, Grey Havens (Forlond)** (F H · U H · I M · C S) *the user,
  2026-10-03*:
Done 2026-10-03 (P1, 'The Grey Havens placed by hand'): the Laboratory at 21,-76, Armazac's Home and the Pipeweed Lounge in 21,-77, the Crystal Chamber over the study (stack:map:1765); history in docs/history/todo-done-2026-10.md
  - **The Crystal Chamber (17836) straight over or under A Book Lined Study (1765, 21,-80)**, not beside it at 20,-80.
    The user said "right below its parent"; the map has it as 1765's way **up** (17836 down to 1765), so place it
    by the way, over the study, unless the room's words say it lies below; confirm in the batch. Part of FIX.52.
    **Decided by the user** (via the coordinator, 2026-10-03): on top of the study, one storey up, directly over it
    inside the study's own cell (21,-80), as its second floor; the study's words ("A large spiral stairway leads to
    the second floor") and the chamber's (a view over the ocean west and the towers east) agree. "Right below its
    parent" meant attached to the study, not beside it. A hand entry (the 1768 recipe: a house miniature of both).
    **Not right yet (2026-10-04, off-screen capture):** the study and the chamber are drawn in the bridge's cell
    (A Small Bridged Stream, 1764), not in the study's own cell south of it. Cause, from a headless probe: the rules
    make the foyer, the bridge and the study one house (`house:1764`, a miniature), and the hand stack `stack:1765`,
    anchored on the bridge, nests inside that house, so "footprint own" cannot apply (by=hand, parent house:1764).
    Open questions: the user will walk it and say how the building should be laid out (2026-10-04).
  **Done 2026-10-03 (P1, commit body "The Grey Havens placed by hand")**: the Laboratory at 21,-76, Armazac's Home the
  north half and the Pipeweed Lounge the south half of 21,-77 (hand positions and sizes); the Crystal Chamber over the
  study (stack:map:1765), as the user decided: chamber storey 1 of the study's house in place. Checked headless; the picture is unverified.
  Seen 2026-10-08 off screen (/home/aza/mume/captures-2026-10-08/havens/FIX59-1765-before.png): the study in its own cell 21,-80 with its door north and a spiral stair (the 2026-10-04 note of it standing in the bridge's cell no longer holds: stack:1765 stands at 21,-80); at Armazac's Entrance a crate prop stands on the character, FIX.94; tests/havens_block_smoke.gd holds the places.
- **FIX.58 The Grey Havens' other side (Forlond): the same fixes** (F H · U H · I M · C S-M) *the user, 2026-10-03*:
Done 2026-10-03 (P1) and seen 2026-10-08: Fishing Yard, Stable Yard and Stables squeezed into 26,-80; Gildor's roofed; the Fishnet Reception found as house:mume:11548067 and copied; history in docs/history/todo-done-2026-10.md
  - **The Lighthouse (1733, 23,-84) as the same lighthouse tower as Harlond's (1648, FIX.57), closed by walls**, its
    Top of Lighthouse (1781, drawn beside it at 24,-84) on top of it (FIX.52), reached from the Windblown Jetty (1732).
  - **The Fishnet Reception (1768) is good, the user says: the model for every up and down in the city.** It is up
    from the Fishnet Inn (119497, 26,-76), though MMapper has it at 26,-72; no hand entry names it (only the
    `displaced` patch in `data/overlays/found.json`), so find which rule draws it in place and how (stacked over the
    inn, a storey up, roofed) and make FIX.52's moves give the same result for the others.
- **FIX.57 Every town closed in by walls; the Grey Havens lighthouse (1648) open on two sides** (F M · U H · I H · C M)
  *the user, screenshot 2026-10-03: "I think we should make all city covered by walls, somehow"*. Inside the
  Lighthouse (1648, 35,-88), north of the Light Jetty (1647), draws as an open paved yard with no wall on its west
  and north, running out onto bare land; the lighthouse tower stands beside it as a model. Its words: walls of solid
  stone, a spiral staircase up, a trapdoor down (1705 up, 1706 down: over and under it, FIX.52). Two parts:
Built 2026-10-03..08 (branch walls): 1648 a stone room, both lighthouses towers, every town side with no way out closed, Bree's towering hedge and the gates' leaves hung; history in docs/history/todo-done-2026-10.md
  - **Every town's outer edge closed**: a side of a town room (CITY, or a building of a town) that faces no room, or
    faces land outside the town, gets a closing piece: the city wall where the town has one (the Grey Havens' rampart,
    Fornost, Bree's hedge and gate), else a house back, a fence or a low wall; a gate or an opening only where an exit
    leads out. Count headless first, per town, the open outer sides; then build it from one closed outline per town
    (the union of its rooms) rather than per side, so it reads as a wall round the town and not a fence per cell.
  Read with FIX.54 (the sides between rooms), FIX.41 (Fornost) and FIX.38.
  **Every town's outer edge, done 2026-10-04** (headless, the look unseen): counted per town over 38 clusters of
  town rooms (tests/town_edges.gd, every room built in the window): 25 sides with no way out stood open, all a town
  room facing nobody, none between two town rooms or towards a room not of the town (Fornost 6, Tharbad 6, the Grey
  Havens 4, Valinor's boards 2, the settlement of 9548 2, Hobbiton 2, Rivendell 1, Bree 1, the village of 13228 1).
  Cause: RoomDoors.open_to_footprint() opened a street's side where it faced the part of a house's miniature footprint
  no room of it covers. A town's room now keeps its closing piece there; 0 left, asserted in town_sides_smoke. The
  piece is the town's "stone" wall (dressed stone, as every other closed town side); a fence or low wall as a kind of
  its own, and the per-town single outline wall (the union of the town's rooms, the town wall where it has one) are
  still to design.
  Open questions:
  - Where a town has no wall of its own, should its outer edge be a fence or low wall rather than the dressed stone
    wall it gets now, and the one outline round the town built before per-side pieces?
  **Decided by the user (2026-10-04, via the coordinator): "By the town's words".** Towns whose rooms name a wall,
  palisade or rampart get a continuous outline wall; the others close with house backs plus fences or low walls in the
  gaps, the fences using Y.10's natural fence kind once Map soil has it. Map Editing's queue, after FIX.64-67, the 2.1b
  redo, FIX.65 and FIX.69(a).
  **Seen 2026-10-08 (branch walls):** both lighthouses stand as tower models on their jetties
  (captures-2026-10-08/13-lighthouse-*), and inside, 1648 is a stone room walled on four sides. Every town side with
  no way out is closed (town_sides_smoke: 0 open of 37 towns), and where streets line a town's edge the pieces read
  as one wall (the Grey Havens' east side, 14-wallkit-elven-d; Fornost). Not built: the choice of piece by the
  town's words (a fence or low wall where the town names no wall); question in U.
  **Bree's edge, 2026-10-08 (the user, asked whether to build it as the text has it: "If it's not too complicated,
  do it"; branch walls).** A statement a rule reads: an area's `town_edge` (data/overlays/regions.json, Bree:
  "hedge"; OverlaySchema.FIELDS, MapOverlay.town_edge()). MapPresentation.local_boundary(): a street's side with no
  way out that looks out of the town (outer_side(): nobody across, or rooms of another area that are no town's) is
  the stated kind instead of the town's wall; it stays a hedge on raised ground (boundary()). Bree: 20 street sides
  were dressed stone, now a hedge; 7 outer sides with a door keep their wall; towards a house, a street or a green of
  Bree's own area (Slow Creek, the ponds) nothing changes. The gates needed no entry: the West Gate (117094) is
  timber by its reading already (a wall of boards with a doorway), the East Gate (120219) dressed stone. Held in
  town_sides_smoke (town_edge_checks()). Pictures: captures-2026-10-08/walls/BREE-EDGE-*.
  Not built, and why: (1) the dike: a ditch outside the hedge is a matter of the land, which wants a bake; no strip
  was faked on a cell line. (2) the gates' leaves: both hang the kit's wooden leaf; a wide double wooden gate for the
  west and an iron-barred gate for the east are models to make (no metal leaf exists; a door's leaf has no hand
  statement either). (3) the timber wall "bending out into the hedge" and the stone wall "far both north and south"
  beside the gates: the rooms beside both gates are a house and a green with a way through, so there is no closed
  side to state; (4) a long side of a hand-sized room is judged whole (local_boundary() has no `across`). (5) the
  timber wall models (origin/models) are not on main: the boards are WallPieces' built ones. The hedge is the
  country's hedge band, lower than "towering". Later, not now: Ingrove's "impenetrable wall of live wood and
  thorns", Wulfston's earthworks with stakes: the same field with another kind.
- **FIX.56** done 2026-10-03: Inner Room (1702) squeezed into the Spicy Swordfish House's cell, seen 2026-10-08; see docs/history/todo-done-2026-10.md
- **FIX.55** done 2026-10-03: Guard's Mess Hall and Quarters in the cell south of Main Road, seen 2026-10-08; see docs/history/todo-done-2026-10.md
- **FIX.54 A side with no exit left open onto the next room: the Small Library (1697) has no west wall** (F H · U H ·
  I H · C M) *the user, 2026-10-03: "a repeated issue all over the map"; they ask whether to make the room smaller*.
  1697 (44,-85) has one exit, east to 1637, and its words say "The only exit is to the east"; west of it is Starlight
  Square (1679, 43,-85), with no way between them, yet that side is drawn open. Likely cause, not yet confirmed: both
  rooms are CITY with no sun flag, so both count as open air (FIX.50), and the side between two open town rooms is left
  without a wall, as if they were one stretch of street. Fix it in general, not here alone:
  - first count headless, over the whole map, the sides with no exit that face a drawn neighbour and get no wall, by
    the kind of the two rooms (indoor/indoor, indoor/open, open/open) and by area;
  - a side with no exit always gets a closing piece: a wall for an indoor room, a house front, fence or low wall
    between two open town rooms; open only where both rooms are open land with no town between them;
  - shrinking the room's rectangle (the user's idea) where its neighbour needs the space, leaving a strip for the
    wall, is the fallback where the two rooms overlap.
  Once A1 is fed in (FIX.50) the library becomes a roofed room and gets its walls that way; this item is for what
  stays open. Read with FIX.38 (Fornost's empty side, a Discovery-mode cause) and 1.19.
  **Fixed 2026-10-03** (P3; headless, not seen on screen). The cause was not the sky: both rooms close the side as
  stone, but Starlight Square's way east leads to 1636, two cells off, past the library, and that stray way opened
  the side from the square's copy (MapPresentation.boundary() let any own exit override the neighbour's wall). The
  window shows one copy of a shared side, the lower id's (MapWindow.update_owners()), so the square's open copy won.
  Now `MapPresentation.stray_way()`: a way with no door that leads to none of the rooms across, with neither room
  leading into the other and one of them a town's or a building's, does not open the side; both copies are the
  closed side. Counted over town sides between rooms with no way into each other (2,301 on adra.xml): 39 shown
  open before (1608|1638, 1679|1697, Fornost's 3926|108515, Rivendell, the catacombs...), 0 after; 12 sides with a
  way nobody mapped are left open on purpose. Doors leading elsewhere keep their doorway. tests/town_sides_smoke.gd.
- **FIX.53 The Grey Havens' Elven Village (1699) as one miniature** (F H · U H · I M · C S) *the user, 2026-10-03:
  a miniature in the Grey Havens or an instance, a miniature preferred*. It is entered west from Small Cobblestone
  Street (1616, at 45,-83), yet MMapper draws it at 41,-78, away from the street, and its rooms carry no area. The
  village is 11 rooms on a 4×4 patch (x 39-42, y -80..-77): 1699 Elven Village, 1698 Vegetable Garden, 108327
  Shaodan's Garden Cottage, 108329 An Old Statue, 108330 Faiozf's Enclave, 108331 Small but Elegant Home, 108332
  Hvezdicka's Hideout (up from the statue: over it, FIX.52), 119421 Kang's Cottage and Archery Range, 119422 Run-down
  Dwelling, 119844 Overgrown Herb Garden, 119845 Cugel's Workshop. Make it one miniature (a village is one miniature,
  with at most one nested space) on the west side of 1616, its way in at 1699's east edge facing the street, scaled
  to fit; a hand entry in the shipped layers (`data/overlays/spaces.json`, `tools/spaces.gd --shipped`) that wins over
  the Grey Havens' `displaced` patch in `found.json`. Falls back to an instance only if no scale fits beside the
  street. Check headless that 1616 west joins 1699 and every inner way still joins.
  **Done 2026-10-03 (P1)**: village:mume:8358962, all 11 rooms, in the one free cell west of 1616 at 0.25 (the
  smallest a miniature may be); the Hideout over the statue; the rules' two house spaces in it rejected. The Elven
  Village room is two cells wide in the village's own frame so that it is the miniature's east edge, where 1616 meets
  it. All joins checked headless. Open question: 0.25 makes its rooms 4 units across; a larger area would need cells
  the street's neighbours hold.
  **Closed 2026-10-08:** the user, "Keep it small". Seen off screen (/home/aza/mume/captures-2026-10-08/havens/FIX53-1616-before.png: small roofed
  houses west of the street).
- **FIX.52 Rooms up in a town stand beside their room instead of over it** (F H · U H · I M · C M) *the user,
  2026-10-03*. In the Grey Havens every room reached by a way up must sit directly above the room it rises from; now
  MMapper has them one cell or more off to the side, all at z 0, so they land around the city. The user: apply it to
  the cities in general, **once, by moving the rooms** (a one-off batch written as hand entries in the shipped overlay
  layers with their evidence, as for FIX.49), **not as a rule in the code**. Counted from adra.xml (both rooms CITY or
  INDOORS, the upper room off the lower one's column): the Grey Havens 9 (1608→1709 Observation Post, 1611→1710
  Atop the City Wall, 1642→1703 Watchtower, 1672→1675 Seagull Reception, 1736→17876 Magicians' Meeting Room,
  1748→1749 Map Room, 1773→17877 Acolytes' Sanctuary, 119497→1768 Fishnet Reception, 110542→110608 Platform in a
  Treetop; plus 101441 over the Dusty Hall, FIX.49); 438 across the map (149 with no area, Moria 28, Old East Road 27,
  Road to Tharbad 25, Tharbad 19, Fornost 15, Rivendell 12, the Shire 10...). Limit the batch to real towns (the
  town names, CITY areas), and skip rooms already placed by a hand entry or a miniature. Move the upper room (and
  whatever hangs only off it, a further storey up or a room beside it on the wall) to the lower one's x,y one storey
  up; where two upper rooms would share one column, or the upper room is a wall walk running along several cells
  (Atop the City Wall), report them for a hand decision instead. Check headless that the ways still join and the
  minimap (MMapper's grid) is untouched. Read with 2.8 (stacked towers) and FIX.39.
  **Ways down too**, *the user, 2026-10-03, "again"*: rooms up **and down** must stand literally over and under their
  room, not beside it. Example: A Large Foyer (1649, 37,-90) has A Cluttered Observatory (1704) up, drawn east at
  38,-90, and A Vaulted Chamber of Stone (17870) down, drawn west at 36,-90; all three carry no area, so the count
  above (by area) missed them. Ways down between town rooms off the column: 453 across the map, beside the 438 up.
Grey Havens batch done 2026-10-03 (P1; 13 hand stack miniatures) and the other towns 2026-10-04 (tools/place_by_hand specs); history in docs/history/todo-done-2026-10.md
  Not moved: the Aftdecks (already over their Below Decks in their ships' miniatures); Valinor's 1803→1804 and
  1806→1807 (stacked by Valinor's own layout); **open question**: 115631→115632, Tol Eressea Wharf Reception, whose
  column over the inn is taken by the Court of Chimes (1806) on Valinor's upper storey.
  - Open questions: (1) Street and passage rooms with a room over or under them were left alone, as told: Rivendell's
    Stairway (8050) under the Observatory, the Place surrounded by White Statues (105081) under Asclepius' Refuge, the
    Blue Mountains' halls (Felak-Azan 14 over Fenuln's Hall, Dum Khazdul 51 under the Ironworks, Barazinbar 72,
    Zirakzigil 119449, Durin's Hall 102655 over its stairwell group), Valinor's Great Square (1834) under Mindon
    Eldalieva and the Court of Chimes (1806) under the Great Tower: may a wall walk or a hall's upper room be lifted
    over the street (as Lorien's wall over the Path by the Gates now is, 21957's stack), or should these get a hand
    design? (2) The Great Library (8053) is the entrance of the Last Homely House's keep, so its Istari Council Room
    (103727) is still on the keep's storey 1; stacking it dissolved the keep. (3) Tied to rule spaces across frames,
    not moved: Rivendell's Patio (8062) and Naril's rooms, the Hunter's Guild (115621) inside the Courtyard house, the
    River House, the terrace group off the Courtyard (8014), the path over the Bruinen (111190); Tharbad's
    Illusionist's House (11493), inside the rooftops' tower that holds the Old Tower Street; Dwaling's village square
    (its compact miniature keeps MMapper's jump north of the Fish Market: a hand layout of the compact?); Bree's
    Westhill (30 rooms, two of them would land on Hill Road) and the Seer's Lodging (its house is the instance
    instance_cache_smoke and reach_preload_smoke test with). (4) Outside the towns: the Ruined Inn's loft (118617,
    its only neighbour is outside its instance), the Hall of the Assassins' nook (11639, inside a rule keep with a
    fallback), the wagon under the Confined Clearing (115109, a four-way forest room), and the Silent Tunnel's Hidden
    Room and Moria's Cistern (9464, 37480: their pandora hand positions would go stale) were left. (5) Dense Bushes
    behind a House is now over the Sand Pit, but its way back is west, which no longer meets.
  **Counted 2026-10-08 (branch walls, the layout as loaded):** 62 ways up or down between two rooms of one town still
  end off the column: Tharbad 19, Rivendell 14, the Blue Mountains' halls 11, the Shapers' Board (Valinor) 9, and 9 in
  six small places; the Grey Havens, Forlond, Bree and Fornost (1) are clean. They are the cases the open questions
  above list (street and hall rooms, the keep, rule spaces across frames); nothing to do without the answers.
- **FIX.51 Rampart Road (1608, Grey Havens) is lit dim as if indoors** (F H · U H · I M · C S) *the user, 2026-10-03*.
  Most likely cause, from reading (not yet confirmed by a run): its words say "A ladder with stone steps has been carved
  out of the city wall", and `under_rock_words` (`src/map/rule_settings.gd:216`) matches "carved out of" anywhere in
  the text, so `SkyRule.under_rock()` puts the open street under rock. The phrase describes a feature in the room, not
  the room itself. Fix the rule rather than the room: do not take "carved out of/from/into" (and likely "hewn") as rock
  when what is carved is a stair, ladder, steps, niche or seat, or when the room is a street with a sun-reaching
  terrain; a CITY room whose name is a road or street stays open. Confirm headless with SkyRule on 1608 first, then
  count which rooms leave rock with the change and check that real carved halls (Moria, the Blue Mountains) keep it.
  **Open: covered by Y.3 (Map Analysis).** Confirmed headless on 2026-10-03 (P3): SkyRule put 1608 under rock through
  "carved out of" in `under_rock_words`. P3 tried a narrower carved pattern and dropped it in favour of Y.3. The
  pattern ignored "carved" when a stair, ladder, niche, seat, statue or the like came before it in its sentence. It
  changed 19 CITY/INDOORS rooms, none in Moria or the Blue Mountains: 11 to the open sky, 8 from rock to a roof.
  **Closed 2026-10-08:** fixed by Y.3 (a75ea6c5, "the rock words stop firing on surface towns"): RoomSky gives 1608
  the open sky, and it is drawn in daylight (/home/aza/mume/captures-2026-10-08/havens/FIX78-1608-before.png, off screen).
- **FIX.50 The Grey Havens' buildings drawn wide open, no walls, no roof (the Bakery, 1638, and most others)** (F H · U H · I M · C S) *the user,
  2026-10-03*. The cause: it is CITY terrain with no sun flag at all, and `SkyRule.indoor()` (`src/map/sky_rule.gd:199`)
  roofs a CITY room only when MMapper says NO_SUNDEATH, so it falls to the open sky. Yet it is plainly a building: its
  words speak of a counter and the biggest bakery in Harlond, and it has the FOOD_SHOP mob flag. This is the
  proofreading's accepted class A1 (CITY rooms with no sun flag, shops, offices, bedrooms, become roofed rooms; 597
  rooms, docs/proofreading/review.md), not fed in yet (docs/tasks/heavy-work/TASK.md tasks 0-2; FIX.41 waits on the
  same). Feed A1 in for every city, the Grey Havens included, rather than a hand entry for 1638; as a cheap first step,
  treat a CITY room with a shop or guild mob flag and no sun flag as indoors unless its words say open air (A3 stays
  open). Count headless how many rooms change and which cities, then look at 1638's neighbours along Small
  Cobblestone Street (with FIX.49's Dusty Hall next door).
  **The user again, 2026-10-03: "most rooms lack roofs".** In the Grey Havens 112 of its 113 CITY rooms have no sun
  flag (one is NO_SUNDEATH), so every building there draws open; the Bakery is one of many. Do this before the
  placement fixes FIX.49-56, which all need the buildings roofed to read right. Streets, squares, gardens and the
  rampart road stay open; the A1 list (or, failing it, the words: shop, hall, house, inn, library, room, chamber,
  guild, temple, a counter, a bed) says which rooms are buildings.
  **Done 2026-10-03** (P2 town roofs): 245 rooms written as hand entries `environment: "interior"` in
  data/overlays/readings.json (tools/town_roofs.py; notes tagged "A1" for the 241 of the proofreading's class A1, all
  of A1 but the 158 rooms read under rock, and "town words" for 4 more), the Grey Havens 57 (1638, 1697, 1741, 1648
  among them; tests/room_sky_smoke.gd). Unverified by a picture. **Open question for the user:** six A1 rooms are
  roofed as A1 says but may want a roof without walls, or are a way through a wall: 1764 A Small Bridged Stream,
  101442 An Ivy Covered Portico, 3855 Under the Wall, between the Gates, 3874 Jester's Corner, 104156 At the Last
  Pavilion, 111190 On a Balcony over the Bruinen. The Blue Mountains, Ost-in-Edhil and other halls under rock (A4/A5)
  get no line here.
  **Post Office (1751, Forlond), the user 2026-10-04:** "doesn't have a roof, it should ... may be not, it's a tower
  without a roof, right?" From its words it is an ordinary building (a post office, letters piled everywhere), so it
  gets a roof; the room up from it, On Top of the City Wall (1750), is a small open stone platform about ten feet square
  on top of the city wall, so that one stays open, on the wall, not as a roofless tower over the office.
  **Checked 2026-10-08 (branch walls, headless over 37 towns, 2,011 town rooms; pictures in
  /home/aza/mume/captures-2026-10-08/walls/):** of 740 roofed town rooms 519 wear a lid; in the Grey Havens every one
  does (Harlond 55 of 55, Forlond 22 of 24: the Book Lined Study 1765 and the Crystal Chamber 17836 have no way out
  under the open sky). Left open with a building's name, CITY with open sky, 27 map-wide; in the Havens the Warriors'
  Guild (1635), the Fishermen's Supply Shop (1730) and the Lighthouse Pub (1706, under the lighthouse): hand entries
  `environment: interior` as the A1 rooms got (the Havens' place worker). The 221 roofed rooms with no lid are by
  MapBuildings' own rule: 118 in groups over `house_max_rooms` (Rivendell's Last Homely House 43, the Black Square's
  fortress 46, Tharbad 20, Fornost's Long Hallway 9), 103 in groups with no way out under the open sky (question in U).
- **FIX.49** done 2026-10-03, redone 2026-10-04, seen 2026-10-08: Dusty Hall, Guard Post and Bakery share one cell (46,-85); see docs/history/todo-done-2026-10.md
- **FIX.47 Bare square openings and stairless wedges for the ways up and down** (F H · U H · I M · C M) *the user,
  screenshot 2026-10-03, Felak-Azan #119445 (Dwarven Hall, Moria)*. The way down is a flat square hole with a frame
  in the floor, and the way up a plain grey triangular wedge leaning on the wall, with no steps on it: "rather ugly".
  Indoors (and in carved halls above all) a way up or down should read as a real stair: steps going up along the
  wall or into a stairwell, steps going down into the floor's opening, with a rail or edge stone, in the place's own
  material (dwarven stone here). Look at `room_ways.gd`, `data/props/ways.json` and the stairwell pieces (3.4, 2.8,
  FIX.39); give the stair kind real steps first, then decide the opening's look for ladder, hatch and shaft. Judge
  from files and headless counts; seeing it is *screen*, ask first.
  **Done 2026-10-04 (branch worktree-agent-a387fd3ad8cfb4dec), look unseen:** Felak-Azan's up is kind `slope` (read
  from the room above's "downward-sloping tunnel"), its down kind `hole` ("a natural opening in the rock"), both
  material `stone` (a built place). Map-wide (adra.xml, .probe/fix47_ways.gd) the bare ones in built places were 26
  slopes up and 29 down drawn as a grey ramp, and 120 holes down drawn as a lined pit with holds; flights down
  (420) had steps but no edge. Now (RoomWaysBuilder.hewn()) a slope in stone is built as a stone flight, a hole
  down in stone gets a narrow winding stair cut round its sides under its lip of stones, and every flight down
  (stairs, hewn slope) a kerb along its opening inside the cut, a wooden flight a rail too; recount 0
  (.probe/fix47_recount.gd). stairs_smoke.gd asserts it (stepped_checks()). Ladder, trapdoor, rope and slopes or
  holes in natural rock unchanged.
  Open questions: should a hole *up* in a built place (106, a rock face with holds) also get steps? Should the
  winding stair's opening get an edge too? Should worked tunnels (TUNNEL + CITY masonry, material `rock`, 188 up /
  193 down ramps) get steps, or stay ramps? Felak-Azan's "slope" up was read from a sentence about a tunnel to the
  south; a hand `ways` entry may suit it better (not written: overlay not touched).
  **Answers (the user, 2026-10-04, via the coordinator), all yes:** (1) holes up in built places (106) get cut steps
  instead of a climb with holds; (2) the winding stair's opening gets a kerb like the straight flights; (3) worked tunnels
  (TUNNEL + CITY masonry, 188 up / 193 down) get steps instead of smooth ramps; (4) Felak-Azan's way up as a hand `ways`
  entry instead of the word reading. Map Editing's queue: one code branch for 1-3, plus the hand entry.
  **Done 2026-10-04 (branch fix47-leftovers, look unseen):** (1) a hole up in a built place is a flight of stone
  steps up the wall (RoomWaysBuilder.hewn(); 106 map-wide); (2) the winding stair in a hole down gets the flights'
  kerb (stair_edge(); 120 holes); (3) slopes in worked tunnels are steps: a slope between a tunnel and a built room
  is stone (RoomWays.material_for(); 5 up, 5 down map-wide) and a slope in rock lined in worked masonry is cut as
  steps (8 more). The 188 up / 193 down above match neither reading: all TUNNEL/CAVERN slopes in rock are 359 up and
  351 down, natural masonry nearly all; the rest stay ramps until it is said which those are. (4) Felak-Azan
  (fp:3e71c06376d6) has `ways: {up: stairs}` by hand in data/overlays/spaces.json.
  **Which tunnels are worked (the user, 2026-10-04):** "by the words and by the zone - in cities or buildings etc,
  stairs." **Done (fix47-worked, landed 3888e726):** RoomWays.worked() makes a slope stone steps when either end's name or
  description says steps, stairs, carved or cut, or either end is CITY or INDOORS or stands in a house, compact, keep,
  village, quarter, stack or tower space; natural tunnels and caves keep ramps. This replaces both readings above.
  Map-wide 87 up / 88 down are steps, 406 / 413 stay ramps. Watch: "cut" makes about 30 outdoor slopes each way steps;
  drop it from RoomWays.WORKED_WORDS if that reads wrong.
  **Seen 2026-10-08 (branch walls, off screen at 119445):** the way there is a flat dark slab against the north-east
  corner; its look (the way stairs' rock, src/rooms/way_openings.gd) is worker "looks"'s today, not touched.
  **Seen again on the looks branch (1d5a8d5f, off screen; captures-2026-10-08/walls/FIX47-*):** through the eyes the
  way up is a real flight of steps to the ceiling's opening, its side one plain brown face with no courses beside
  dressed ashlar; from the map camera it is still a flat dark slab against the wall, darker than the walls, and no
  steps read from above. So the slab still reads wrong where the user looks from: lighter treads, or the wall's
  stone on its side, are the looks worker's to try.
  **The light, looked at 2026-10-08 (branch walls; diagnosis and a trial, nothing changed):** under rock the room's own
  lamp has no energy (MapRoomView.LAMPS, UNDERGROUND 0.0), so the only light is the carried lantern, an omni 2.0 over
  the character (MapLighting.carry()), and its spot straight down from the same height. The flight stands about 5
  units off and rises to 4.5: a tread looks up, the light reaches it at a grazing angle on the lowest steps and from
  below on every step over 2.0, so the treads' tops get next to nothing, while the walls face the lantern and are
  lit; the map's camera sees only the treads' tops. The stair's mesh is sound (96 of 576 normals look up, the walls'
  layer, the palette shader with the hall's tint 0.69/0.67/0.60 at saturation 0.2 on white vertex colours; the walls
  are tint 1.0, saturation 1.0). Trials, off screen: the spot hung at 4.2 changes nothing (its cone does not reach
  the stair); the lantern hung at 3.8 makes the steps faintly readable, still far darker than floor and walls
  (captures-2026-10-08/walls/FIX47-*-lantern-*). So two things together: the light's height, and the stair's own
  tone under that light against the kit's textured walls. Options for whoever owns the light under rock (it changes
  every dark room, so not done here): (a) hang the lantern higher under a ceiling; (b) give a way's steps the walls'
  kit texture or a lighter tint at full saturation; (c) a small fill from above over a way up in a dark room, as a
  cave's mouth has its daylight (MapRoomView.build_mouth_lights()).
  **Built 2026-10-08 (the user: "Do as you suggest"; branch walls).** MapRoomView.build_way_fills(): a room with no
  light of its own (under rock, or its lamp at no strength) gets, over each built way up or down, a soft warm spot
  straight down from 3 units over the way's top, as wide as the way, no shadow. It is the carried light's
  (MapLighting.apply_lamps(), meta `carried`): whole within 12 units of the bearer, gone by 21, and only as strong as
  the carried light is, so a dark room nobody stands in or by stays dark and nothing would show where no light is
  carried (the game has no such state today: the lantern's strength follows the sky's preset). At most the ways of
  the bearer's room and the rooms next to it are lit, and an unlit one is hidden from the renderer as a lamp is.
  And the built steps among kit walls are a shade lighter than the walls' flat colour (RoomWaysBuilder.STONE_LIFT
  1.3). Measured off screen at Felak-azan, mean luminance of 255: the treads 37.7 before, 55.6 after (the floor by
  the lantern 44.3, the walls 58.6, both unchanged; no pool on the wall beside the flight); the flight's plain end
  from the play camera 41.8 before, 56.6 after. tests/stairs_smoke.gd holds it (a fill over each built way under
  rock, none in a lit room, none without a way). Left: from the play camera's own bearing that flight still shows
  its tall plain end, a block with no steps to read (its treads face away); a way drawn by its mark alone (water)
  has nothing to light; a ledge's treads were not given one (a ledge stands under the sky or is its room's side).
- **FIX.48 Wooden furniture scattered where nothing calls for it** (F H · U H · I M · C S) *the user, screenshot
  2026-10-03, same room*. Dark plank tables or workbenches stand in a plain city hall, one of them where the player
  walks. The user: remove such randomly placed wooden props; keep them only in shops and guilds, and only a very
  little in city rooms that are otherwise empty. First find what put them there (the region's accents,
  `room_seeding.gd` / `TerrainDressing.accent_draws`, a words rule, a load flag left on, or the town pieces, 3.12)
  and count the rooms affected headless; then restrict the furniture kinds to shop and guild rooms (keeper or
  room flag), allow at most one sparse piece in an empty CITY room, keep them off the walking line and the
  exits, and leave props read from a room's words alone (they keep their reason). CHANGELOG with the reason.
Found 2026-10-04 (readings session): the planks were street frontage buildings, fixed by Y.3 (branch readings-Y3); history in docs/history/todo-done-2026-10.md
  09-29; the region accents are crates only). Left open: 59 CITY rooms map-wide get two buildings from a description
  word alone ("homes", "houses", "shops") with no street word in their name; after Y.3 the surface ones remain.
  Open questions: should a description word alone still raise street buildings, or only a street name? Also Fenuln's
  Hall (119446) draws its "massive stone table" (words) with the wooden dungeon table piece.
  **The Grey Havens' huts** *the user, screenshot 2026-10-04 at Path along the City Wall (#1612)*: "Please, remove all of
  this randomly placed huts in the elven city. We'd better replace them with something elvish later." Wooden huts and
  sheds stand about the Grey Havens' streets with nothing in the words calling for them (the region's own accent list
  is only "crate"; likely the same word rule as the plank tables, hovels raised by "homes"/"houses" in a street's
  words). Remove every such hut in the Grey Havens now (both ways: the rule, and a check that none is left there);
  elvish pieces to replace them later (A.6, 5.9).
  The Grey Havens' huts are street frontage, not props (MapRoomView.build_town -> TownKit.frontage_for(region): no
  elvish pack, so the hamlet hovels); Map Analysis removes frontage for the elven regions (the Grey Havens, Rivendell,
  Lorien) in a small branch.
  **The user, 2026-10-04:** "Keep them as buildings, give me a list of room names and IDs, and make sure we have a mgoto
  command": the 52 rooms keep their buildings; the list is /home/db/mume/fix48-one-word-buildings.txt (outside git);
  `mgoto <roomID>` is being built (branch mgoto-command).
  **Seen 2026-10-08 (branch walls, off screen):** Felak-Azan (119445) has no furniture, the Path along the City Wall
  (1612) no huts.
- **FIX.2 The real GPU in a real window** (F H · U H · I H · C M). The user's report of 2026-09-29 evening
  (the map loads slowly and running is slow since the geometry refactoring) was bisected and what it found fixed
  (CHANGELOG 2026-09-29 and 2026-09-30; docs/performance.md, "The probe, and the bisect of 2026-09-29", "The fixes,
  measured", "The tufts by distance"); `tools/perf_probe.gd` is the probe. Still open: every measure since was
  headless or off screen (the NVIDIA card in docs/performance.md, "The start, the storeys and the steps into a
  cave"; the Intel iGPU in P.8 and P.10). A run in a real window, on the Intel GPU too, with the user's leave, is
  the next measure; then return to the P list.

The user's list of 2026-09-29 evening, its quick fixes, in the order to take them after FIX.2. The
pointers come from one read of the code and the powwow logs; check them before starting.

- **FIX.3 The player's own blows: what is left** (F M · U M · I L · C S). The patterns, the director, the bolt
  that names no caster and the rest of the attack spells are done (CHANGELOG 2026-09-29 and 2026-09-30, "FIX.3").
  Left: check live that the user's own blows and misses read (MUME's wording in 2026 may differ from the 2003-2006
  logs). Wrapped lines are rare in the logs (one of the player's 51,826 blow lines); if live play shows more, the
  join needs a continuation buffer in `MumeXmlParser` (`mumexmlparser.cpp:187`), which feeds `parseCombatLine` one
  line at a time. MUME's `<hit>`/`<miss>` elements are still unused as a fallback.
  - **Open questions:** what do the player's own misses look like in MUME with the user's settings
    (*live*, L)? The logs show "Your attempt to slash a shadow fails." and "X swiftly dodges your
    attempt to pierce it.", both now read.
  - **Checked live 2026-10-04 against the capture of 2026-10-03** (the rooster fight,
    docs/tasks/live-test-2026-10-03/all-2026-10-03-110500.log:842-1127): the player's own blows ("You strongly slash
    a rooster's left wing and shatter it.", 858), misses ("Your attempt to slash a rooster fails.", 923) and the
    rooster's dodge ("A rooster swiftly dodges your attempt to slash him.", 999) each came as MMapper.Combat.Event
    (hit, miss, dodge). No line of the fight wrapped (none over 105 characters), so no continuation buffer is needed.
    MUME's markup matched the text one for one: 10 `<hit>` for the player's 10 blows, 3 `<miss>` for the two misses
    and the dodge, 1 `<damage>` and 12 `<avoid_damage>` for the rooster's; the fallback stays unused, and nothing
    calls for it. FIX.3 is done unless a longer fight with the user's settings shows otherwise.
- **FIX.4 After rent the character is still shown** (F H · U H · I M · C S). Done but for live play:
  MMapper's `game` in `MMapper.Session.State` (rented, quit, menu, playing) and the client's quiet
  state (CHANGELOG 2026-09-29). Left: check in play that modern MUME still prints the rent, camp
  rent and quit lines of the old logs, and that its `Account> ` prompt reaches MMapper at once
  (with a telnet GO-AHEAD); if it does not, the menu is only seen with the line after it.
- **FIX.12 Gaps in miniatures in Discovery mode, what is left** (F M · U S · I S · C S). Done 2026-09-29 and
  2026-09-30 (CHANGELOG; `discovery_smoke`): the land runs over a room not entered, and a miniature's root is built
  again when its rooms drawn change (`MapWindow.drawn_signature()`). Left: look at one live (a cellar house and an
  instance) with Discovery on.
- **FIX.13 Mobs leave by the right exit: tune it live** (F L · U L · I M · C S) *live*. Both halves
  landed 2026-09-29: MMapper names the mover on every `move_in`/`move_out` (a synthesized
  `character` child where MUME did not tag one, group labels off) and reads others' "flees head
  over heels" (`c61b6fb9`); the client pairs by name, waits 0.4 s for a late line, re-aims a
  walking figure, walks it to the drawn door and runs a fleeing one out. MMapper adds no delay
  between the element and the GMCP Remove. Left: measure that delay in a real session and tune
  `RoomOccupants.LATE_HINT_SECONDS` / `REROUTE_SECONDS` to it.
- **FIX.14 The XP bar's floor: what is left** (F M · U M · I M · C M). Done 2026-09-30 (CHANGELOG "The XP floor is
  kept in the profile", "The XP bar's exact floor and travel points"): the floor is kept per character in the
  profile; MMapper (f6f0415b) answers `info MMXP %l %x %X %t %T` as `MMapper.Char.Level`, the client asks quietly
  (`src/session/char_level_request.gd`), shows TP in the XP tooltip and turns the bar reddish while only TPs are
  lacking (`tests/xp_floor_smoke.gd`). Left: none of it was seen live; the floor is exact only for a level whose
  previous level was asked about while this client watched (or kept in the profile), so a level first seen mid-way
  keeps the lowest-seen estimate until the next level.
  - **Open questions:** is MUME's XP table the same for every character, or per race or class? A
    table in `data/` would make the floor exact without asking (*user*).
- **FIX.16 Modern combat messages** (F H · U M · I M · C M). `docs/combat-messages.md` is the
  catalogue: 1,035 elvenrunes logs of 2013-2026 run through `CombatLines.cpp`, about 244,000 lines parsed. The
  client shows every event MMapper sends (CHANGELOG "FIX.16 step 2"); the affects row itself is 8.2. What is left,
  by its steps:
  1. **Riders fight from the saddle** (done 2026-09-30, `saddle_lock.gd`; off-screen captures in
     `/home/aza/mume/handover-files/leftovers-2026-09-30/fix16/`). Left: the look on screen (the spine's
     35° carry-over, the duck on a dodge); nothing keeps a weapon out of the mount.
  2. **Glue** (MMapper S, *live*): if a live stream ever glues a prompt or an echo to a line,
     widen `g_twiddlers` (`CombatLines.cpp:40`) to strip a prompt up to its `>` and an echoed
     command before "You". In the logs 1.5% of blows and flees carry it, and 217 of the player's
     own blows read "bashYou" and are lost.
  3. **Live checks** (*live*): every line FIX.16 steps 2, 3 and 5 read (CHANGELOG "FIX.16 step 3"
     and "FIX.16: the rest of step 3 and ranged", MMapper `fix16-step3` and `fix16-rest`) comes
     from the 2013-2026 logs and the help matrix, never from a live MMapper. Watch for: "Nobody was
     fighting you." (read as disengage refused, `nobody-fighting-you`; it may be disengage done,
     which would lower the player's guard), "You can't do that while fighting." (read as a
     refusal, `while-fighting`, whatever was typed), the aim, nock and load lines and the spell
     table's weak rows. The client shows rescue, assist, disengage, the backstab set and a
     readied bow or crossbow with words and labelled stubs (`combat_director.gd` `on_rescue()`,
     `on_assist()`, `on_backstab_setup()`, `on_disengaged()`, `on_ranged_ready()`); the rescuer
     stepping between, the backstab's crouch and the crossbow loaded want clips the library does not
     have (C S; a bow is drawn with KayKit's clips since 8.12). Client-made text (`<E S C A P E>`,
     `Cast Quick ...`, `-SHATTERS-`, `(((C-A-S-T-I-N-G)))`) is never a pattern.
     The steps to type through in a live session are in `docs/live-checklist.md`.
     **Checked against the live captures of 2026-10-03** (one fight, the rooster, all-2026-10-03-110500.log:842-1127):
     every blow, miss, dodge, parry, condition and death came as MMapper.Combat.Event; no line was glued to a prompt;
     no player stood in Room.Chars (the "*Jones*" question stays open). Unread there: "Your victim is shocked by
     your hit!" and, from the logs, "You hear a death cry from the <way>." (both read since MMapper 91776a32, branch
     night-combat-lines; the client says the cry and fells nobody). Still unread, not combat: "Yes! You're
     beginning to get the idea." and "You feel your awareness improve." (a skill improved by use: a package for the
     skill slots, later). The watched lines ("Nobody was fighting you.", "You can't do that while fighting.", aim,
     nock, load) did not come up.
  4. **Camera shake beyond the earthquake** (landed 2026-09-30, `CombatCamera.jolt()`: a hard blow, a shatter, a
     bash landing on the player, the player's death). Still open: the jolt was never seen on screen (V).
  - **Open questions:** does live `Room.Chars` name a player "*Jones the Mountain Troll*" or
    "*Jones*"? Everything that names another player resolves on it (*live*, L). Does the live
    stream wrap or glue lines at all (*live*)?
- **FIX.20 / boundaries: the user's look at the bands** (F M · U M · I S · C S). A closed rock or hedge side is a
  band across the edge since 2026-09-30 (CHANGELOG "Closed sides are bands across the edge", "Bands, second pass",
  "Bands on the Hermite ground"; `MapRoomView.build_band()`; `terrain_smoke` "bands", `variance_smoke`). Captures,
  off screen, in `/home/aza/mume/handover-files/todo-handover-session/followups/`: `boundaries/` (before and after),
  `boundaries-2/fplus/` (the second pass, in Forward+) and `bands-hermite/`. Left:
  - the user's look at those, and at how dense the trees, undergrowth and boulders stand on a hillside *user*;
  - props on a closed natural side still stand at `MapProps.ROUGH_INSET` (1.5), inside the band (`band_depths` is
    there for a prop pass; changing the insets moved props and broke `props_smoke`'s fixtures);
  - long sides' pieces shorter or smaller than a cell keep the old run;
  - on faces steeper than about 1.2 little stands but at rim and foot;
  - band trees are hidden, not faded, while their side fades;
  - the Intel GPU.

- **FIX.23 Scrolling past a list's end scrolls the game** (F H · U H · I M · C S) *the user, live test 2026-10-03
  (release build of main 61e160a6 with MMapper 5b4d827d)*. When the mouse wheel reaches the end of a scrollable list
  (the account's character list, and likely every scrollable window: the transcript, the room card's lists, the
  inventory, shops), the wheel passes on to the game behind it, which scrolls and zooms the camera in or out. Expected:
  a wheel event over a panel or window is consumed there, at its end too (accept the event in the panel's
  gui_input / mouse filter STOP, so _unhandled_input never sees it). Check every ScrollContainer and the custom-drawn
  RoomList. Capture to come from the user.
- **FIX.24 Clicking a character in the account's list does nothing** (F M · U H · I M · C S) *the user, live test
  2026-10-03 (the same session as FIX.23)*: only the Play button acts. Wanted: read MUME's account menu (what it offers
  per character: play, and whatever else the menu lists) and design what a click (and a double click) on a character's
  row does: select it with Play then acting on it, a double click playing it, a right click or a small card with the
  menu's other choices for that character. A short design note with options for the user first (the account list's
  code: the 11.9 client screen and MMapper's account-menu parser), then build.
- **FIX.25 Play stuck behind MUME's pager** (F H · U H · I H · C S) *the user, live test 2026-10-03 (the same session as
  FIX.23/24)*: after clicking Play, MUME's pager (the account list's "More", see 11.9's live-test note) held the next
  step; the account window stayed up until the user pressed Enter in the game's command line. Expected: a pager open
  when Play is pressed is answered (or quit) first, so the choice goes through, and the account window closes when the
  game starts (on MUME's first room or the character's prompt, not on a timer). Likely the same root as 11.9's list
  needing Refresh and More: the account menu's pager is left open. Capture to come from the user.
- **FIX.26 Mobs appear and vanish without walking in or out** (F H · U H · I M · C S) *the user, live test 2026-10-03
  (the same session as FIX.23-25)*: a creature that enters or leaves the room pops in or out at once ("like insta").
  Expected: an arrival walks in from the side MUME names ("An orc arrives from the north") to its place, a departure
  walks out by the exit it takes ("leaves north") and fades at the edge; no direction known: a short fade. Check
  whether the arrival/departure lines reach the client with a direction (MMapper's Room.Chars add/remove and the
  movement lines), whether the zone preload (P.5) or the figure pool (38c0bf8e) skips the walk, and FIX.13 (the exit
  timing) and 7.8 (arriving bodies). Capture to come from the user.
- **FIX.27 The exit collector looks very slowly** (F H · U H · I M · C S) *the user, live test 2026-10-03 (the same
  session)*: "looking for exits is very slow". Ideas to weigh (no research done): several `look <dir>` per prompt
  instead of one look a round trip; MMapper's quiet command (5b4d827d, `look` is allowlisted) so the looks and their
  replies stay out of the transcript and need no waiting on the player's prompt; a shorter wait and STALE_MS; skipping
  exits whose description another source already gives; a visible "collecting n of m" so the pace can be judged.
  FIRST (the session's capture, docs/tasks/live-test-2026-10-03/README.md): 30 of 34 looks came back to MMapper as
  Room.Look kind "empty" with no lines, so the looks mostly collect nothing: find why before speeding them up.
  **Built 2026-10-03** (CHANGELOG): the capture's raw text shows MUME answers `look <dir>` along a plain exit with
  its prompt alone, so "empty" is MUME's answer, not a lost reply; it was never filed, so every visit asked again.
  It is filed now (`description` "", `nothing` true) and the exit counts as known. One look went into MUME's pager
  at a shop list ("Type help for help on the text viewer."): the collector now waits while the pager is open. The
  interval between looks is 1.5 s (was 4 s). Unverified live: the pace, and whether 1.5 s disturbs play.
  **Checked 2026-10-08:** on main (6d96568c; tests/collector_smoke.gd green). Since FIX.43 a look also waits 2 s after
  the player's own command and 1.5 s after the room changes, so a room of four unknown exits takes about 7.5 s of
  standing still and a player walking through collects nothing there; each exit is asked once ever (exits.json). Open
  only as the user's verdict in a live session (*live*): if it is still slow, the choices are the looks through
  MMapper's quiet command (out of the transcript, no need to wait on the player's typing) or a shorter settle.
- **FIX.28 No death animation for a rooster** (F H · U M · I M · C S) *the user, live test 2026-10-03 (the same
  session)*: "I don't think I've seen rooster dying animation". Check whether small animals (birds) have a death in
  their model's clips or a fallback (fall over, fade), and whether MUME's death line for it reached the client.
- **FIX.29 Butchering the second corpse from the inventory** (F H · U M · I M · C S) *the user, live test 2026-10-03
  (the same session)*: with two corpses the inventory's butcher acts on the first only; there is no way to pick the
  second. Every verb on a row of the inventory, a container or the room card should send MUME's numbered keyword for
  that row (`butcher 2.corpse`, `get 3.sword`), counted the way MUME counts (the order MUME lists them).
  Also: a corpse's menu and card (right click, the thing card, in the room and the inventory) have no **Butcher**
  verb; add it to the corpse's verbs (the user, same session).
- **FIX.30 `stat` and `prac` not sent at login** (F H · U H · I M · C S) *the user, live test 2026-10-03 (the same
  session)*: neither the quiet `prac` (one a session, after the first room: the skill slots stay empty without it) nor
  `stat` (the OB/DB/PB on the status line) went at login. Check in the session's capture and godot.log
  (handover-files/live-test-2026-10-03/): whether the trigger (the first room after login) fired; whether MMapper's
  quiet command was used and refused (busy, pager open: see FIX.25, the account menu's pager) or the typed fallback
  ran; whether the "prac: not read" warning appeared in the Info tab. The capture shows the quiet prac DID go and was
  answered whole (11:09:14, Input.Reply mume3d-2): look at why the slots did not fill from it; and no quiet `stat`
  exists at login yet (docs/tasks/live-test-2026-10-03/README.md).
  **Built 2026-10-03** (CHANGELOG; MMapper d7cce115): MMapper sent no MMapper.Char.Skills because a character with
  no spells gets the heading "Skill  Knowledge  Difficulty  Class" and the reader waited for "Skill / Spell"; both
  open the table now, and the heading (MUME's `<header>`) no longer leaks into the terminal during the quiet read.
  A quiet `stat` goes once a session with the first room, after the `prac` (CharStatRequest). Unverified live; the
  MMapper build the user runs needs rebuilding with d7cce115.
  **Done, seen live** (the second run of 2026-10-03, below: "The quiet prac filled the slots and the quiet stat went
  (d7cce115 works live)"); tests/quiet_read_smoke.gd holds the client's half. Nothing left.
- **FIX.31 The air and the shadows tremble at sunrise and dusk** (F H · U M · I M · C S) *the user, live test
  2026-10-03 (the same session; release build, NVIDIA, Forward+)*: while the sun is low the sky's light and the
  shadows flicker. Likely suspects: the sun's direction stepped per frame or per MUME tick instead of smoothly; shadow
  maps swimming at a low sun (cascade split or bias, the shadow camera's texel snapping); fog or sky colour re-set
  each frame. Check src/world/map_lighting.gd and the sky/sun code against the clock's updates.
- **FIX.32 The practice (guild) dialog is too roomy: not all skills fit** (F H · U M · I M · C S) *the user, live test
  2026-10-03 (the same session)*: the guild's practice window should be more concise, one line per skill or spell
  (the short word, MUME's knowledge word, the cost), so the whole table fits without scrolling at 1366x768 and up;
  group skills and spells, keep the Practise button per line.
- **FIX.33 Shops without a shopkeeper figure: the stables** (F H · U M · I M · C S) *the user, live test 2026-10-03
  (the same session)*: some shops have no shopkeeper mob to click, the stables for one, so the keeper's card (Trade,
  buy a mount) has no figure to open from. Offer the shop's verbs where MUME's room says it is a shop or stable (the
  room's flags or text, the stable's "list"/"buy" lines) without a keeper: on the room card's header or a place marker
  (a stable sign or hitching post) that opens the same card.
- **FIX.34 After renting (disconnected) the map can't be travelled** (F H · U H · I M · C S) *the user, live test
  2026-10-03 (the same session)*: once the character has rented and the link to MUME is down, the user cannot move
  around the map any more. Wanted: a mode switch back to free travel (explore the map offline: travel camera, walking
  or flying room to room by click and keys, as before connecting), entered by itself on disconnect or by a visible
  toggle, and left when a character enters the game again.
- **FIX.35 Does looking around collect all six exits?** (F H · U L · I S · C S) *the user, 2026-10-03*: check that the
  collector's looks cover every exit a room has (n, e, s, w, u, d), not only the four flat ones or the ones already
  known, and that each answer is stored in data/world/exits.json. Read with FIX.27 (30 of 34 looks came back empty in
  the live test).
  **Checked 2026-10-03**: the collector asks every exit Room.Info lists in the order n, e, s, w, u, d, leaving out
  only the hidden ones (MUME's rules) and the ones already known; no room in the live test had an up or down exit
  (the Crown's "stairs up" is no exit on the map either). Each answer is filed in data/world/exits.json, now the
  empty ones too (FIX.27).
- **FIX.36 Culling and cliffs in the NOC area are not quite good** (F H · U H · I M · C M) *the user, live test
  2026-10-03, two pictures in docs/tasks/live-test-2026-10-03/ (noc-culling-1.png, noc-cliffs-2.png)*: at Broken Trail
  (#8444, mume 10125915, Mountains). From the room, the view out of the rock shows the land beyond as torn sheets and
  pieces hanging in the sky (faces missing or seen from behind, the ceiling cut wrong). From above, cliff walls stand
  as tall flat curtains, a jagged rock mass ends in vertical spikes over the green, and a plateau stands on pillars.
  Check the culling (camera cut, back faces) and the block's cliffs (S4 shoulders, scarps) there.
  **The view out of the rock fixed 2026-10-03** (CHANGELOG; pictures in docs/tasks/live-test-2026-10-03/fixes/,
  before-/after-fix36-*): a scaled room's side pieces kept their vertical scale, so 8474's face stopped short over
  8444 and showed the block from below; all 131 scaled rooms' faces reach their floors now. **The view from above,
  open, options for the user** (after-fix36-from-above-no-land.png and -no-spaces.png show the causes): (1) scaled
  rooms never take the cliff look (GroundEdges.cliff_room needs a unit room), so their sides are flat slabs on the
  cell line: a, build a scaled room's side as one face at land scale and give it the cliff look (room_sides,
  map_room_view, ground_edges, map_window, terrain_facts); b, relief_scale 1.0 for rooms with a cliff side
  (tools/relief_read.py --scale-layer). (2) The tall flat curtain is the land: the re-baked heights drop 30-60 within
  one texel at the block's edge: smooth or terrace them in the bake, or a cliff treatment for the land. (3) The
  jagged mass ending in spikes is a portal footprint's ground (cave:mume:2547805, patch:mume:15758418) laid at the
  entrance room's height over lower land: seat it on the land as miniatures are (FIX.18), or move the placement.
  **The user chose 2026-10-03** (through the Coordinator; moved to R.3, docs/ground-unification.md): (1) "If it's just
  one room, it should be in stead squeezed on the trail / land of the parent room, most of the time. Otherwise the
  cliff": a lone scaled room sits on its parent room's trail or land, not raised on its own slab; a group of them gets
  the cliff look, one face at land scale (a, not relief_scale 1.0). (2) Rock face on steep land: keep the drop, give
  steep land a natural rock look with an uneven top line; no smoothing, no terraces. (3) Seat it on the land, as
  miniatures are (FIX.18), one rule for every such entrance.
Fixed: the view out of the rock 2026-10-03; the user's three choices below built: (2) 2026-10-04 (R.3 P1b, branch soil-land), (3) 2026-10-05 (R.3, soil-r3tail), (1) 2026-10-05 (R.3 P2, soil-p2). All unseen (nothing rendered): needs the user's eye. History in docs/history/todo-done-2026-10.md
- **The 2026-10-03 fixes merged to main** (FIX.23-26, 28, 29, 31-34, 11.9's note; CHANGELOG), the fast tier 139/139;
  none seen live yet. FIX.26 reads MUME's movement lines in the client as a stopgap (no move_in/move_out markup
  came): MMapper should add it. input_routing_smoke fails four Tab-targeting checks, as before these.
- **FIX.39** done 2026-10-03: empty opening in the floor of Huor's Guild of Warriors, Fornost; see docs/history/todo-done-2026-10.md
- **FIX.40** done 2026-10-03: practising past the level's limit shows MUME's own reply; see docs/history/todo-done-2026-10.md
- **FIX.41 Fornost needs the same roof work as Bree** (F H · U H · I M · C M) *the user, live test 2026-10-03*:
  Fornost's houses and indoor rooms should be roofed and closed as Bree's are now (lids on the rooms and on grouped
  houses, walls, ceilings inside; 4.4, 5.6, 1.19's "roofs and lids on rectangles", which a group's houses still lack).
  Align it with the map data's improvement for roofs instead of hand rules: the proofreading's accepted class A
  (docs/proofreading/review.md: A1, CITY rooms with no sun flag (shops, offices, bedrooms) become roofed rooms, 597;
  A3, pens and roofless towers stay open air; A9, terraces and wall walks one storey up in the open; A11, a part roof
  drawn as a look) once it is fed in (docs/tasks/heavy-work/TASK.md tasks 0-2). Read with FIX.38 (Fornost's empty
  side), FIX.39 (the warriors' guild floor) and 2.1b (Fornost's layout); Fornost's rooms are mostly Instance type.
  **The roofs done 2026-10-03** (CHANGELOG, FIX.50's town roofs): 48 of Fornost's 111 CITY rooms with no sun flag
  roofed as hand entries (A1, the Rangers' guild by its words; 48 with 3855 and 3874, roofed as A1 but open
  questions under FIX.50); 63 streets, gates and tower tops left open. Whether the grouped houses' lids and walls read
  as Bree's is unverified (needs a picture); 2.1b (the layout) is not part of it.
  **Seen 2026-10-08 (branch walls, off screen at 3896 and 3883):** Fornost's houses are roofed and walled; nine of
  their lids hung over rooms drawn at half a cell (MAPEDIT.14, fixed). 102 of its 124 roofed rooms wear a lid.
- **FIX.42 A 77-second stall at the session's start** (F H · U H · I M · C M) *the second run's log, 2026-10-03
  (godot-134913.log:9-14, release build on aza, NVIDIA)*: the first room built was a stale one (MMapper's position
  before login was "At the Ruins of an Old Barn", all-2026-10-03-134913.log:4, so The Dwarven Halls of the Blue
  Mountains were built: 37 rooms in 117.6 s), and frame 253 took 77 s, 76.3 s of it in `draw` with the main thread
  blocked: most likely the GPU compiling pipelines at the first draw (the shader warm-up's subject). Two things to
  fix: no building of MMapper's pre-login position (wait for the character's first room), and the warm-up for
  the first draw. Also at that start: "found.json: rules changed" (G:6) and "6 hand positions no longer match" (G:8).
  **The first half done 2026-10-03** (CHANGELOG): a position while MUME is disconnected is not taken.
  The second half (the 77 s first draw) is left as it is (the user, 2026-10-03: "Leave FIX.42 be then, if it might
  be the graphics card"); look again only if it shows after the warm-up work or on another machine.
  **Checked 2026-10-08:** the log's own second line says "Forward Mobile - Intel(R) Graphics (ARL)": the stall was on
  the ThinkPad's iGPU, not on aza's NVIDIA as the heading says. The first half is on main (6d220e01;
  tests/free_travel_smoke.gd, "a position MMapper replays while MUME is not connected is not taken"). The second half
  has its cause measured since: docs/tasks/igpu-rerun/TASK.md, the cold start (133.7 s in the drawing with no shader
  cache: the renderer compiles in the frame it first draws), the subject of docs/warmup-intel.md. aza's game logs
  (2026-10-03 to 10-05, NVIDIA, Forward+) have no long frame at all. Open only as a start on the ThinkPad after the
  warm-up work, read from its godot.log (*live*, the other machine).
- **FIX.43 The collector's smaller slips in the second run** (F M · U L · I S · C S) *the second run's capture,
  2026-10-03*: Clint the Dwarf was examined twice, as `examine dwarf` and `examine clint` (one creature, two keywords:
  the mob key should be the creature, not the word); `examine 2.rack` probed a second rack that is not there ("You
  don't see a second rack."); a collector `look north` went 62 ms before the player's own `north`
  (all-2026-10-03-134913.log:621-622): a look must not go out while the player is typing or within a short time of
  the player's last command.
  **The last part done 2026-10-03** (CHANGELOG): no look within 2 s of the player's own command.
  **The double examine done 2026-10-03** (CHANGELOG): MUME renamed "Clint the Dwarf" to "Clint" after the look; the
  collector now keeps the creatures looked at by id. Left: the `2.rack` probe, whose cause is MMapper's: its
  Room.Contents gave the content line "In the rack is a cudgel" as a container; fixed in MMapper (see its log).
  **Done 2026-10-04**: the looks also wait while the command line holds a command not yet sent. FIX.43 is complete.
- **FIX.44 The Orkish Camp's cave walls do not reach the floor** (F H · U H · I M · C S) *the user, live test
  2026-10-03*: from inside the Orkish Camp (#111413, a cave drawn as a miniature in Emyn-nu-Fuin) the rock walls stood
  off the floor, and the land outside showed under them. A shared side shows one room's copy of the back-to-back wall
  pair (MapWindow.update_owners()); MapRoomView.build_cave_boundary() set the pieces on lowest_hill(), the hills alone
  without the relief's lift, so Mountain Clearing's (111412) copy stood 1.42 over the camp's floor.
  **Fixed 2026-10-03** (CHANGELOG): the pieces and the spurs at their seams stand on lowest_ground() less the side's
  lift; tests/cave_wall_foot_smoke.gd holds the camp and five more rounds (111816, 108349, 108350, 112839, 117184) to
  0.1. Left: `--survey=200` still finds 55 of the map's 165 rounds of cave rooms of miniatures with a piece over a
  floor, worst 4.10 (14554), 2.99 (107264's), 2.81 (546), 2.64 (98610), 2.30 (111860's); most are class B, a
  miniature beside a world room at another height with no step or face between them (14554, 98610, 117119, ...),
  where no wall can stand on both floors. For the planned ground and height unification, not more per-piece lifts.
- **FIX.45 Sunk in water up to the head in a creek** (F H · U H · I M · C S) *the user, live test 2026-10-03*: in A
Fixed 2026-10-03 (CHANGELOG); the cause history is in docs/history/todo-done-2026-10.md
  **Fixed 2026-10-03** (CHANGELOG): a lone creek run or pool (MapTerrain.pool_shape() not zero) is waded
  (walker.room_water()); the swim depths are retuned from the measured bones (tools/water_depth_probe.gd);
  tests/water_depth_smoke.gd (map tier). Left: a river course's painted banks still swim; a boat over a painted bank;
  the SWIM_EYE constant; for the single surface query of the planned ground and height unification.
  **Checked 2026-10-08:** on main (7197c614, then R.3 P1 ddc40eff: figures by the water at their feet);
  tests/water_depth_smoke.gd green on a3d74a58. Open only as the user's look at the creek.
- **FIX.46 A dark gap between A Road up a Mountain's ground and the cliff under it** (F H · U H · I M · C S) *the user,
  live test 2026-10-03*: at A Road up a Mountain (#7637, a mild miniature at relief_scale 0.75) a dark gap stood
Fixed 2026-10-03 (CHANGELOG); the cause history is in docs/history/todo-done-2026-10.md
  **Fixed 2026-10-03** (CHANGELOG): the vertical undo landed in parallel as FIX.36 (Broken Trail, e913c65d); FIX.46
  adds FaceLip to the land-scaled nodes and tests/road_up_mountain_cliff_smoke.gd (the faces round 7637 as tall as their
  steps). Left: the ledge or stair and the walk route there still end about 2.7 short; for the planned ground and
  height unification (every ground piece built in one land-scale frame), not more per-node undoing.
- **The second run's new MUME lines, for the parsers** (all-2026-10-03-134913.log; the next account's job): the
  practice limit (FIX.40, done); "The gate seems to be closed." (a step refused by a closed door); "You don't see a
  second rack."; "Clint says 'Greetings, I am Clint. At your service.'" and "Clint bows before you." on examine;
  "The night has begun." with the prompt's `*` turning `!`; "The deepening gloom announces another sunset outside.";
  "The coach from Tharbad has arrived."; the inn's "It will cost you 27 copper pennies per day.", "You have enough
  money for five months.", "The innkeeper stores your stuff in the safe, and helps you into your chamber."; a
  creature's name in Room.Chars ("citizen mercenary") against its line ("A citizen-mercenary is here, waiting for a
  job."). Still no move_in/move_out markup from MUME (FIX.26's stopgap stands). The quiet prac filled the slots and
  the quiet stat went (d7cce115 works live).
  **Sorted 2026-10-04**: "You don't see a second rack." is now a refusal in MMapper (CharRefused, no-target, branch
  night-new-lines); the gate's refusal, the inn's three lines and the practice limit were read already; the night and
  the sunset come from MUME as GMCP Event.Sun, the greeting and the bow in MUME's `say` and `social` markup, so nothing
  to parse; the coach's arrival is room flavour, left. Open: the name in Room.Chars against the room line
  ("citizen mercenary" / "citizen-mercenary"), and the movement lines (FIX.26's stopgap reads them in the client;
  MMapper should).
- **FIX.61 The account menu's other choices per character** (F M · U H · I M · C M) *the user, 2026-10-03, via the
  Coordinator: "Study the account menu possibilities. It is for example possible to get char info (option for char
  menu, or extra button), may be something else, i do not remember. Study, make proposal for menu or other
  changes"*. The study and the proposal: docs/account-menu-proposal.md (`info <name> -- <format>` read by MMapper
  from a client-chosen format, `practice <name>` through the prac reader, `move`, the list's rent and delete
  columns, sorts, `account import` in the game). No building before the user picks. FIX.23 stays closed.
  **The user's pick, 2026-10-03 (via the Coordinator): "info button, click on char selects for play".** So: an
  Info button that shows the selected character's `info <name> -- <format>`; a click selects for Play (built). No
  card, right-click menu, Move, sort chooser, Create/Add or time/link/lag for now. Being built.
- **FIX.37 A guildmaster in the room list but not drawn** (F H · U H · I M · C S) *the user, live test 2026-10-03*:
  in Fornost's Ranger's Guild (mume 1378749) "A ranger stands quietly here, willing to teach his knowledge of
  woodcraft." shows in the room panel, but no figure stands in the room. The second run's capture
  (all-2026-10-03-134913.log:464-500) has Room.Info, Room.Chars.Set (beagle id 4, ranger id 3) and Map.Position
  all for that room: the data side followed the player in every room of that run, so the cause is the client's
  figure. (An earlier reading here, "the position stayed in Guild Street", was wrong: the terminal in the user's
  screenshots was scrolled up.) **Not reproduced 2026-10-03** (CHANGELOG): the capture's packages replayed headless
  on adra.xml, plain and with the user's own Discovery knowledge, draw the ranger visible and upright at the guild's
  west end (the guildmaster's spot, 1.6 from the wall) and the beagle beside him; tests/guild_keeper_drawn_smoke.gd
  (map tier) keeps it so. **The user, 2026-10-03: "Inside the guild"** -- character and camera were inside the
  Ranger's Guild. Still open. The replay used the profile's knowledge saved after the run, where the guild was
  already discovered; live, 13:50:56 was the guild's first visit, so Discovery mode had to add it to the Fornost
  Erain already built (57 rooms) while Room.Chars.Set came in the same moment. Lead: occupants placed into a room
  that a discovery rebuild then replaces, or placed before the room exists.
  **Fixed 2026-10-03** (CHANGELOG, landed 8fe8c3a9): going into the eyes inside the guild left a keeper on a role's
  spot at the west wall, out of the eyes' sight (RoomOccupants.set_spots()). **Ruled out 2026-10-04** (CHANGELOG): the
  first-visit lead (the knowledge saved at 13:59 has the guild found on 2026-09-27, visits 3; the replay with the guild
  taken out of it discovers it and draws both figures); entering already in the eyes; Room.Info, Room.Chars.Set,
  Map.Position and Room.Contents in one frame; the figures' meshes on layers the camera skips, outside a visibility
  range, or drawn as a shadow alone (guild_keeper_drawn_smoke checks the last three now). Left: what the renderer
  does (the live game ran Forward Mobile on the iGPU) is not seen headless; the user's next visit to the guild tells.
  **Checked 2026-10-08:** the fix is on main (4cb307eb, landed 8fe8c3a9); tests/guild_keeper_drawn_smoke.gd green on
  a3d74a58 (map tier by default: it has no line in tests/tiers.txt). Open only as the user's next visit to a guild
  (*live*).
- **FIX.38 Fornost: an empty view where a side has no exit** (F H · U H · I M · C M) *the user, live test 2026-10-03,
  screenshot*: in Guild Street (#3896) the side without an exit opens onto bare grassland to the horizon, with a few
  wall blocks standing far off; "there is literally nothing rendered - empty direction". A city street's side
  without an exit should be closed by the city (house fronts, a wall, the street's end), not open land. Read with
  2.1b (Fornost's layout) and the Instance type the room panel shows.
  **Fixed 2026-10-03** (CHANGELOG; pictures in docs/tasks/live-test-2026-10-03/fixes/): in Discovery mode the side
  was left open for an undiscovered miniature's walls (house:mume:14405000), which are never drawn; it is walled now
  until the house is found. Left (2.1b, FIX.41): past the walls Fornost still stands on open grassland.
- **The session's files** (FIX.23-27, 11.9): the capture of everything MUME sent and the game's log are copied to
  docs/tasks/live-test-2026-10-03/ (all-2026-10-03-110500.log, godot.log, capture-review.md, README.md with the
  findings; the pass phrase is not recorded); read them with `python3 tools/capture_review.py --all <file>`. The game's own copies
  are in user://captures/live/ (`~/.local/share/godot/app_userdata/MUME · Room Playground/captures/live/`). Collected
  exits, mobs and items reach the repo by `./run.sh --headless --script tools/merge_store.gd -- --kind=exits|mobs|items
  --other=<the user:// file>` and a commit of data/world/exits.json, data/mobs/mobs.json, data/items/items.json.
- **FIX.125 Up/down rooms in the open drawn flat, and the castle tower side by side** (F H · U H · I H · C L) *the
  user, 2026-10-09*: 7027 Bruinen River Bluff over 7051 Edge of the Moors, 6465 A Sloping Trail over 6464 On a Bending
  Trail (5998 beside them, no up/down), the castle yard 5047, walls 5046 and tower 5045 (XML ids, adra.xml). Causes
  (found 2026-10-09): the place readings' storey and elevation are read by no code; 7027/7051 is consumed by the land
  bake with the upper room baked 0.59 LOWER (relief 13.06 vs 13.65); CITY/ROAD+CITY/ROAD pairs are classed "built" in
  MapElevation.classify() and left for a local space that does not exist outdoors; the tower was rejected by hand
  (spaces.json tower:mume:15159112, 2026-09-30). The user's answers, 2026-10-09:
  - "Z movements have highest priority for checks": an up/down exit is the biggest hint that something differs; it
    must trigger more checks and raise the renderer's awareness. Every pair of this kind found and handled
    automatically, and kept from breaking afterwards (a map-wide check: the upper room drawn above the lower).
  - The look: `---\___ | --higher here--\-----`, the rooms separated by a vertical wall or a very steep side, with a
    ladder, stairs or a slope placed there, whichever fits the room's words.
  - Outdoor ROAD+ROAD pairs outside towns and walls are terrain, not "built" (agreed).
  - The readings' storey/elevation applied ("YES. DO THAT ... we already have tooling to apply it"; see Y.1, "turn them
    on everywhere", 2026-10-04).
  - "The tower must be a tower": the yard, walls and tower stacked; an instance is fine.
  - Package 2 (indoor storeys): closed, nothing left to wire. 225 pairs all in spaces, cellars or caves; the 18 tree
    stacks were not landed (trees already raised in place); branch readings-p2-stacks kept for reference.
- **FIX.133 The farm house off the Old Farm Track: a gap in the foyer's walls, a stone arch, the bedroom beside the
  foyer** *the user, 2026-10-11, with screenshots inside the Foyer of the Farm House (117467): "check must check
  directions as well... First check is direction, then all the rest. If direction says up, it is up. However it
  might be actually to the west, if its in open or some mine tricks, or description says otherwise, but most of the
  time it is just up!"; a way up between rooms not stacked: "ONE narrow stair in the lower room facing the upper room;
  the upper room shows only the arrow"; the door "an ordinary farmhouse door, set flush in the wall"*. **Done
2026-10-11, branch farm-and-directions** (9f3f901e), by hand (tools/place_by_hand/farm_house.json), tests/farm_house_smoke.gd; history in docs/history/todo-done-2026-10.md
  - Open: no picture taken (the plain wall beside the kit walls); the Hay Loft (117494) over the Wooden Barn (117488)
    is the same flattened storey (a stack proposal, not applied).
- **FIX.134** done 2026-10-11: the Crown of Arnor Inn, Fornost, two rooms split and tiny; see docs/history/todo-done-2026-10.md
- **FIX.135 Fornost's small houses and nooks at full size** *the user, 2026-10-11, through the coordinator: draw them
  in place at full size, every exit in its direction*. **Done 2026-10-11, branch farm-and-directions** (81921429,
tools/place_by_hand/fornost_houses.json; details in docs/history/todo-done-2026-10.md).
  - Open questions: the Foyer's house (house:mume:14610018, 18849 must stand in (222,-4), which the kept
    cave:mume:5762737 holds) and the Great Hall (house:mume:5762737) or A Nice Garden (nook:map:102596), which both
    need (220,-4): which one is drawn in place, and does the Foyer's house stay a miniature?
  - The user, 2026-10-11 (through the coordinator): "Accept for now" for Fornost's half cells: the houses stay at 0.5
    to 0.71 in place; the user looks in the game. The Great Hall vs A Nice Garden choice of cell (220,-4) stays open
    for the user.

## 1. Geometry and editing tools

**State on 2026-09-29, for whoever picks this up.** `docs/geometry-review.md` is the review and the
plan; `docs/room-rectangles.md` (phases 2 and 3) is the design to implement next, R1 to R5 first
(phase 2), and after its drawing changes the visual checks of 1.13. Phase 1 is done (`docs/geometry-ops.md`, "As built"): `GeometryOps` behind the typed
commands, the panel and the drag; `plan`/`apply`, `mplan`, `mhelp` from the verbs; `tools/geo.gd` with
query room/space/box/area, plan, apply, verify, undo, rekey and render (`geometry_ops_smoke`,
`geo_tool_smoke`); the panel as a view over `MapOverlay.ROOM_EDIT_FIELDS`/`SPACE_EDIT_FIELDS` with
`mscale` and `mframe` (`editor_smoke`); `tools/spaces.gd` and `tools/elevation.gd` as deprecated
wrappers. Geo's `normalise` came with R4 (2026-09-29: groups, `sdraw group`, `msquash`, `mpack`; `docs/room-rectangles.md`, "As built (R4)"); `relax` (phase 3) came on 2026-09-30: `mrelax`, `geo relax` and `RelaxSolver` (`relax_smoke`; `docs/room-rectangles.md`, "As built (relax)"), its bar on Hobbiton not met while the nested footprints claim whole cells (R5). Phase 0 is landed on `main`: fingerprint keys for rooms without a MUME id and the
report of hand lines that no longer match (`overlay_keys_smoke`); the editor's typed-ahead safety,
`mrun` scripts, `undo`/`redo` by name, `mstale`, the file watch and buttons that echo their commands
(`room_moves_smoke`, `editor_smoke`); the layout standing spaces on the solved floor in a settled
order with warnings, one transform and one sky rule (`layout_order_smoke`); `tools/map_report.gd`
and `tools/world_capture.gd --overlay` (`map_report_smoke`); and, in MMapper, the `fingerprint`
attribute in the XML export, `Map.Position.fingerprint` and `Session.State.mapName/mapRooms/
mapGeneration`. R1 to R4 of rooms as rectangles are landed (each with its "As built" note), the relax solver,
and of R5 R5a and R5b's P1 to P3 (1.19 has what remains of R5b); not started: rebuilding only what differs. The user's
Hobbiton in `data/world_overlay.json` is the committed record; the shipped miniature stays in
`data/overlays/spaces.json`, and the tests run against the shipped layers alone (true since 2026-10-01:
`MapSource.OVERLAY` is `""`, the checks on the user's Hobbiton read the fixture `tests/fixtures/hobbiton_hand.json`
over them, and `tests/overlay_source_smoke.gd` and `test_support` fail a test that reads the live file). Known
loose ends from the packages: the fingerprint key (`fp:`) for rooms without a MUME id holds only
while the room's name, description, terrain, exit directions and its neighbours' names stay the
same, so it is a stand-in until the room is visited and gets its id, not an identity; next: a soft
re-match at load by name, description and terrain alone, hints (MMapper's cell, the name) beside the
line, and in the MMapper fork a permanent per-room id saved in the file and the export (the user's
concern, 2026-09-29); 37 look-alike rooms keep `local:` keys; the rules' sky skips water
under rock on purpose until space ids are stable; `spaces.gd` without the map and `elevation.gd`
without it still write map ids;
the distant map's tile for a space inside a room is off by its ground (up to 0.05).

**Already exists:**

- the overlay editor (F6) for props, spots and the kind of a way up or down;
- `tools/geo.gd`, which queries, plans, applies, verifies, undoes, re-keys and renders off screen
  (docs/geometry-ops.md);
- `tools/spaces.gd` and `tools/elevation.gd`, deprecated wrappers kept one release: each says on stderr
  which geo command to use, then does what it did (`spaces.gd rooms` feeds `tools/world_bake.py`);
- `tools/find_spaces.gd --census`;
- Map > Exit lines;
- `MapLayout` (`src/world/map_layout.gd`), the one placement service (frames, local spaces,
  stacking, crossing, pick).

**Built (2026-09-26), `docs/geometry-editor.md` "As built":** the room panel's Type, X, Y and Z;
the editor's Things / Rooms / Spaces for the pointer, moving rooms as a room's `position` in its
frame and changing the local spaces (drawn as, model, footprint, rooms in and out, new, turned
down); the commands `mincx`/`mdecx`/`msetx`/`mset`/`mraise`/`sadd`/`sdraw` and the rest (`mhelp`);
the rules' moves of detached rooms and the places behind doors; storey-true towers; a layout
again on a worker thread after each change. What that document lists under "Still open" is still
open: rebuilding only the rooms that differ, positions between cells. Since 2026-09-28 the commands
can be typed ahead of the layout and run from a script (`mrun`), `undo` and `redo` are commands, the
panel's buttons run and echo theirs, the stale positions have their three answers (`mstale`), and the
overlay file is watched on disk.

  - **P1, P3, P4 in** (grey-mountains-bake, landed 2026-10-09): the readings_climbs layer (376 lines), a rule ledge on every adjacent open-air
    up/down pair (181), world_bake.py and relief_read.py consume relief pairs by the exit's direction (7027 no longer
    baked under 7051). Open: pictures for the user.
  - **P2 in** (fix125-vertical-ways, 2026-10-10): tests/vertical_ways_smoke.gd (map tier, ~30 s) measures all 2515 up/down
    pairs where drawn: 1915 pass, 550 exempt (519 frame crossings, cuts never walked; 23 one-way, 5 deathtrap, 2 maze, 1
    special), 50 in tests/golden/vertical_ways.json, the open queue: 17 far (over 3 cells apart: the solve never pairs them), 11 space_edge
    (one room in a miniature: the solve sees a crossing), 10 storeys (7 stacked the wrong way round, e.g. 13751 under
    13754 by 4.6, 111539 under 111540 by 9.2; 3 under half a storey: two Moria stairs 1.6, 102491 2.13), 4 built (open-air stairs left for a space that does not
    exist: 11427 Castle Wall/Battlements, 102492 quay, 104453 delta under a bridge, 11574 Tharbad stair), 4 same_cell (house
    instances with both rooms in one cell), 2 cellar, 2 solved_low (807 shaft flat; 119221 ledge at 0.98 of 4.6).
    7027/7051, 6465/6464 and the castle stack are held. Fix from the queue, then `tests/accept_golden.sh vertical_ways_smoke`.
  - **Package 1 in** (readings-p1-heights, 2026-10-10): the queue 50 -> 17 by rules (CHANGELOG): storeys held to their
    ways, built stairs raised in place, far ways paired, steps inside miniatures drawn, ways between a miniature and its
    frame stood apart, an overlay's ledge at least MIN_DRAWN_STEP. Left: 7 storeys (a chasm loop 111539; across a nested
    miniature and its frame 13324, 17481; Moria 37868, 38016; world 543, 102491 now -0.09), 6 far (joined along the
    ground, or indoor kinds), 2 cellar, 1 same_cell (3141, two miniatures in one cell), 1 space_edge (112324). No bake
    needed. Open: pictures; the seam 107120|108045 (elevation_smoke KNOWN_SEAMS, older than package 1).
  - **Package 6's bake (2026-10-10):** the queue 17 -> 15: 111377|111428 (Emyn-nu-Fuin) and 9575|9513 (the Northern
    Anduin Vale), both far, now counted one-way on the readings' land (golden accepted, its own commit).
- **1.1 The rest of the spaces in the editor** (F M · U L · I L · C S). Built 2026-09-30 (docs/geometry-editor.md,
  "As built (1.1)"): the Spaces section lists the spaces near, nearest first, with their facts and the turned-down
  ones marked, a click running `sselect ID`; the room menu has Add to space and Take out of its space, running `sadd`
  and `sremove`. Left: looking at both in a real window; Name, Door and the footprint have no Put back (`sreset`
  takes the whole space).
- **1.4 Hand-drawn footprints for places stretched in place** (F H · U M · I H · C M). Fornost and
  the Blue Mountains city are hand instances now (found 2026-09-29, 1.18), no longer stretched in place. The tools are there: `snew` over the
  place's rooms, then `ssize` and `sset` give its footprint a size and a place, and its scale follows
  (README, "A miniature in exactly one room"); a footprint reaches 16 cells from its door. What is left
  is doing it for each place, as a script (`mrun`), and looking at it. `docs/geometry-review.md` 3.1
  and 3.5 propose rooms as rectangles and a solver that lays a selection out in a box instead.
- **1.5 Raise and lower rooms in the editor** (F H · U M · I M · C S). `mraise U|off|auto` and the Rooms
  section's Elevation field, which says why the room has its height, are built (2026-09-28 and 2026-09-29). Still
  missing: a handle to drag the height.
- **1.6 Review views for geometry** (F H · U H · I H · C M). Built 2026-09-30 (`mview`, the panel's Review
  row, docs/geometry-editor.md "As built (1.6)"). Left: looking at it in a real window, `mview` in `mhelp`,
  and measuring the jumps and far rooms faster (about 1.5 s of every step's layout while those views are on).
- **1.8 Bulk edits for geometry** (F H · U M · I M · C M). Built: undo and redo over every geometry step, a
  selection that moves and rises together, `mrun` and `mplan` in the game, `madd`/`mdrop` for the room you stand in (2026-10-03), and `tools/geo.gd` from the shell (plan,
  apply with a journal, undo, query, re-key, render, `normalise`, `relax`; docs/geometry-ops.md and
  `docs/room-rectangles.md`, "As built (relax)"). Still missing: the dragged box in the editor; rejecting every
  space of one rule in an area; a geo command for `spaces.gd rooms`, which `tools/world_bake.py` runs, before the
  deprecated wrappers `tools/spaces.gd` and `tools/elevation.gd` can go.
- **1.9 Special locations in a room's frame** (F H · U L · I M · C M). The player's, group's, mob
  rows', keepers' and ways' places already move like props. Still missing: moving the wall slots and
  the edge band, and explorer mode's set of special places.
- **1.10 Frame-aware consumers** (F M · U M · I M · C M). Editor positions are floats, but
  MapWindow, MapHorizon and the horizon view still assume MMapper's integer cells. The horizon uses
  cells, not frames. Move them onto `MapLayout` frames as spaces and moved rooms appear. The
  minimap stays on MMapper's grid on purpose.
- **1.12 Long rooms: what `msize` left** (F H · U M · I M · C M) *user asked, 2026-09-26*. `msize W H` and, since
  R2, rooms as rectangles of any size in quarter cells are built (`docs/geometry-editor.md`, "A room's size").
  Left: the hills of a sized room of hill country are drawn stretched (`MapTerrain.relief_of()` spreads a room's
  nine heights over its whole rectangle; read from the code, not seen).
- **1.13 Visual checks after the rendering overhaul** (F H · U H · I H · C M) *user asked, 2026-09-29*.
  `docs/visual-checks.md` holds the user's standing rules and the place-by-place adjustments and complaints as
  numbered checks, each with where to look, what passes and an off-screen capture command (`geo render`, xvfb
  only). Where two entries disagree the newer one wins, so keep it tidy whenever it is used (merge duplicates, drop
  what was superseded, date what is kept); a regression found goes into a test where a test can see it. The first
  run (2026-09-29 on `bfb228b`, off screen, the user's overlay; the line under "Runs" in the document) gave FIX.17
  to FIX.22, each with a CHANGELOG entry since (FIX.20's remainder is its own item). Left: run it again, off screen
  and then on the real screen with the user; add the capture views to `NAMED_VIEWS`.
  (check: whether FIX.17 to FIX.22 all hold on today's main, and whether `NAMED_VIEWS` in `tools/world_capture.gd`
  already covers this document's views; 94b3689 named the review's views there.)
- **1.14 Snap to the neighbours' edges** (F H · U H · I M · C S) *user asked, 2026-09-29*. Built 2026-09-29
  (`docs/geometry-editor.md`, "As built (1.14)"; `editor_smoke`): after the quarter snap a facing edge within 0.15
  cell (`GeometryEditor.EDGE_REACH`) snaps flush, for a drag and for a corner handle's two sides, not with Ctrl.
  Unverified: with the mouse in the explorer.
- **1.15 The land's mask at quarter cells** (F L · U L · I L · C S) *user undecided, 2026-09-29*. R2c marks
  the land's room mask at 2 texels a cell (`WorldTerrain.MASK_TEXELS`), so a quarter-cell edge gives way to
  the land at the nearest half cell. 4 texels follow the editor's quarter snap exactly, at four times the
  texture (about 13 MB with mipmaps, from 3.3) and more time per level (about 60 ms today at 1, 120-160 ms
  at 2). The wandering lines hold up to 4 texels a cell (R2c note). Do it if a quarter edge is seen wrong.
- **1.16 What surrounds an instance** (F H · U H · I H · C L) *user asked, 2026-09-29*. Built 2026-09-29
  (`InstanceSurround`, CHANGELOG): never black; the surround follows each room's own sky, rock with a face
  underground and the anchor's land outdoors; a room that looks out shows the real outside as seen from the
  instance's anchor, by a hand entry for each such room rather than a rule (four Moria rooms so far). It must read
  right from the orbit camera above and in first person. Left:
  - the eagle's room is not known (the ledge and the peak of Zirakzigil are candidates);
  - the view below is a flat map of tiles (the land's relief is not drawn there);
  - the peak and the ledge keep the region's underground sky;
  - the rock still shows facets from the orbit and the far rock is plain; the ground has no texture of its own;
  - first entry into Moria's biggest storey costs 48-84 ms of gathering and the rock appears about a second later
    (check: measured before the surround became JobQueue's first client, architecture 1.7; in Bree on 2026-09-30 it
    was 20.8 ms of gathering and 4.8 ms of taking the mesh up, once per storey entered);
  - open-sky instances with much ground unseen;
  - the look-out view is clipped to its wedge by patching the distant map's and the horizon's shaders at runtime,
    which breaks quietly when those shaders change (guarded: no view is drawn if the patch fails); the advice was a
    wedge uniform in `horizon.gdshader` and `horizon_relief.gdshader` instead;
  - a look-out room loses its whole wall on that side, where a window or an arch would read better; the cliffs
    either side of the wedge are near black.
  - State 2026-10-02: the user wants instances' outdoor parts drawn as outdoors (the Old Forest: relief, the surround taking the nearest open room's ground, mazes not as a tidy grid). Design open, no owner since followups was archived.
- **1.17 What R2e left on rooms smaller than a cell** (F H · U M · I M · C M) *2026-09-29*. Built 2026-09-29
  (`docs/room-rectangles.md`, "As built (1.17)"; `floors_smoke`, `roads_smoke`): one height per shared side by
  point, grounds blended by the rooms' rectangles, the land along part of a side and round a diagonal corner, roads
  fraying into the land. Left: seen only off screen on two Hobbiton setups (check E1 of `docs/visual-checks.md` is
  the one to run again there); rooms of whole cells changed where a road leaves with nobody across and at diagonal
  corners, not captured elsewhere; hills on small rooms are read by point but not shaped to agree along a side;
  more than two land stretches a side or 15 rooms round one are not handled; the shared side agrees at mesh
  vertices only.
- **1.18 Big places as instances** (F H · U M · I H · C M) *user decided, 2026-09-29*. In the user's words:
  "bigger cities should be instances. Bigger cities, bigger zones, or heavy underground zones. All should be
  instances. If there are miniatures in them, they can be parts of that zone." Built 2026-09-29 and 2026-09-30 as
  hand entries (`data/overlays/spaces.json`, `docs/local-spaces.md` "Big places as instances",
  `tests/big_places_smoke.gd`, CHANGELOG): Fornost, the Grey Havens, Weathertop, Moria as one frame with its storeys
  on the levels their ways give, Emyn-nu-Fuin's forest plain in the world, Rivendell with the Last Homely Home's
  core and the player homes at full size, and ten of the larger caves. Left, each for a decision or another package:
  - **Moria's storeys**: where MUME's ways contradict each other (Obsidian Stairs 37523 up to the storey Lore
    Stairs 37256 go down to) no level fits every way; those rooms keep the level the vote gives, and a hand
    `position` entry is the remedy for any the user points out on screen. Not looked at in the game.
  - **Emyn-nu-Fuin** *user*: the Blackened Outpost with the Roughly-hewn Tunnel under it is one instance (25 rooms);
    the cave systems are separate instances today (the Nether Route 33 rooms, the Black Lake caves 27, the orcs'
    barracks 26, the Den under the Hills 12, the Morass valley's river in `patch:mume:7602225`). **Whether they are
    one instance or many, the user will sort out later** ("Not sure if its one or many instances. I guess I will
    have to sort out later."). The land (`data/world/`) was baked with the plain's rooms left out; bake again.
  - **Rivendell**: Magnolia's house, up from the Patio, is not stacked over it (it stands a storey up at MMapper's
    place). The Northern Entrance's homes stay the rules' miniature.
  - **Angmar** (74 rooms, hidden, not drawn) is not decided: an instance if it has a way in.
  - The map report lists the candidates by the rule (R4, "Instance candidates": 67 with the user's overlay,
    Rivendell first); `sdraw instance` makes one an instance.
- **1.19 What the geometry evening of 2026-09-29 left** (F H · U M · I M · C M). Each small, found in that
  night's packages; `docs/history/handover-2026-09-29.md` (the geometry evening) has the context.
  - **R5b's remainder** (`docs/room-rectangles.md` section 5; R5a and R5b's P1 to P3 landed 2026-09-30, "As built
    (R5a)" and "As built (R5b)"): the deletions (the stretch basis, `_claims`/`_touching`, counter-scaling, the
    sixteen-cell reach, the miniature root's scale) and roofs and lids on rectangles (a group's houses have none
    yet), both folded into R.1; a dark gap about 0.1 by 0.2 cell north-east of the Inn Stables in a grouped Hobbiton
    (its cause is open: the mask by rectangles moved nothing there); Hobbiton's relax bar is still not met (freed
    it did worse, so the held solve is kept); the docs step for R5b's deletions (`docs/local-spaces.md`,
    `docs/geometry-editor.md`, `docs/room-rectangles.md`); and moving `docs/geometry-review.md` to `docs/history/`
    waits for the user's word *user* (later, once R5b has landed; `CLAUDE.md` cites it).
  - **R3's new jumps**: 120 ways between a miniature and the rooms round it that are neither beside nor walked,
    plus the Tube's 14; by place and likely cause in `docs/tasks/survey-r3-jumps-by-place-2026-09-29.tsv` and
    `survey-r3-jumps-all-2026-09-29.tsv` (the big places of 1.18 have changed some since).
  - **Emyn-nu-Fuin's door** (111647 north) now stands as a lone timber frame between boulders: better than
    the grey box, still a door to nowhere; a gap in the rocks with no frame may read better.
  - **Left by the terrain package of 2026-09-30** (RC MMapper; the user: "Land now", the rest later):
    Top of the Downs (118020): the way down (118026) now stands out of the slope as a tall stairwell shaft
    where a rock face used to hide it; the far slab of High in the Downs (118024, raised 3.1 by its words) is
    a raised-room face (the scarp rule); the cave massifs' brow along a room beyond still follows the cell
    side (RockMass may not cover more than 4.4 of that room's floor); knolls still gather near cell corners
    (the only ground clear of the rooms' level discs); a small dark patch by the Nen-i-Sul stair: the east bank 5024 falls about 4.8 in 1.2 units from the deck's
    height to corners held at the water (corner_height() and the held sides, not abutment()).
  - **The dry bridges** (parked by the user until after the refactoring, 2026-09-30): about 25 bridges stand
    over flat dry land with nothing under the deck (the survey: `docs/wip/bridge-river-survey.md`, list B1). The user's rule: draw what the words say under the deck, across it --
    a stream or brook, a dry gully or fissure, a moat for a drawbridge; a small dry dip where the words say
    nothing; join nearby water where it is close (21517, 15549, 875 stand beside their water).
  - **Left by the review and the land packages of 2026-09-30** (no owner; the terrain faults of
    `docs/review-2026-09-30/report-part1.md`): rooms smaller than a cell keep their hills to the land (T11); two
    underwater pairs still differ in flow; about 1,000 points where the room's floor is more than 1 under the land
    at the cut (T2's lift/land mismatch); T5b/c. T8 landed on 2026-10-01 (`road_partner_styles`; CHANGELOG): a road
    goes over to the style of the room across within 4.5 units of the side; left of it: a street into a track at a
    town's edge and the first-person look are unseen (*screen*), and the land's roads still have one colour for
    every style. T6 landed on 2026-10-01 (`slope_light.gdshaderinc`,
    `tools/slope_light_probe.gd`; CHANGELOG); the cap of the land's sun normal is closed: the user chose 40° on
    2026-10-01 (it was 30°), the step now 0.38 %, 0.73 %, 2.70 % at 15°, 30°, 40° on Forward+ and 0.45 %, 0.71 %,
    2.96 % on Compatibility. Left of it: a slope steeper than 40° still steps (27 % at 50°), a room's road is not
    hill-shaded while the land's is, and the look at dusk and at night is unseen (*screen*). Also: indoor
    light by zoom; the Bree survey draws.
  - **Left by the bank seams package** (2026-09-30, CHANGELOG): Lórien's own block (477 rooms) keeps an outline of
    whole cells from afar, and its rivers take its gold: a region's `ground_color` fading over a few cells, and taken
    by water only where the region asks (Moria, Mirkwood and Dol Guldur tint water on purpose), belongs in
    `MapOverlay.resolve()`. Where the land's own line meets a river's floor near a corner the land stands over the
    floor (2401 and 2402), a height step of the review's T2.

## 2. Getting the map into a proper state

- **2.1 Fix the remaining jumps by moving rooms and adding local spaces** (F M · U H · I H · C L).
  About 800 room pairs still need an exit line once every candidate space exists (2,117 before
  any), and 117 of them can be fixed by moving one room or closing a stretched corridor. The hot
  spots:

  | Place | Lines |
  | --- | --- |
  | Mirkwood's edge | 45 |
  | The Lórien flets | 37 |
  | Mithlond | 27 |
  | The Carrock | 26 |
  | The Tower Hills | 24 |
  | Dunland | 23 |
- **2.1b Fornost: no jumps between its main rooms** (F M · U H · I H · C M) *the user, 2026-10-03 (live test)*: the
  city of Fornost must not have jumps (exit lines) between its main rooms, for example 102568 to 102569. Build
  miniatures and scale the dense parts, but let the main rooms (the streets and squares a player walks) flow one into
  another, as a walker sees them. Ways: a local space or miniature per quarter, scaled to fit; the path rules (R.6) for
  what remains a cell or two apart; Pandora's layout if it has Fornost's rooms (plan doc 2.9). Today's state: Fornost
  is one frame built whole (big places, 1.18, cap 289 as the user chose); count its remaining lines with
  tools/path_rules_report.gd and tools/map_report.gd first, then fix, with pictures for the user.
Done as hand data 2026-10-04 (tools/place_by_hand/fornost.json), then redone 2026-10-04 after the user's redo below: no street room stretched, the sections moved together, inner rooms squeezed into half and quarter cells; details in docs/history/todo-done-2026-10.md
  - Open questions: are the long street rooms (five cells for Arassuil's Way, Narrow Alley's four, Arnor Lane's
    five) the look wanted, or should such a stretch be several cells of one street drawn as one? Are the half-cell
    squeezes (the City Council beside the alley, the Arcade of Shops, the Pile of Rubble) acceptable?
  **Redo the jumps' fix, 2026-10-04** *the user, screenshot at Narrow Alley (#3918)*: the overnight pass closed Fornost's
  jumps by stretching street rooms over the empty cells (Narrow Alley over 220..221,-6..-3, Arassuil's Way over
  215,-5..-1, Arnor Lane over 221,0..3). Better than exit arrows, but the user: "they could be either fully avoided or
  less applied. There is space between the two sections. It is possible to squeeze the inner rooms a bit more, if
  needed and gain some extra Y space". So: move the two sections together (shift whole blocks across the empty space
  between them), squeeze inner rooms where a block does not fit, and keep the streets at one cell per room; stretch
  only where nothing else works, and list those. Same data layer (tools/place_by_hand/fornost.json).
  **Both ways** *the user, 2026-10-04*: the Fornost cases are general; fix the rule or drawing code that produces them
  and also move the actual rooms as hand data where that applies.
  `geo verify --area=Fornost`: jumps 5 → 5, exit lines 9 → 9, none between main rooms (left: inside the rule houses
  3898/3932, 3906/103261, 3926/102616, inside Minas Brethil 3764/3769, the one-way 3987/3988). No cell of Fornost
  partly covered, no rectangles overlapping (.probe strips check; the three "small buildings" inside their rooms
  aside). verify counts 3 cells "claimed twice, a room under a footprint": cells a room and a footprint share side by
  side (the library and the alley, Ticar's house and the Post Office and Bakery), not overlapping. Still stretched:
  Animal's Court (3857, 1 x 2, from the first pass, not one of the three named). Unseen: no picture.
  - **2.1c Both ways: the rule behind the stretches** (F M · U M · I M · C M): the layout keeps MMapper's cells for a
    town frame; nothing moves a section of a town together across the empty rows between it and the next one (here
    Guild Street's quarter four rows north of the market and Arnor Lane's eight), so the first pass stretched street
    rooms over the gap. The code fix: a towns-pass step that shifts a section joined to the rest by one street exit
    across empty rows until the exit meets, squeezing the side rooms that then share a cell into halves or quarters. (F H · U M · I M · C M), for example Tharbad's
  20 rooms outside its walls.
  - State 2026-10-02: largely covered by S-18 ("keep instance internals together": 33 multi-piece merges and 33 pockets, accepted by the user, held for their look on Architecture's branch).
- **2.3 142 clusters on another level reached only along the ground** (F M · U M · I M · C M) need
  ramps or raised rooms.
- **2.4 154 storeys a space cannot stack** (F M · U M · I M · C M): two rooms on one cell, or
  up/down loops that do not close. Lay them out by hand once rooms can move.
- **2.5 358 rooms far from all their neighbours** (F M · U L · I M · C M); only 3 can simply be
  moved.
- **2.6 Local-space rule follow-ups** (F H · U M · I M · C S-M each), in
  `src/world/space_rules.gd` and `local_space_root.gd`:
  - 8 cases where nesting would take a place's only way in. The survey counted 52; they were not
    reconciled one by one.
  - 166 miniatures entered by stairs are drawn only from the entrance storey. From the anchor's
    storey only a stairwell marker shows.
  - A space whose anchor room is raised draws its portal at the unraised floor.
  - Seven parts of ten rooms stay in the world.
  - The kind (cave, tower, house, keep and so on) was checked for only a few dozen of the 776
    spaces.
- **2.7 Raised-room follow-ups** (F H · U M · I M · C S each), in `map_elevation.gd`,
  `room_ways.gd` and `map_room_view.gd`:
  - The rock face under a raised room reads as a flat dark band; build it from the varied rock-bank
    pieces and the rock grain.
  - Diagonal pairs, and pairs 2-3 cells apart, are raised but keep a storey-tall way in the corner.
  - Sloping town fronts are not lifted, unraised steps get no line, and the crowd does not follow
    the slope (7.5).
  - Room 7581's words say its staircase "has long since collapsed", yet a whole stair is drawn
    (`room_ways.gd` reading the words).
  - Tree platforms are simple.
- **2.8 A continuous stairwell in stacked towers** (F H · U L · I M · C S). The stair climbed
  stands in the south-east corner, while the hole arrived through from upstairs is in the
  south-west.
- **2.9 Sky and lid classification** (F H · U M · I M · C S-M) *user for the review*:
  - The light rule moved these rooms under rock; a player should check them: 111188 A Narrow Ledge
    over the Bruinen, 111186 On a Graceful Bridge, 13361 Gilded Suspension Bridge, 114395 Guards'
    Office (Rivendell), 16158 Canyon Floor, 13756 Inside a Wooden Lift.
  - The 52 sealed-pocket rooms moved under rock include some that are not dwarven: Tharbad's "Bear
    Market" and "Classes Circle" group (6 rooms), "A Natural Garden", "Mangkubumi's Garden", and
    "Side Street" and "End of a Small Alley" (117725, 117726). An overlay `sky` puts any of them back.
  - 126 of 879 house lids stand beside underground rooms. In the Blue Mountains city these include
    42 and 81 Trader's Way, 78 Guard Barracks, 85 An Inlaid Stone Walkway, and 102654 (no reason
    recorded). The sealed-pocket rule in `sky_of` only catches rooms that would otherwise be OPEN,
    so the city's open rooms need classifying first; then recount.
  - A sky edit that bypasses `reload_visuals()` leaves the neighbours' pocket answers stale.
- **2.10 Buildings the rules miss** (F H · U L · I L · C S). Bree's Mess Hall, its 27th interior,
  is not housed because the rules see no street; set the overlay's `building` field by hand. Look
  for similar cases.
- **2.11 338 exits with no target, flagged UNMAPPED** (F L · U L · I L · C S).
- **2.12 Terrain heights from a Middle-earth heightmap** (F M · U L · I M · C L) *other session*.
  Heights are relative, and playability comes first. The data is downloaded in
  `/home/db/mume/assets/downloads/fetched-2026-09-25/`, with its licences still to check (A.3).
  Phases 1 and 2 are built (docs/world-surface.md, the "MUME map elevation and Tolkien overlay"
  session): the bake (`tools/world_bake.py`, `data/world/`), the land around the rooms
  (`world_terrain.gd`), the distant map and the horizon standing on its heights, and since 94bc72b
  (2026-09-26) the rooms around the character standing on the surface too. Next: phase 3, the
  horizon from the surface (the surface with a lift that grows with distance, or the horizon's own
  ridges; see 5.7); a look on the real screen and the Intel GPU. Raised rooms are separate and
  finished.
- **2.12b The world surface, phases 4 and 5** (F M · U L · I M · C M each), from
  docs/world-surface.md, "Phases ahead":
  - Phase 4, the tools: the matching points and hand heights in the editor, as the geometry
    editor's frames arrive (1.10), and the fit's report by region.
  - Phase 5, MUME wins near its rooms: fade Arda's rivers and roads near MUME's own, and draw
    MUME's.
- **2.13 The filler** (F H after sections 1-2 · U M · I H · C L). Paused until the geometry is
  there. It fills empty cells from the terrain around them, per frame (`layout.beside()` and
  `near()` in that frame only):
  - what it builds: the backs of buildings in towns, denser growth or hills outdoors, water, a rock
    massif by mountains, solid rock underground;
  - rules: never walkable or pickable; small enclosed holes are filled whole, large regions only in
    an edge band; the editor gets a hand `fill` override; in explorer mode it builds only beside
    known rooms;
  - the numbers: 7,821 cells vacated by space members (70 of them holes among world rooms), 294
    enclosed holes, and two regions of 6,154 and 10,291 cells (the unmapped middle of Eriador).

  The plan is in docs/local-spaces.md, "Filler for empty cells", phase 3.
  The user (2026-10-01): forest was added where it's due only a little (near Mirkwood's north edge); the filler
  should add much more terrain around the map, forest where the land says forest. And standalone rooms should not
  happen: a room alone in the open is integrated, as a squash, a miniature or an instance, by its area and kind.
  A survey first (how many standalone rooms, of which kinds, where, and where the forest stops short), then a design.
  What the filler should look like (the user): next to the map, the same terrain rendering as the rooms, no walls or
  buildings, about 4-5 cells wide, then fading slowly into the terrain from the baked image. Mountains need the
  renderer improved first (R.2 L4, the Pandora package's "our mountains").
  The user (2026-09-30), at Old East Road (5465), an empty cell ringed by its neighbours' hedges: "This
  quare could be a nice natural forest path": an enclosed hole outdoors may be drawn as a grove with a path
  through it rather than dense growth (still never walkable).
  - **First slice built 2026-10-11: the forest band past the forest rooms** (branch forest-band; design note
    storage/designs/forest-band-2026-10-11.md). The user: "Currently when you come to the border of the forest, you see
    a plain. Only the areas with rooms have actual forest. I want at least some 3 rooms of forest around our foresty
    areas to be also filled with the actual trees, not just marked as such, so that the feeling of the forest stays."
    His answers: (1) 3 cells solid, thinning to 5 on the normal tier (near tier band 3, far tier band 5); (2) the big
    five now: Mirkwood (Southern Mirkwood, the Old Forest Road, Emyn-nu-Fuin, Dol Guldur), Fangorn, Lorien, the Old
    Forest, the Trollshaws, the other woods later; (3) hills inside forest areas thin trees, mountains and steep slopes
    none; (4) retire the old one-ring skirt (keep it only for woods without the band if that left them bare).
Built (rule `ForestBand`, window node `MapFiller`, a `filler` block per region, forest ground under the band; census within 3 cells Mirkwood 1,777, Fangorn 395, Lorien 316, the Trollshaws 137, the Old Forest 216; tests/forest_filler_smoke.gd); history in docs/history/todo-done-2026-10.md
    - **Next:** the other woods (census 4,479 cells within 3): a `filler` block each, after the user has seen the
      five. A hand `fill` override for exceptions (design item 5) is not built. The cells a portal space vacated are
      filled where they are band (the Old Forest); the other vacated cells and holes are the filler's next slices.
    - **Open questions:** how the band looks in the game (seen off-screen by no one yet): look at 114098 Falling Ridge
      (Mirkwood), 18574 Profuse Underbrush (Fangorn), 21872 Among the Flowers (Lorien), 5981 Wooded Hills (the
      Trollshaws), 118057 Brushwood (beside the Old Forest's band) and 6147 Low Forest (a wood beside hills).
- **2.14 Most indoor places as local spaces of one cell** (F M · U M · I H · C L) *user*. Your idea
  of 2026-09-26, not to start yet: draw a building, a cave or a tower from outside as a portal on one
  cell, with its rooms in a space of their own, instead of laying them out in place on the grid.
  That would take many of the grid's troubles off the map: jumps and stretched places, buildings
  and caves meeting the land's heights, walls where two spaces meet. It needs more kinds of portal
  first. Research before building: which kinds of indoor places MUME has (cave, mine, barrow,
  tower, hut, house, inn, shop, guild, temple, keep, hall...), how a place's rooms say which one it
  is, and what each looks like from outside. The portal models today are tower, dark tower, gate,
  cave, house, hut, stair, shaft, door and path (`MapLayout.ICONS`). Then decide together which
  groups become one-cell spaces. With it, a flag per space for whether the world outside is drawn
  while you are inside (a cave with a mouth onto a valley, against a sealed dungeon). Done
automatically on 2026-09-26: caves, mines and warrens as their mouth, one-room caves and houses, small buildings as miniatures, and perches squeezed into their foot's cell (history in docs/history/todo-done-2026-10.md).
  Next, by hand or together: moving rooms where the conversions leave the geometry wrong. Still open
  for perches: the editor cannot pick the props of a perch or its foot while the body stands there
  (it looks for the window's room views, and a miniature's are its own), and a tree-top stands on a
  plain face like any raised room rather than up a trunk.
- **2.15 Rooms up in a tree drawn as a tree** (F H · U M · I M · C M). Asked for on 2026-09-26 with a
  picture of Up in a Tree (#1119, FOREST, one way down to 884). Built 2026-09-26 and 2026-09-30 (CHANGELOG;
  `MapRoomView.build_tree()`, `build_tree_ground()`, `raised_up_a_tree()`, `climbed_into_tree()`): a trunk, boughs,
  a deck and a crown that opens when the camera looks down, for rooms named as a tree's top, perches of the `tree`
  kind and any forest room reached by a way up from a forest room; the overlay field `up_a_tree` in
  `data/overlays/readings.json` comes before the rules. Still open:
  - the forest floor under a raised tree is a patch in the room's ground colour with straight edges
    along its cell, in the hole the land leaves there, not the land's own ground;
  - under a flet a storey up the land gives way under the storey drawn, and the trunk goes down into
    that hole; the ground's room under it is not drawn from up there;
  - from the orbit camera the crown is the dark woods' dotted veil over the deck (about a tenth of it
    left near the character); a better see-through, or leaves drawn only round the rim, is untried;
  - indoor tree houses raised a storey (1983 In a Tree House, 109988) still stand on a face of leaves;
    rooms of the `tree` kind whose names TREE_TOP_NAME does not know stay raised ground;
  - nothing of it has been seen in a real window, only off-screen captures at noon; the props of a room
    up a tree do not know where its trunk stands (`MapProps.occupied()` reads the scatter batches).
  Related: 2.7's "Tree platforms are simple", 3.10's Lórien flets, and 2.14's perch note ("a tree-top
  stands on a plain face"), which this answers for perches of the `tree` kind.

- **2.20 Main roads and trails as the map's skeleton** (F M · U H · I H · C L) *the user, 2026-10-03*. "Make main
  streets flow uninterrupted. This is the geometry. If something does not fit, it has to be squeezed in: squeezed if
  1 room, miniature if more, instance if very crowded", and then: "the 6 applies to the general map as well. main
  roads, main trails. this is the skeleton the rest has to fit". After the towns pass (docs/tasks/town-placement/
  DESIGN.md, FIX.49-59), design and apply the same outside towns: detect the main roads and trails (ROAD/TRAIL
  terrain, named roads, MMapper's road flags) and the jumps and gaps along them, keep them running cell to cell,
  and fit what hangs off them by the rule above. Applied as data in the shipped hand layer, not as code rules. The
  1,772 outdoor ways up/down that lead to places of their own (DESIGN.md, outdoors) are part of this pass.

- **2.21 Up is up: places reached by a way up or down stand over or under their room** (F M · U H · I H · C L) *the
  user, 2026-10-03*: "In a rule space in general still should follow the same rules. Up is Up, not north west in a
  free spot. Places of their own may often as well be placed right below or in some cases also above the parent room.
  This is something I very often wanted to fix on the map." Beyond the towns pass: the 236 outdoor pairs inside rule
  spaces, and the 1,772 ways up/down into places of their own (docs/tasks/town-placement/DESIGN.md decision 8): lay
  each place's frame so its arrival room stands right under (or over) the room the way leaves from, as data; skip
  the terrain views (hills, trees, cliffs). Design it with 2.20; they share the detection.

- **2.22 Hand positions absolute, found.json a frozen base layout, stable ids on both paths** (F M · U H · I H · C M)
  *the user, 2026-10-04: "do it now first", before the other towns*. Today a hand `position` line carries `was` (where
  the rules put the room) and is dropped as stale when another session's layout change moves that spot; and since the
  roofs' drift found.json's stable space ids (`house:mume:12152538#2`) differ from derive()'s fresh names
  (`...>mume:14255554`), so found_equivalence_smoke fails (known-failing since P1's landing). Wanted: a room's hand
  position always wins (a mismatch becomes a report line, not a drop); found.json is the rules' answers frozen as data
  (re-run only on purpose, with review), and the ids are the same whichever path lays the map out. Design with a short
  Fable check, then one agent; docs/r4-found-layer.md is the current design.
  Done 2026-10-04 (docs/tasks/geometry-data/DESIGN.md): a `was` mismatch applies the hand and is noted in
  `MapLayout.base_moved` (map report, `geo verify`, the editor's mstale); found.json's answers are read whatever the
  layers say ("layers changed"), the live area only with `Options.live_edits` (the editor's relayouts); derive() adopts
  found.json's ids (found_equivalence_smoke passes again). Left: the design's new fixtures in layout_pipeline_smoke
  and local_spaces_smoke were not added (base_moved is covered in overlay_keys, map_report and room_moves smokes); two
  hand frames in world_overlay.json name `space:mume:813650`, which no layer defines.
**Left (2026-10-04):** the found tool's migration guard reported 3 differences once a hand rejects rule spaces (history in docs/history/todo-done-2026-10.md).
  **Closed 2026-10-08 (FIX.88):** they are not differences any more: the tool's reference binds the hand's statements
  as a load does.
- **2.23** done 2026-10-04: the outdoor single rooms stacked, Tol Eressea Wharf Reception's column freed; see docs/history/todo-done-2026-10.md
- **2.24 Arranging a squeezed place inside its one cell, by hand** (F M · U H · I H · C M) *the user, 2026-10-04: "This
  should be a controllable feature ... placing and adjusting position of the miniatures layout in the 1 room that
  squashed rooms take"*. When rooms are squeezed into one cell (a miniature or a stack: the Dusty Hall at the edge of
  Small Cobblestone Street, the yards and stables sharing one cell, the Elven Village in its quarter-size cell), the
  user wants to place and adjust that layout in the editor: move and resize the footprint inside the cell, and move the
  squeezed rooms inside it, with the mouse and the short commands (mincx/msetx...), saved as hand lines in the overlay.
  The geometry editor already has footprint operations (src/features/edit/ops_occupancy.gd, geometry_ops.gd
  footprint_now()); check what of this works today for miniatures and stacks, and add what is missing. Read with 2.22.

## 3. Props, doors and containers

  **Even sharing by default** *the user, 2026-10-04, Fornost's Guild of Warriors (#3898)*: the guild is a rule house
  (house:mume:2111468, 6 rooms over 4 storeys) drawn at scale 0.333 by fit, so the storey in view (the guild and The
  Entrance Hall) stands as two small boxes in corners of the cell, with empty paving and extra walls round them. The
  user: "There is a whole room of space for two small room, but they only take small corners? Why not share the whole
  space 50/50, save on the extra walls for less visual clutter". The cause: a miniature is shrunk uniformly by the
  whole building's widest extent over all its storeys (here 3 cells), so each room becomes a third of a cell at its
  MMapper offset. Wanted: the rooms of each storey divide the footprint among them (two rooms half each), keeping
  their order and joining sides, with one shared wall between neighbours; the hand can adjust it (this item).
  Answered by the user (2026-10-04): avoid arrows by squeezes, miniatures and instances; rooms put into one cell use all
  of that cell, so each storey fills the footprint on its own.
- **3.1 Doors by name** (F H · U M · I H · C M). docs/room-content-survey.md "Doors and exits"
  calls this "the next concrete step", near `MapPresentation.boundary()`:
  - concealment names (bushes, roots, boulder, tapestry, bookcase and so on) render as unbroken
    rock, foliage or furniture, with no frame;
  - only material names (woodendoor, stonedoor, irongate and so on) get a frame and a leaf;
  - trapdoor and hatch render as a hatch, and furniture names as that furniture.

Vertical ways already read door names; horizontal doors now do (2026-09-26 and 2026-09-30, `MapPresentation.door_family()`). The adra.xml door study (2,856 doors) and its family counts are in docs/history/todo-done-2026-10.md
  Still to do:
  - water and ice (a waterfall, a pool) and holes (a hole, a pit, a shaft, a well): still a timber
    door or a plank lid; a hole over a way down wants no lid at all;
  - an open door of the new families was measured by `doors_smoke`, never looked at; a coffin stands
    in for a stone sarcophagus; the lintel over a hanging in kit stone is a wall piece pressed flat;
    other furniture words (a statue, a fireplace, a throne, a bed) are still timber doors;
  - **Exit descriptions** *user asked*: MUME describes what lies each way ("look north"), and the
    words would say what a door or a side is where the name does not. MMapper keeps none. Read them
    as MUME sends them, keep them with the exit, and draw doors and sides from them.
- **3.2 Doors by flag** (F H · U L · I M · C M), from the same doc. Landed 2026-09-30 (CHANGELOG "Doors by
  flag", "A thin mist along the maze's edges", "Maze mist without seams"): a climb across a side is a scramble
  (`MapRoomView.build_scramble()`), a door nobody can block, break or pick and a secret from one side only are a
  slab of the wall (`dress_one_sided()`), a DELAYED door swings in 2.2 s, and RANDOM on all four exits (77 rooms of
  adra.xml) is a thin drifting mist low along the maze rooms' sides (`src/world/maze_mist.gd`). Still to do:
  - The mist was seen only in xvfb captures (V); it is unshaded, so at night it may glow; the two crypt/cavern
    rooms among the 77 get the same mist as the woods.
  - The kit has no roots: a wood's climb is fallen logs and old stumps. A climb out of water (190 sides) and the
    two through a cave's mouth were not looked at; a climb on a long side is scrambled on each of its openings.
  - A seamless or one-sided door stands flush only in a wall of rock, dressed stone or boxes: in a hedge, a bank or
    as a free gate on open ground (the gate under the Grey Stone Cliff, 14967) it keeps its ordinary frame. A
    one-sided door named for furniture or a hanging (the Noble's House tapestry, 4811) keeps that leaf, on the
    faces the words give it, and one of growth or rock in a wall is now a slab with a timber face on the far side
    (a stalagmite, droppings, a depression in caves): no stone face for those. A one-sided door has no words over it.
  - DELAYED is the swing's time alone: no sound, no grinding, no shake.
- **3.3 Gaps in door state and drawing** (F H · U M · I M · C S-M), in `door_state.gd` and
  `map_room_view.gd`. Landed 2026-09-30: a door swings away from the character (the body's room's copy into the
  room across, the other copy into its own room); a way MUME lists by a side the map walls is an open doorway in
  that wall while the body is in the room; a room built after its door opened is given it, the far side of a hatch
  included (checked), and a frame kept hidden while the body is in a space of it is drawn and shut with the rest.
  Still to do:
  - Only the body's room gets live state; every other door is drawn shut, as is every door when
    there is no session.
  - A door the map has but Room.Info leaves out (hidden or closed) is drawn shut. A way MUME lists that the map
    lacks opens only the side of a room of one cell (a long side is built by pieces that do not read it), and a
    way up or down the map lacks shows nothing.
  - The window builds the body's storey only, so the far side of a hatch is rarely built at all.
  - A hanging lifts into its own room and a hatch lifts, whichever room the body is in; a swing reversed while the
    body changes rooms jumps through shut.
  - One path is never exercised: the fallback when the cave pack is present but the dungeon pack
    is missing. (A hedge or bank holding a door is, since doors of growth and rock, 3.1.)
- **3.4 Ways up and down** (F H · U L · I M · C S each), in `room_ways.gd` and
  `data/props/ways.json`:
  - A way turned by hand swings round its pivot; the defaults fit the corner only.
  - Clearance comes from boxes, not shapes. Ways stand up to about 0.75 off kit rock where there is
    no seam spur, and 2.9 off boulder runs outdoors.
  - The two ends of a way disagree on its kind for 13 of 4,807 exits. Rope is rare (7) because of
    the word rules.
  - Exit positions placed by hand in personal overlays against the old pivot (5.6, -4.5; 6 × 4.3)
    now centre a footprint sized for the way's kind there *user to check*.
- **3.5 Containers** (F H · U L · I M · C S each), in `container_view.gd`, `room_contents.gd` and
  `map_playground.gd`:
  - The clickable containers and their menu (Look in, Examine, Open/Close/Unlock/Pick/Lock, Get everything and a
    Get per thing inside; CHANGELOG 2026-09-30) were seen only headless.
  - There are no momentary reactions such as the lid opening, a pick under way or a failed pick:
    `react_to_container` is a stub and `container_view._on_event` is `pass`. The interact clip
    plays when the command is sent, not when MUME answers.
  - What a looked-into container holds is listed in its menu only; no small 3D display of it.
  - A room container whose keyword is also a bag the player wears or carries (bag, pouch, sack,
    backpack, quiver) is reached by MUME in the player's own first: `get all bag` empties the
    carried one. `room.<target>` (as the inventory window's ground actions send) would fix it;
    corpses and chests are not affected.
  - After a get the listing is forgotten, so the menu offers only Get everything until the player
    looks in again; a quiet re-look after a get would keep it current.
  - Unlock hints: import powwow's `keys.pow` (143 entries) into `data/items/keys.json`, and offer
    Unlock when the fitting key is held.
  - On the XML path, a `look` followed by a move with no `<room>` element can keep a stale object
    list for one move. This is unlikely.
- **3.6 Props in the editor** (F H · U L · I M · C S):
  - A dragged prop follows the hill ground only after a rebuild.
  - A prop cannot be moved to another room.
  - Old baked overlays keep the room's words in `note`, with no origin; rebake them if wanted.
- **3.7 Props on the relief** (F H · U L · I L · C S). The pile of ground items
  (`ground_items_view.gd` `set_anchor`, y 0) is not lifted onto hills. Containers and notables are.
- **3.8 Retone textured props** (F H · U L · I M · C S). Pieces from the survival, castle, forest,
  graveyard and fantasy-town packs (tents, crates, fences, stalls, roofs) keep their own colours;
  `stall-red` and the survival crate stay warm.
- **3.9 Props that give light** (F H · U L · I L · C S) *user*. Fires burn now (`FireView`,
  `fire.gdshader`: flame, sparks, smoke, a still glow), but none of them lights what is round it;
  lamp-posts and glowing stalagmites keep their emission at 1.4-1.6. A fire's light on the walls
  round it would have to live with the Compatibility renderer's light limits (see 5.3); decide
  whether it is wanted, and look at the fires on the real GPU, by day, at night and underground.
- **3.10 Missing props and readings** (F H · U L · I M · C S-M each). From docs/props.md "Known
  gaps" and docs/room-content-survey.md:
  - Missing pieces: a bookshelf's books beyond their spines. The Grey Havens' and Avallone's quays get no boat
    afloat until their sea is drawn (the kinds that landed on 2026-09-30 are in docs/props.md).
  - A bridge that bends is drawn straight. An unread bridge with exits on three or four sides
    follows the axis with more exits, not the water. 19 bridge readings are unsure: the Tharbad
    road, the Old South Road and Shire causeways, the Fangorn and Mirkwood branch walkways, and the
    walkways of the Last Homely House.
  - A gate or door that the words put on one side is not a `sided` kind, as the archway is.
  - Room notes are read only for the herb they name.
  - The backlog of kinds, in order:
    - a pond apart from a spring, a winch;
    - the Lórien flets as room geometry, with the platform as the floor;
    - the ring-forts of Rohan and the Barrow-downs.
  - `survey_curated.json` is never loaded: merge it into `readings.json`, load it as a layer, or
    retire it *user*. Its notes waiting for windmill, chessboard and chain kinds can become props
    now.
- **3.11 Guild and shop dressing** (F H · U L · I M · C S-M), from docs/notables.md "Not yet":
  - Signs stand only inside the room, by a way in; none are on the street side.
  - Two keepers of one role share a spot.
  - In first person a crowd member can hide a keeper on the far side.
  - Seeded accents are not in the keeper's clearance list.
- **3.12 Props from item load flags and the town scatter are off** (F H · U L · I S · C S).
  FIX.23 (2026-09-29) switched off the props the load flags TREASURE, ARMOUR, WEAPON, EQUIPMENT and
  FOOD earned (a crate and a workbench per equipment room, a chest per treasure room, and so on):
  `loadflags_off` in `data/props/rules.json`. Turning one back on is taking it out of that list;
  worth doing only with a rule that reads the room's words too, so that a flag alone does not
  furnish a room. The town scatter the user saw ("wooden tables and wooden constructions ... not
  even editable ... sometimes they cover exits") is off too: `MapRoomView.build_town_props()` put up
  to three town-pack pieces (crates, a cart, firewood, a bench, a chopping block, hay, a ladder) at
  random in every CITY and INDOORS room, as plain meshes the editor cannot select, some in an exit's
  opening. `TownKit.STREET_PROPS`/`INDOOR_PROPS` are empty now; the pieces are kept as
  `STREET_PIECES`/`INDOOR_PIECES`. Bringing them back means seeding them as props (as MapOverlay does
  the region's accents), editable and clear of the approaches.

## 4. Variability on the map and world

- **4.1 The room grid shows in hill country from far out** (F M · U M · I M · C M). Hills rise at
  room corners, with valleys along the paths. Blend the relief across rooms, or move the crests off
  the corners. Where a closed side crosses a hilltop, the rock boundary arches over it; that was
  judged acceptable, but the user should confirm *user*.
- **4.3 Rock variety** (F H · U L · I L · C S). Done 2026-09-30, seen off-screen only (CHANGELOG "Every
  rock the packs have, in tones that vary"; `NatureKit.ROCK_POOLS`, `MapTerrain.rock_tone()`,
  `MapRoomView.bank_tone()`). Left: whether the tones and the textured packs' rocks beside the flat ones read well
  on screen *screen*.
- **4.4 Plain roofs** (F H · U L · I L · C S). Done 2026-09-30, seen off-screen only (CHANGELOG "Snow
  on the roofs"): every lid from the Fantasy Town Kit's roof pieces, the plain fallback in its covering's colour,
  and snow on a roof as a coat. Left: the land between the rooms takes no snow, so a snowy room's edge shows
  against it (W, "GroundCover never reaches the world-surface land"); and the EmacEArt pack's own hut roofs
  (`EA03_Village_Hut_Roof_*`) are unused *user*.
- **4.5 Water** (F M · U L · I M · C L). The rooms' water moves with its flow now (WaterFlow,
  terrain.gdshader); what is left:
  - The water lies level with its banks: no lowered water level and no sculpted bed, so a swimmer is
    lowered into an opaque surface rather than into a river standing below the bank.
  - The land's rivers between the rooms (world_terrain.gdshader) are flat, unshaded colour: they do
    not move, and they meet the rooms' moving water at a line.
  - Lakes lie still only by the spread rule (water on three or four sides); a lake the mappers
    flagged FLOW runs like a river.
  - The flow is blended between the corners of a room, so where a river turns hard the ripples still
    bend across a room rather than following the bank.
  - Seen off-screen only: the river, the marsh, the stream, the rapids, the River Bottom and swimming
    in first person. Night, rain, ice and snow on the new water were not looked at. *screen*
- **4.6 The renderer does not read the `biome` overlay field** (F H · U L · I L · C S).
- **4.7 Better nature assets** (F M · U L · I M · C S) *user*:
  - Retry Quaternius Ultimate Stylized Nature. Its Drive folder
    `1IV3bXHzkNvuNWFHPi4KPx-G4ghuxIuT-` answered "Quota exceeded".
  - The Stylized Nature MegaKit is on itch.io only, and it is not drop-in: NatureKit picks pieces
    by name in code.
  - The Fantasy Props MegaKit (CC0, 200+ medieval props) was never on a list.
- **4.8 Variety driven by the weather** (seasons, wind in the vegetation, cloud shadows) belongs to
  the weather session; see W.
- **4.10 The Shire's holes, what is left** (F H · U M · I M · C S each) *screen* for the looks. Built on
  2026-09-26 (`src/world/smial.gd`, `MapRoof.build_turf()`, `PortalIcon.build_smial()`):
  - Which houses are holes comes from their words and their size (`Smial.is_smial()`); check the
    Shire's houses one by one and give the wrong ones a hand entry (an overlay field for it is not
    there yet).
  - A hole whose door the map marks hidden shows its round door all the same.
  - A smial of more than one storey takes the hill over its top storey only.
  - The hill is smooth low-poly grass; a few tufts, a bush or a fence on it would help up close.
  - Seen only off-screen.
- **4.9 Mirkwood, what is left** (F H · U M · I M · C S each) *screen* for the looks. Built on
  2026-09-26 (`MapTerrain.dress_deep_forest()`, `palette_canopy.gdshader`, `MapLighting.under_trees()`):
  - Seen only off-screen. From above, the trunks under the opened crowns read as a bed of posts; the
    screen-door pattern of the opened crowns shows as a stipple far out. Ask before a look on the screen.
  - The cost was not measured: about 30 trees, five clumps of leaves and a few webs a room, in five
    batches (three kinds of tree, the dead ones, the leaves), and all of them cast shadows (P.10).
  - The eyes open for a few seconds in every 27 in about a third of the rooms; whether they are seen at
    all, or too often, is for a player to say.
  - The dark wood's look reaches FOREST, ROAD, FIELD and BRUSH rooms of the region; the river through
    Mirkwood and its rooms under a roof keep their own. The edge of the wood is as dense as its heart:
    the eaves could thin out towards the open land.
  - 2026-10-11: the one ring of trees past the dark wood's last rooms (TerrainDressing.dress_skirt(), skirt_owner())
    is retired; the forest band (2.13, first slice: ForestBand, MapFiller) carries Mirkwood and Dol Guldur on 3 cells
    solid and thinning to 5, past their rooms, the eaves thinning towards the open land as the user asked for there.
- **4.11 Variety on the map** (F M · U L · I M · C L) *user asked, 2026-09-29, refine*. "Variations
  and improvements on the map": better rocks (4.3), better cliffs (the rock face under raised rooms,
  2.7), better variation in how exits are drawn, and cities and places by culture, elven, dwarven,
  orcish and troll, where only the elven realms (5.9), the Shire (4.10) and Mirkwood (4.9) have items
  so far. Secrets too: hidden exits drawn as MUME hides them, and in Discovery mode shown only once
  found (3.2, 11.1, 11.3).
  - **Open questions:** which places and which of these come first?
  - **Region accents** (2026-09-30, the user's choice): scenery, not props; the **subtle** look
    (`MapProps.ACCENT_LOOK`) with a little variation per accent (`ACCENT_VARIATION`, from the
    height it was drawn at, so stable per room); no campfire, tent, target, flag or banner at
    random. The user wants the rest "more description driven": what dresses a room should come
    from its words (package 1, and package 3's ground looks) more than from the region's accents.
  - Package 1 of `docs/map-variety-plan.md` (description props, round one) landed 2026-09-29: rubble,
    stumps, hedges, reeds, bracken and heather, skulls, crystals and tools from the prose; the shops
    dressed by trade with a trade sign; barracks, training yards, temples, libraries and the guilds
    given more; an orc guild's black and red banner. +1,735 rooms with props on adra.xml. Not yet
    seen on the real GPU; the capture is off-screen (`docs/props.md`, "What the prose names").

## 5. Getting the looks right

- **5.1 A look pass on the real GPU** (F H · U M · I H · C S) *screen*. Nearly everything from the
  last rounds was seen only off-screen, through llvmpipe; V lists it. Ask the user, then go through
  it area by area.
- **5.2 Dark edges under rock** (F H · U L · I M · C S) *screen*. Done 2026-09-30 off-screen (CHANGELOG): the
  distant map and the land darken towards the rock backdrop, and the roof's backdrop is the rock's
  (`ROOFED_BACKDROP`). Left: a look on the real GPU (5.1); the backdrop on screen is bluer than `ROCK_BACKDROP`
  (0.14, 0.13, 0.12) itself, from the sky and the tonemap, which nobody has traced.
- **5.3 Light underground and at night** (F H · U M · I M · C S) *screen*:
  - Underground reads dim in every capture: a fill of 0.55 plus ROCK_BACKDROP (0.14, 0.13, 0.12).
  - Never seen: the pop at the lamp limit (32 lights, 8 per mesh in GL Compatibility), and the
    managed roofed lamps (LAMP_NEAR 24, LAMP_FAR 40).
  - Night outdoors with the lantern (falloff 1.4) was never looked at.
  - At a cave's mouth the world outside keeps the open sky's sun and the cave its own light
    (`MapLighting.ROCK_LAYER`, `rock_sun`), seen off-screen only. Under a roof the world outside the
    door is still lit as the room is.
- **5.4 Dark sight by race** (F H · U L · I M · C S) *user go-ahead*. `MapLighting.dark_sight` is
  set from the race (1 for orcs and trolls), but `DARK_SIGHT_AMBIENT` is 0 and nothing reads it.
  The plan is in the doc comment. MUME's night vision spell would come later, as an affect.
- **5.5 Shadows** (F H · U L · I M · C S) *screen*:
  - Floors and hills cast no shadow, which a low sun would show.
  - First person (reach 60) lost the far wall shadows through doorways.
  - The reach (1.8 × the camera distance) assumes a pitch of 0.8, so with the camera tilted towards
    the horizon far shadows end sooner.
  - Zooming out under rock turns the sun's shadow back on: at zoom 60, Moria goes from 64 to 1,316
    draws, and room 1 in the Blue Mountains from 103 to 1,326. Whether that is intended is for the
    user to say *user*.
- **5.6 Ceilings** (F H · U L · I M · C S each), in `room_ceiling.gd`:
  - Landed 2026-09-30, seen off-screen only (CHANGELOG): partitions and the building's wall at doorless ways, stone
    for a silent roof by the words, and between side-by-side vaults the rib and haunch (the user's choice in
    Moria's Central Gathering Hall). For the look pass (5.1).
  - Roofed ways (streets, bridges, decks, arcades; `MapBuildings.open_way()`) get no walls at their
    doorless ways; the reading is by terrain, name and a few words.
  - The partition rule's hand entry for the Loft and the Attic (`data/overlays/readings.json`) now
    says what the rule says; it can go when the overlay is next cleaned.
  - Beams join only between rooms of one name (others get a partition), of the same rectangle and
    scale; a room open to timber rooms both ways keeps its caps on the side its beams do not cross.
  - The reading of a silent building is by words (`STONE_BUILT`, `WOOD_BUILT`): 465 of 1,520 silent
    roofs went to stone on adra.xml, mostly Fornost, Angmar, Weathertop and the ruins on the roads.
    A hobbit farmhouse whose far strongroom is called a vault stays timber (the rooms' say weighs
    less with distance), but single words ("tower", "ruins") still decide a room on their own.
  - The shaft "rising like a chimney" over an opening onto the open sky was not looked at again;
    with the building's wall now standing there it should be gone.
  - Skirts were looked at in one room only (`ceilings_smoke` checks mixed wall heights since 2026-09-30).
  - The user's "one wall levitating" was not reproduced (every wall of about 250 built rooms
    stands on the floor). It needs an example room *user*.
- **5.7 The horizon, phases 2-6** (F H · U L · I M · C M per phase), from docs/horizon.md:
  - Phase 2, the level's own relief, is replaced by the world surface: where the rooms stand on the
    land the horizon's ranges are switched off (`HorizonView.set_ranges()`), and the horizon's
    relief from the surface is the world surface's phase 3 (2.12).
  - Phase 3, the described landmarks: Weathertop, the Tower Hills and their white towers, the
    Weather Hills, Bree-hill, the downs, Emyn-nu-Fuin, Orthanc, Dol Guldur, Tharbad's south gate and
    ruins; the treelines of Mirkwood, Lórien, Fangorn and the Old Forest; the Misty Mountains (242
    of 250 sightings agree). `landmarks.json` holds 2 of the draft's 30.
  - Phase 4, ranges inferred past the level's edge: the White Mountains, Carn Dûm, the gap in the
    Misty Mountains, the Emyn Uial, Methedras. Ered Luin's southern arm is done.
  - Phase 5, landmarks in the editor with their provenance. Its other half, a longer far plane for
    low orbit views, is done: the orbit camera's far plane is 12,000 (`CameraRig.FAR`), as the first
    person's is.
  - Phase 6, weather touches: low cloud on the peaks, distant lightning outlining the ridges,
    seasonal snow lines.
  - Known issues: Fornost's walls and city are plain grey blocks. Ered Luin's snow edges look
    faceted up close. Weather mist over the horizon was never captured. A sky edit to the current
    room reaches the horizon only on the next step, and changing whether a Fornost cell is outdoors
    needs a reload.
  - Decisions *user*:
    - confirm phase 1's values (the 8° cap, the ramp to 600, inferred ranges drawn, Fornost split);
    - decision 3, strict sight for ruins and towers and open sight for ranges, needed before
      phase 3.
- **5.8 Missing and stand-in models** (F H once fetched · U M · I H · C S each) *user*: see A.1 and
  A.2.
- **5.9 Models of their own for the elven realms and other places** (F H · U L · I M · C M) *user*.
  Towns and villages have theirs now (`TownModel`, 2026-09-26). Lórien and Rivendell keep the gate by
  hand: Lórien would want a grove of mallorns with a flet or two, Rivendell a house in its valley over
  the river. The rules' villages include a few doubtful ones (The Coastal Path, Gates of a Ruined
  Farm); a hand entry puts any of them back (`tools/spaces.gd --shipped icon <space> gate`).
- **5.10 Light sources** (F M · U M · I H · C L) *user asked, 2026-09-29, refine*. Staves, torches,
  lanterns and campfires carried or standing; a light snuffed or covered; rooms pitch black so the
  room cannot be seen; the lines saying light goes out or comes in (a player bringing a lamp); light
  from the sun or the moon; light that is only in the room (a lamp, a campfire, a fireplace). Joins
  3.9 (props that give light), 5.3 (underground and night), 5.4 (dark sight), 11.3 (carrying a
  light), W (`MMapper.Weather.State` light kinds) and the L line on `Room.Info` in an unlit room. The
  light lines are parsed in MMapper, like the affects.
  - **Open questions:** pitch black runs against the rule that nothing may darken or hide the map
    at the expense of reading it. Which gives way, and where: pitch black only in first person, or
    only for the room itself while the map around stays readable?
- **5.11 A grimmer, darker world** (F M · U L · I M · C M) *user asked, 2026-09-29, refine*. "Make the
  game more grim, dark", weather more grim, and better snow on the ground (only snow on roofs has an
  item, 4.4 and W).
  - **Open questions:** how grim and how dark, given the rules on a muted palette and on nothing
    darkening the map? Grimmer weather in what way: heavier skies, more storms, colder light?

- **5.12 A raised room's plinth as hard rock** (F M · U L · I M · C M) *user asked, 2026-09-30, screen*.
  `MapRoomView.build_plinth()` draws the rock under a built room standing over lower land (the Small Hut 7730
  and 6 others) as one smooth skirt. With PLINTH_WANDER 1.5, PLINTH_LEAN_WANDER 0.6 and PLINTH_BREAK 1.2
  (2026-09-30, the user's pick from side-by-side xvfb captures) it breaks up into vertical folds, but it still
  reads like a draped cloth rather than rock, and its top line can stand a little proud of the floor's edge.
  The user wants it rethought as hard rock: horizontal ledges or stacked boulders, and a rock texture whose
  grain shows (the mesh has no UVs yet). Two related notes from the user: the Small Hut itself will most likely
  be redone as a miniature inside its parent room, and the whole area east of it needs a thorough rework for a
  map that carries heights like ours.

- **5.13 Water, greatly improved: waves, movement, reflection** (F H · U H · I H · C M) *the user, 2026-10-05: "add TODO
  to greatly improve water, adding waves, movement, reflection"*. Rivers, lakes, the sea, the instance sea (SeaLevel,
  InstanceSurround), shallows, pools and fords: moving surfaces (flow along a river's course, slow swell on lakes,
  waves on the sea, breakers where the words name them, MAPEDIT.2's huge waves), foam along shores, banks, piers and
  hulls, and reflections of the sky and the land (screen-space or a cheap sky reflection, with a fallback for the
  Compatibility renderer and the iGPU). Muted and Tolkien-like, never flashy; readability over atmosphere (the bed and
  depth still read). Mind the performance budget (P.15) and the shader rules (srgb_in, to_output, road_hash, both
  renderers). The look needs a rendered round: ask before it.

## 6. Communication with MUME through MMapper

- **6.1 Packages still wanted** (F H · U M · I H · C M each; MMapper plus the client):
  - A typed target, or the N asked for, on `Char.Container`. The header "pouch (used) :" cannot
    tell two pouches apart, so a hand-typed `look in 2.pouch` lands on the first pouch's tab.
  - Object keyword lists (from identify or examine), so command targets are exact.
  - A short name for container lines. Without an `<object>` name, the panel shows the whole room
    line.
  - Fight lines:
    - others recovering from a bash (only the player's "Your head stops stinging." is parsed);
    - "Bash someone already bashed?";
    - "ZBLAM! X sends Y flying!";
    - "You feel a hidden presence".
  - Riding: the lines where riding starts and stops, and the rider/mount link if Room.Chars lacks
    it (*live* first).
  - An affects library: each effect's up, down and refreshed lines (start from powwow's
    `magic.pow`), timestamped, showing freshness rather than countdowns. `noquit` and `panic` get
    their own treatment, and timers come as `MMapper.Timers`.
  - For the effects strip (8.2; asked 2026-10-02, later): a `caster` on the `affect` up event and in
    `MMapper.Char.Affects` (the player's own cast or another's), and why an entry left the list (its line, or a
    `stat` that no longer listed it), so that a spell's place and its recorded length are true; the list cleared
    on the character's death; night vision told from detect invisibility by the cast before "Your eyes tingle.".
  - An `info` or `whois` parser for sex, alignment, hometown ("You are welcome in ...") and class
    label (StatusVars `subclass`) *user: or keep the profile's choice*. (check: since 2026-09-30
    `MMapper.Char.Score` reads `info` and recognises the alignment and welcome lines without publishing them,
    spec section 14; sex, hometown and subclass were not looked for.)
  - Rooms seen by `scout` or `look <dir>`, as an event, if MUME's GMCP gives nothing.
  - Other people's door actions (docs/powwow-ideas.md #1).
  - A check of the refused-move events against the sixteen reasons in powwow's `mapper.pow`,
    including blind and fog moves. This is partly done.
- **6.2 Replay support in MMapper** (F M · U L · I H · C M):
  - Fold `Room.UpdateExits` into the replayed `Room.Info`. `FrontendReplayCache.h:27` gives "no
    frontend reads it" as the reason, which is no longer true: `door_state.gd` reads it. So a
    client that attaches late shows doors as they were on arrival.
  - Explorer mode needs none of this: on 2026-09-26 the user decided not to change MMapper for it
    -- no `Room.Known` cache, no `MMapper.Session.Options {"explorer": true}`, no gating of the
    hidden door names `enhanceExits` adds to the exits line -- and to leave its assists on, since
    the backend will be rewritten for the release.
  - A relocation flag in `MMapper.Map.Position`. A portal or `_map goto` into the next room is
    walked today. The alternative is to accept the adjacency rule *user*.
  - A map-change stream (`Map.Changed`, `Map.Room`, `Map.Region`), so the client sees moved rooms
    without rereading the XML.
  - Order: these Frontend* edits come after the weather session's `MMapper.Weather.State` in the
    same files, never interleaved with it.
  - No longer blocked (checked 2026-10-02): the four files once owned by root (`src/parser/WeatherLines.cpp`,
    `src/frontend/FrontendSubscriptions.cpp`, `src/frontend/FrontendReplayCache.cpp`, `tests/TestXmlElements.cpp`) are
    the user's now. The user (2026-10-02): keep it a TODO, not a big issue.
- **6.3 Parser limits** (F H · U L · I M · C S each):
  - A line that breaks into a listing, such as a blow or an arrival, closes it early, and the rest
    is lost until the next listing (`ItemLines`).
  - The refusal list copied into `CombatLines` must stay in step with `AbstractParser-Actions.cpp`.
  - Pairing risks: a stray command answered "Ok." can pair with a waiting chest command, and a
    get or put naming the same noun as a carried container is attributed to the room's container.
  - "worn as belt" and "worn on belt" share the slot `belt`; the survey wanted `waist` *user,
    minor*.
- **6.4 Examine replies are parsed in the client** (`MobDatabase`), against the
  parsing-in-MMapper rule. Moving them was offered twice with no answer *user*.
- **6.5 The live-session checklist** *live*: see L.
- **6.6 MMapper's `TestFont`** fails under LeakSanitizer inside Qt. It predates this work; 23 of 24
  tests pass.
- **6.7 The collector: examine everything once** (F H · U H · I H · C M) *user asked, 2026-09-29;
  landed the same night, merge db4c4ea, `docs/collector.md`*. On by default; `collect on|off|status`,
  F8 or the menu. It examines once each, mobs first, then exits (`look <dir>`, filed under
  `mume:<serverId>/<direction>` in `data/world/exits.json`), the room's objects and the carried
  items (`data/items/items.json`, keyed `line:<line>` and by name), through one `ExamineCapture`
  that counts prompts and skips twiddlers, with MobGatherer's care about when to speak. Left:
  - **Never seen against a live MUME** *live*: the wording of a failed look, a dark room, a closed
    door and a missing exit; whether the prompt ends in `>` (if not, every look times out and
    counts as tried); the order MUME searches mobs, equipment, inventory and the room for
    `examine <word>` (the collector avoids any word two of them could answer to, so some things go
    unasked); how well keywords are guessed from room lines; whether a look every four seconds
    gets in the way of play.
  - **Settled by the live captures of 2026-10-03** (docs/tasks/live-test-2026-10-03/): the prompt ends in `>`
    (`*#>`, `!#>`, `*# HP:Fine>`), so looks do not time out; a look along a plain exit is answered with the prompt
    alone (filed as `nothing` since FIX.27); a closed door with "The oakendoor is closed." (filed as `closed`); a
    numbered thing that is not there with "You don't see a second rack." (an MMapper refusal since ac210845);
    keywords from creatures' names worked (mule, ranger, dwarf, clint, mercenary, huor), from objects' lines
    (rack) too, and the content line "In the rack is a cudgel." is no longer a second rack (MMapper 28591457). The
    pace is 1.5 s, never within 2 s of the player's command or while one is half typed (FIX.27, FIX.43). Still
    open: a dark room's replies (no dark room in the runs), and the order `examine <word>` searches the room, the
    equipment and the inventory (the run's three examine-search-order windows were all creatures).
  - `MMapper.Examine.Reply {target, command, text}` in MMapper (`docs/collector.md`), which would
    move the parsing where 6.4 wants it. A new boundary of MMapper's frontend protocol: consult a Fable adviser on
    the package before building (the user's rule for protocol boundaries, 2026-10-03). Exits are half there:
    MMapper.Room.Look already pairs `look <dir>` with its answer, and the collector could file from it.
  - **Open** *user*: whether to `look in` open containers standing in the room, and whether to
    examine other players' visible gear (10.5); both off until asked.
- **6.8 MMapper sends no pass phrase that begins with `_`** (F H · U L · I M · C S) *found by Menu and keys,
  2026-10-02*. MMapper takes any input line starting with its command prefix `_` as a mapper command, the pass phrase
  at MUME's login prompt included, so it is never sent (pre-existing, not from the login dialog). Fix in MMapper:
  while Session.State is the login's pass phrase, the line goes to MUME as it is, never to the command parser.

- **6.9 MMapper as a headless backend, later a Go service** (F M · U L · I M · C L) *the user, 2026-10-03: "one of the
  latest todos"*. The analysis: docs/reviews/2026-10-02-mmapper-backend.md (a headless target about 5 days; a Go
  service about 25 days without the path machine, since MUME sends the room; a session recorder first, about a day, as
  the conformance corpus). Not before the rest of the list.
## 7. Models, animations and camera work

- **7.1 Local spaces phase 2: the crossing zoom** (F H · U M · I H · C M). Crossing into a place is
  a cut today. docs/local-spaces.md "The camera" plans:
  - "zoom, then swap" into a miniature, "through the door" for a model, and out the same way;
  - `pace_zoom` kept out of it, and the travel zoom reset at the swap;
  - a hand-off with the fight camera, a cut in first person, and the ghost.
- **7.2 How the camera feels** (F H · U L · I M · C S) *screen*:
  - The easing of the travel zoom and the fight camera (OUT_SPEED 60/s, HOLD_MS 1200, IN_RATE 5,
    DELAY_SECONDS 0.6) was never felt at full frame rate.
  - `travel_zoom.set_view()` estimates ground depth as free band / sin(pitch), ignoring perspective;
    orthographic is slightly off in tall windows.
  - "Looking at" a way in first person (STEEP_PITCH 55°, LOOK_REACH 16, the stairwell boxes,
    FPS_WELL_RIM 1.0) was never tried by hand.
  - The keypad keeps a fixed compass while W and S follow the look *user*.
- **7.3 The first-person eye by pose** (F H · U L · I L · C S). The eye uses the standing share
  (EYE_SHARE 0.912), so a sitting or lying figure still sees from standing height. First person
  while riding (eye height, whether the mount's head blocks the view) is unchecked.
- **7.4 Riding** (F H · U L · I M · C S each), in `entity_view.gd`:
  - A rider turns one frame after its mount.
  - `set_mounted(null)` leaves a dismounted rider at the mount's left; `seat_player` corrects that
    only for the player.
  - `room_changed()` checks `actor.motion`, which is idle while the mount walks, so an overlay edit
    during a mounted step could snap the pair.
  - There are no reins, stirrups or saddle, and only the Horse was tried as a mount (not the donkey
    or pony).
  - Riding is shown only in a live session, where Room.Chars links a rider to its mount: offline the
    explorer has no Room.Chars, so nobody rides. A mount has no swimming clips, so a mount in deep
    water walks on it with its rider.
- **7.5 Gaps in poses and states** (F H · U L · I M · C S each):
  - A floored figure told `sitting` stays lying until a standing word; RISING_WORDS leaves sitting
    out on purpose. So a bash that ends with MUME saying sitting keeps the player down.
  - Nothing detects a chair: `set_seat(true)` is called nowhere, so every sit is the floor sit.
  - `Pose_Kneel` is built, but no MUME word maps to it.
  - A mob stepping into its place walks at the 0.6 speed floor, so its feet slide. Bodies with no
    guard clip stay in Idle while fighting.
  - On a winding stair the figure keeps one facing: `move_path` moves it but does not turn it.
  - Crowd members walking to their ring places on sloped diagonals move in a straight line
    (`RoomOccupants.walk_to` → `move_to`) and may clip the slope. Only the player follows the
    ground (`ground_path`).
  - Silhouettes have no clips, so they glide and never lie down. The pig and the boar stand-in
    slide, having no walk clip.
  - No animal sleeps: there is no clip, though Low World has one. The Spider has no run clip.
- **7.6 How bodies fit** (F M · U L · I L · C S-M):
  - Hand props are placed once, from the first standing frame, so a staff swings along with every
    sword swing or spell.
  - The `hat` accessory is too big on bodies whose skin already has a hat (the Wizard). The fix was
    checked headless only.
  - Cloth passes through the floor or hovers above it:

    | Pose | Body | Offset |
    | --- | --- | --- |
    | Sitting | Bone_Whittler (loincloth) | −0.177 |
    | Sitting | Ironbound_Marauder (loincloth) | −0.111 |
    | Sitting | Monk, Necromancer, Wizard, Knight_02/03 (robes) | −0.04 to −0.06 |
    | Lying | Medieval_Woman (skirt) | −0.061 |
    | Resting | the orcs (trunks hover) | +0.07 |

  - The lying outline is approximate, at 26 directions per bone: the skull can sink 0.019 of body
    height into the floor, and the trunk float 0.017 above it.
  - The neck bend is one joint and tucks 40-50° on Child and the goblins; it may push the chin into
    the chest.
  - Goblin_Archer lies on its quiver, and Traveller_Female on her back gear (hips at 0.17 of her
    height).
  - Arm and spine errors were measured only on Knight, Bone_Whittler and Skeleton.
- **7.7 The player's race tint** (F H · U L · I L · C S). The `tint` in `races.json` is never
  applied to the player: `apply_profile` passes only the rings, and `CreatureCatalogue.dress` is
  not on the player's path. This may be by design *user*.
- **7.8 Bodies arriving over several frames** (F H · U L · I L · C S). A figure still waiting for
  its body draws nothing but can be picked, because `RoomOccupants.pick` tests `visible`. How
  arrivals look at 2 bodies a frame, and late bodies skipping their transition clip, were never
  seen *screen*.
- **7.9 The cost of figures** (F H · U L · I M · C M). The first use of each model costs about
  70 ms. Pool the built rigs per model and bake the retarget per rig (P.5).
- **7.10 Animations for level up, death, level loss and bleeding** (F M · U M · I M · C M) *user
  asked, 2026-09-29*. Dying is part of 11.3 ("death and rent"); the others are new. Each needs the
  MUME line that starts it (parsed in MMapper) and a clip or an effect: a restrained glow for a level
  gained, its dimmed counterpart for a level lost, a fall for death, drops or a stain for bleeding.
- **7.11 Models and animations reviewed** (F M · U L · I M · C L) *user asked, 2026-09-29, refine*.
  Go through the models in use and replace the ones that do not fit (A.1, A.2, A.6, A.7, 5.8), improve the
  animations (7.5, 7.6), and give objects round the player small animations of their own (a lid
  opening, 3.5; fires, water).
- **7.12 Bodies built in Blender**: parked by the user, 2026-09-29; see Z.
- **7.14 A demo mode for the models** (F H · U M · I M · C M) *user asked, 2026-09-30*. Built 2026-09-30 (RC:
  Props and mobs demo; CHANGELOG, `docs/tasks/demo-studio/PLAN.md`), not seen on screen: `./demo.sh` or Game >
  Demo studio…; six stages, props with F6 into the studio's own overlay, mobs and the smobs' proposed looks (A.5),
  weapons from the game's table, a button for every action through the game's own event path. Left: the user's look
  on screen (since 2026-10-06 the Fight grid, "A → B" and "B → A", and Die leaving a corpse with Bring back) and a
  verdict on the smobs' proposed looks *user*; more stages (hills, mountains, water, under a bridge) when asked.
- **7.13 Socials: what is left** (F M · U M · I M · C M) *user, 2026-09-29 evening, agreed*.
  Direction, the OpenMoji discs (130 of 148 socials, `data/socials/glyphs.json`), size and place,
  and the fight's rules landed the same night (docs/socials.md, CHANGELOG); left:
  - **Seen in the game** *screen*: only off-screen captures of a studio row exist
    (`../assets/downloads/fetched-2026-09-29/social-captures-2/sheet.png`); the game's camera, the
    HUD's free rect as the landing area, and a busy room are unseen. The figures draw about 23%
    shorter than their set heights (a figure bug, not the billboard's), so the name floats over the
    head.
  - **The first-person landing** goes on the target frame once 8.4 exists
    (`SocialDirector.you_point`); until then the middle of the free view's lower edge.
  - **Later, racial and animated.** A small batch first: the dozen most used socials for the eight
    races as illustrated icons (Recraft or by hand, prompts in `assets/ui/socials/manifest.json`),
    then two-frame wiggles for a few, never a full flipbook set. The 18 socials without an OpenMoji
    glyph (`_uncovered`) are the first candidates.
  - Also left from the first landing: checking the 176 inferred lines and the `<social>` markup
    against a live session (`SocialFeed.unmatched`), and `MMapper.Room.Social` in MMapper, without
    which the player's own socials never show.

## 8. Combat handling and UI

- **8.1 The player's frame and group frames** (F H · U M · I H · C M) *user asked, 2026-09-29*.
  Both phases landed 2026-09-30 (CHANGELOG): the player's frame in the top left (`src/hud/unit_frame.gd`) in place
  of the orbs and the experience strip, and the group's column under it (`src/hud/group_frames.gd`, pinned, auto or
  hidden by right-click, kept per profile). Left:
  - **Live**: never seen with a real `Group.*` from MUME; whether `mapid` is MUME's room id in the
    same space as MMapper's `serverId`, whether the "you" member carries it, and what NPC followers
    send for their pools. Race is not in GMCP `Group`, so members get the plain head.
  - Not done: the members' affects as discs, the position word ("sleeping") on the frame, a
    `Game › Group frames…` menu entry (the player's frame's right-click lists the members instead).
  - **Wimpy**: marked on the hit-point bar from `MMapper.Char.Stat`/`.Score` (`CharVitals.wimpy()`), as fresh as
    the last `stat` or `info`; the `wimpy` command's own reply is not read yet, and the mark has not been seen on a
    screen. Mood and alertness are left out of the frame for now (8.5).
  - **Live**: which of `hp`/`maxhp` and `hp-string` MUME really sends, and when (see CHANGELOG
    2026-09-30); the look on a real screen.
- **8.2 The effects on the character** (F M · U M · I H · C M). Built 2026-10-01 as a row of monogram discs under
  the player's frame, and replaced 2026-10-02 by the **effects strip** in the middle of the status line
  (`src/hud/effects_strip.gd`, `src/session/char_affects.gd`, `data/ui/affects.json`; docs/ux-design.md 10, "As
  built" 10.11; CHANGELOG 2026-10-02): the lasting spells as words that keep their place (green on, bright when just
  cast or renewed, struck through for 15 seconds when faded, then grey), a click casting the spell again, and every
  trouble (Wounds N, Bleeding, Poisoned, Blind, ..., Thirsty, Hungry) in warm at the middle's right end. The discs
  and the effect bubbles in the band's corner are gone. From MMapper's own list (`MMapper.Char.Affects`) once it
  arrives, until then from the player's affect events and each `stat`'s list. Left:
  - **Live**: nothing has been seen live; the look on a real screen; whether the wordings MMapper reads are today's.
  - A quiet `stat` after attaching, and when in doubt, so that what began before anyone watched is listed (the
    spec asks it of the frontend; nothing sends it yet). Until a list is known the strip shows "—".
  - Who cast a spell cannot be told (6.1), so every good spell that was on the character gets a place, and one it
    cannot cast itself leaves after fading.
  - The lengths the client sees are recorded per character and spell (the profile's `durations`) and nothing is
    drawn from them: no countdown, no "about to fade", until there is data to judge by (ux-design 10.3).
  - The wounds' list (which the bubble's tooltip had) is shown nowhere; all eighteen troubles at once would not fit
    the middle; with Alt held the hints of adjacent words stack up; a spell that cannot be cast in a fight is still
    sent (the model has no fact for it, as for the slots).
  - Later (ux-design 10.7): stored spells, potions and draughts as words, the status panel (8.10) reading
    `CharSheet.affects`.
- **8.3 The delayed-action ring** (F H · U M · I M · C M). Built 2026-09-30, not seen live
  (`src/world/cast_ring.gd`, owned by `CombatDirector`; `tests/combat_smoke.gd`; docs/combat.md, "Delayed actions
  and interruption", step 4): beside the caster's name, round the crosshair in first person; the player's own ring
  steps with MMapper's `cast` `step` events toward an asymptote (MUME never says the total), others' rings run by
  the clock. Left:
  - **Live**: the look on a real screen, and whether others' "begins some strange incantations"
    always pairs with a `done` or `broken` (otherwise their ring fades on the 8 s timeout).
- **8.4** done 2026-10: A target frame (fight line, buffer pill); see docs/history/todo-done-2026-10.md
- **8.5 Mood and alertness badges** (F H · U L · I M · C S) *user*. Built 2026-10-01 as pills on the stats
  block (`src/hud/mode_badges.gd`, `tests/badges_smoke.gd`): mood, alertness, and wimpy as a share of the
  current HP (powwow #15); the buffer on the fight line. The user, 2026-10-01: "badges should all be
  clickable. Riding - to lead, wimpy to aggressive etc": a click on the mood sends `change mood` for the next
  (right click: the one before), on the alertness `change alertness`, on the wimpy `change wimpy`, on R `lead`
  or `ride`, on the buffer `rescue`. Left:
  - **Live**: the alertness' whole list and order (a click only goes between normal and paranoid until then);
    whether MUME's `buffer` names the player as "you" or by name; `change wimpy N`'s wording.
  - **MMapper**: `MMapper.Char.Wimpy {wimpy}` from "Wimpy set to: N" (read here already; until it is sent the
    wimpy pill's wait ends after 5 s and the figure is as old as the last `stat`).
  - **The user to confirm**: the mood does not wrap round; the wimpy's click keeps its share of the full HP;
    the buffer's click is `rescue`; Hit is disabled on a member of the group (F1 still sends `kill`).
- **8.6 Tethers and effects** (F H · U L · I M · C S each):
  - a thinner tether from your target to its own opponent (`buffer`), and faint ones between other
    fighting pairs in the room;
  - lock the room's exits while pinned;
  - draw another's spell bolt once the effect line names its target;
  - "You feel a hidden presence" as a shimmer with no position (needs the MMapper line);
  - paralysed or rooted figures frozen, with a tint;
  - dim the action bar while the player cannot act;
  - target by MUME's `label` instead of a `2.orc` ordinal that can go stale (powwow #4; test it
    live). **Built 2026-10-01 with 8.13 step 2b:** "Label it" on the fight line (`label 2.orc a`), "Target a/b/c",
    the label on the nameplate, and a label wins over the count whenever the target has one. Left: removing a label,
    a typed label name, the live check (docs/live-checklist.md M4).
  - *far future, not built:* label everything in the room by itself (the user, 2026-10-01: "Maybe auto-label
    everything automatically, but that's for the far, far future"). It would send commands without a press, which
    MUME's rules on robots forbid as it stands; at most a one-press "label all".
- **8.7 Keys for the fight** (F H · U L · I M · C S) *user*: rescue and assist on the selected
  ally; skill and spell slots, each showing the ring and dimmed while incapacitated; one key that
  cycles the mood. The user, 2026-10-01: "We need assist button too btw." Built 2026-10-01, by the mouse
  only: "Assist <Name>" after Hit on the fight line (the picked ally, else the group's leader), a click on
  a group frame picks that member's figure and a double click assists, the buffer's pill rescues, and the
  mood's pill steps the mood. The keys, built 2026-10-01 (`src/hud/fight_keys.gd`, `tests/fight_keys_smoke.gd`;
  docs/combat.md, "Keys"): F4 assists, F9 rescues (the picked ally, else the buffer), 1 2 3 4 and F12 are the
  slots (the first two skills, the first two spells of the placeholder lists), each slot showing its key, the
  delayed-action ring of the cast it began and dimmed while the player cannot act; `mood.next` and `mood.prev`
  exist unbound; the band's "Space: Flee", "F1: Hit", "F4: Assist Gandalf" follow the key table. Left:
  - **The user to confirm**: which entries are slots, and that a slot's corner shows the digit rather than F12;
    slots dimmed while a delayed action runs (not only while incapacitated); "· F9" after the buffer; no key for
    the mood by default; the number row dead while the command line holds text, even without the caret.
  - **Live**: the ring on a slot against MUME's real `cast` events; `waiting`, `bashed` and `slept` in Char.Vitals;
    which Group member leads (GMCP's Group has shown no `leader`; the first of the list is taken).
  - F1 still sends `kill` at a member of the group (the Hit button does not); the help's "F4 to F12 are free" and
    two checks of `tests/menu_smoke.gd` are the menu's (CHANGELOG).
- **8.8 `Room.Chars` flags are unused** until a live session shows their vocabulary *live*.
- **8.9 Have `call lightning` use the lightning flash** (F H · U L · I L · C S). Built 2026-10-01, not seen on
  screen or live: a call lightning that lands (`blow`, `detail` "call lightning") shows the weather's flash under
  the flashes setting and the gap between flashes, with a short bolt from above on the one struck
  (`CombatDirector.call_lightning()`, `MapLighting.strike_at()`, `WeatherView.on_bolt_called()`;
  `tests/call_lightning_smoke.gd`). Open: the bolt's size and look at room framing, and wiring the director's
  `lighting` in `SessionController` instead of its look among its siblings.
- **8.10 A status panel, and a small one for the critical things** (F M · U M · I H · C M) *user
  asked, 2026-09-29*. A full panel (vitals, affects, mood, alertness, the target) and a compact one
  with only the most critical figures for play. Built with 8.1, 8.2, 8.4 and 8.5; the character
  sheet (10.4) stays apart; the proposal is docs/character-panels.md, part 2. The compact one exists since
  2026-09-30 as the stats block of the bottom band (11.7; the user: "The stats bar should be about always on the
  screen, when the char is logged in"): OB, DB, PB, mood and spellcasting, with the mode letters beside it. Wimpy,
  xp needed, gold, armour and burden are not on it (the user named OB, DB, PB, spellcasting, mood, swim, climb,
  sneak), and mood and alertness stay out of the player's frame for now. A click that sends `stat` was liked but
  does not work well in first person. Open: the full panel, and a proper design *user* (11.7).
  - State 2026-10-02 (the user's UX answer 6): the compact panel becomes a one-line status bar across the bottom (docs/ux-design.md section 9, 5e487c38); Combat looks is building it, captures before landing.
- **8.11 A skills panel, bindings and targeting** (F M · U M · I H · C L) *user asked, 2026-09-29,
  refine*. An actions and skills panel with bindings, targeting, and the many skills beyond hit and
  flee. Grows out of 8.7 (skill and spell slots with the ring) and 8.6 (target by `label`).
  - **Built 2026-10-02** (0b1fe778; `data/ui/skills.json`, `src/hud/action_buttons.gd`, `src/session/known_skills.gd`):
    the eight slot buttons are the character's own skills and spells from its `prac` table, as short words (Bash,
    Bolt, Fball, Heal ...); a right click on a slot chooses another known one, empties it, or asks for the table
    again ("Refresh skills"); the choice is kept per character; one quiet `prac` a session, with the first room,
    through MMapper's quiet command where it has one (2ec8a795). Left: not seen live; the user's corrections to the
    words; `target` and `fight` per spell are unverified; a panel beyond the eight slots; bindings beyond 1-4.

- **8.13 A smart action panel: the right action, now** (F H · U H · I H · C M) *user asked, 2026-10-01*. In the user's words:
  "actions have a lot of limitations. Cannot move when fighting, cannot do much when bashed, cannot lead when riding
  etc. This might help improve the UI quite a bit. No need to assist when already fighting, but it might make sense
  to pre-spam it. So, we can locate and hide some actions on the helper tab next to the fight bar. Sort of smart
  panel. For things that are not on the screen, or maybe even if they are, as a sort of quick access panel. Just
  keep clicking here and you do the 'right' thing all the time."
  - **First, research (the user: "this needs logs study and research"):** study the user's MUME logs
    (`/home/aza/data/powwow/logs`, `docs/combat.md`, `docs/combat-messages.md`) and MUME's help pages for what blocks
    each action and which message says so (bashed, fighting, riding, positions, lag after a skill, …). Write the
    rules table with a source for each into docs/ before any of the panel is built.
  - **A state model of what is possible now**, from position (standing, sitting, resting, sleeping, bashed), fighting
    or not, riding or leading, hidden or sneaking, the target, the group and the charmies. Each action (move, flee,
    escape, assist, rescue, bash, lead/ride, stand, wake, the skill and spell slots, the charmie orders) gets
    *available / useless / blocked, with the reason*. Kept in one place, so the fight band, the badges, the keys and
    the smart panel all hide or dim the same actions.
  - **What availability depends on** (the user, 2026-10-01: "actions and abilities also depend on the situation, place
    and your character a lot"):
    - **The situation:** fighting, position, bashed, riding or leading, hidden, the target's state, the group,
      charmies.
    - **The place:** room flags and terrain such as no-magic or peaceful rooms, water, darkness, indoors, mounts
      allowed, a road or the wild, from MMapper's room data.
    - **The character:** class and race, level, which skills and spells are known and how well (MUME's
      `practice`/`info`), equipment such as a wielded weapon, a bow or a shield, and mana and moves.

    The research's rules table needs each of these as a column.
    - **Place-specific actions, kept as data:** the user's example, "burn / fireball the ice door in Unqalome, but
      only if you have the skill". Rules tied to a room or door are data keyed by the room or the door's name (like
      the overlay's per-room readings), easy to add one by one; the panel offers the action only there, and only to a
      character who knows the spell and has the mana.
      Items count the same way: "use rock on blocked door, but only if you have it" (the user, "etc": more such
      cases will follow). So a rule can need a known skill or spell, or an item in the inventory or equipment.
  - **The smart panel** beside the fight bar: a short ranked list, or one big button, of the actions that make sense
    right now, so repeated clicks keep doing the right thing. Examples: when bashed, stand; when fighting and an ally
    is in trouble, rescue; not fighting but the group is, assist; riding into a fight, keep or dismount, as the
    player sets.
  - **Pre-queued actions** ("pre-spam"): an action that isn't possible yet can be armed, to go the moment it is,
    e.g. assist as soon as the leader engages, or stand the moment the bash wears off. The armed state is shown
    clearly.
  - Rules come from MUME's messages and help, not guesses; record the source of each. Mind the instigator and PK
    rules (powwow idea #7): nothing aggressive fires on its own unless armed by the player. Builds on 8.5, 8.7, 12.0
    and docs/controls-research.md §6.5.
  - **Research done 2026-10-01, waiting for the user's reading** (`docs/action-rules.md`): the rules table with MUME's
    line, counts and citations from the user's 2005-2006 logs (situation, place, character), the Unqalome ice door
    and the rock as worked examples with a data format (`data/place_actions.json`, a typed `requires` list), what
    mume3d receives and what is missing (`MMapper.Char.Refused`, `MMapper.Room.Door`, a quiet `prac`), and a sketch
    of the model, the panel and armed actions with twelve questions. Findings against the item's wording: a bash
    delays a command rather than refusing it (6.7 s median); `lead` while riding dismounts and leads in the logs;
    assist while fighting is refused. No code until the user has read it.
  - **Steps 0 and 1 done 2026-10-01, nothing wired** (`docs/action-rules.md` §6, "As built"): the user's twelve
    answers and MUME's help (read online, `https://mume.org/help/<topic>`) are in the rows they touch; the rules are
    data, `data/ui/action_rules.json` (155 rows: 97 blocked, 18 useless, 40 available; 123 verified, 32 unverified; 8
    timed states); `ActionFacts` (`src/session/action_facts.gd`) is the plain bag of facts and `ActionModel`
    (`src/session/action_model.gd`) answers `state_of(action, facts, target)`, takes timed states from MUME's lines,
    learns from a refusal, lets a second press within a second through a verified block (`may_send`), and makes the
    copyable report of a wrong block (`user://action_reports.log`). Tests: `action_rules_smoke`,
    `action_model_smoke` (fast).
  - **Step 2, first landing, done 2026-10-01** (`docs/action-rules.md`, "As built, step 2"): the model is wired for
    the fight line (Flee, Hit, Assist, the buffer, Save), the slots, the order row, and F1/F2/F3, keypad 5 and a
    row's own command. One question before a send (`ActionModel.press()`): a verified block sends nothing and the
    reason stands on a line over the band (`ActionNotice`, MUME's own words where the rule has them), a second press
    within a second sends anyway; a held state (bashed, a delayed command) and a useless answer send on the first
    press and only say why ("Bashed: MUME runs it when the bash ends"), an unverified rule warns and sends, walking
    and flee always send; a right click on
    the line reports a wrong block (`user://action_reports.log`, and the transcript). MUME's refusals are learnt from
    the terminal's lines and MMapper's events until a fact changes or 30 s pass. The facts are built once per change
    from the stores' signals (`SessionController.update_facts()`). Test: `action_cutover_smoke` (fast).
  - **Step 2b, done 2026-10-01** (`docs/action-rules.md`, "As built, step 2b"): the friend guard and exact targets.
    Tab steps through the figures of the pick's keyword (1.orc, 2.orc, 3.orc and round) and never lands on a friend
    or one not to be angered (`src/session/friend_rules.gd`, `data/ui/friends.json`, the profile's hand list from the
    room menu); an attack on either is stopped until a deliberate second press after a pause (0.4 to 1.2 s; mashing
    sends nothing); the command names exactly the figure picked (label, unique keyword, `N.keyword`) and the fight
    line shows the words; a lost pick sends nothing until a new one; a typed `kill man` that means a guard is warned
    of. Tests: `friend_guard_smoke`, `exact_target_smoke` (fast). Open: the live checks (docs/live-checklist.md M),
    the user's word on neutral players as "do not anger", on `kill` rather than `hit`, and on the name words that
    make a guard; *far future, not built:* auto-labelling (8.6).
  - **Open after step 2's first landing:** the badges and the mode letters (R's lead/ride), `Navigator.move_key`
    (walking is always sent; only the warning before a noride room is left), the quiet gates, `command_of()`/`send()`
    and the one wait. Facts still unsaid: the place and the exits, the light, known skills, items, the mana against a
    spell's cost (the slots' list is a placeholder). `move.noride` needs MMapper to send a ridable flag (Room.Info
    and `MMapper.Map.Position` carry none); `fight.peaceful` has no flag anywhere. To look at with the user:
    stunned/dying/dead only warn and send (their rows are unverified), and mashing a blocked key sends on every
    press after the first.
  - **Step 5 decided by the user, 2026-10-01: option A.** "Armed" is only a highlighted suggestion: the panel lights
    "Assist — NOW" (or the armed action) the moment it becomes possible, the user still presses the key, and nothing
    is ever sent by itself (`https://mume.org/rules/robots` forbids scripts "which respond to things said or
    perceived" and names auto-assist; docs/action-rules.md §5).
  - **Steps 4 and 5, built 2026-10-01** (`docs/action-rules.md`, "As built, steps 4 and 5"): the smart panel
    (`src/hud/smart_panel.gd`) on the band's upper row, left of the followers' orders: one large button with why
    under it and two small alternatives, flat ("Standing · nothing to do") when nothing is urgent. The ranking is
    data (`data/ui/smart_panel.json`, `ActionModel.ranked()`); a press calls the band's own function, sends at most
    one command and waits for MUME ("… Rescue Gandalf"), then the ranking is taken afresh (Wake, Stand, Assist). The
    keys `smart.do`, `smart.alt1`, `smart.alt2`, `smart.arm` are unbound. Armed is a highlight: a ring arms an
    action that is not yet possible (a pill "armed: Assist Gandalf", 60 s, three at most, never against players or
    friends), and the moment it is possible the large button says "Assist Gandalf — NOW"; nothing is sent without
    a press. Tests: `smart_panel_smoke`, `armed_actions_smoke` (fast). Open: the user looks at one large and two
    small again and picks the keys; "rescue known" and place actions wait for the skills and step 6; not seen live.
  - **Step 6, built 2026-10-01** (`docs/action-rules.md`, "As built, step 6"): the door row
    (`src/hud/door_row.gd`) right of the smart panel while the room has a door the client may name: the current
    door ("east · gate", cycled by a click or `door.next`), Open, Close, Unlock, Lock (`open gate east`), Bash,
    Break, Pick, Block where the character knows the skill (dim with "?" until the `prac` table came) and Knock; the
    door's state colours them (Room.Info, `MMapper.Room.Door`, and MUME's refusal of an Open learnt: "It seems to be
    locked." lights Unlock). Hidden doors are left out unless the player typed the name or MUME printed it. Place
    actions are data (`data/place_actions.json`, the user's `user://place_actions.json`; `src/session/place_actions.gd`):
    the two Unqalome ice doors ("Melt the ice": burning hands, else fireball) and the rock on a blocked door ("Use
    rock", or "Get rock" while it is in a container), with a three-valued `requires` (`ActionFacts.meets()`), shown
    lit on the row and as the smart panel's row 11, never the large button while pinned. The quiet `prac` goes once
    at login (`src/session/known_skills.gd`). Tests: `door_row_smoke`, `place_actions_smoke` (fast). Open: the keys
    are unbound (F5-F8, F10, F11 are kept for them); `$door` in a key layer is not yet the row's current door; the
    MMapper packages' exact fields (checked and fixed with step 3); `pick`'s name in `prac`; not seen live.
  - Built 2026-10-01/02, steps 0 to 6 (docs/action-rules.md, "As built"); the research and the narration of steps 0-1, 2, 3 and 2c are in docs/history/todo-done-2026-10.md.
  - **Left of 8.13:** a look with the user and the live checks (nothing of it was seen live: docs/live-checklist.md);
    his keys for `smart.*` and the door row (F5-F8, F10, F11 kept); one large and two small, again; `command_of()`,
    `send()` and the one wait (each control still builds its command and keeps its wait); the quiet gates; the
    facts still unsaid (the room's other flags: indoors, city, water, peaceful, no_flee; dark, sun, mount_exhausted,
    leader_here; of a target: bashed, the weapon or shield, the mana against a spell's cost, "rescue known": the
    slots' list is a placeholder); `fight.peaceful` has no flag anywhere; the rows still unverified (stunned, dying
    and dead only warn; `ride.noride`; `door.blocked`); a place action added from inside the game; `Char.Refused`'s
    `target` is read by nothing; a door MUME lists that the map marks hidden has no row until it has a name.
  - State 2026-10-02 (the user's UX answer 7, docs/ux-design.md section 8): the smart cell and its band hidden for now; a mock of the quick actions as a strip below the minimap. Not built further until the user has lived with the constant pieces.

- **8.12 Weapons in hand** (F H · U H · I H · C M) *user asked, 2026-09-30; landed 2026-09-30*. docs/weapons.md:
  MUME's names to 21 kinds and 7 damage classes; a weapon on the hand bone, a shield on the forearm and a bow in the
  left hand, from Room.Chars `weapon` and the player's `Char.Equipment`; the swing chosen by the blow's verb, the
  guard by the stance. The bow's own clips (KayKit Character Animations 1.1) and both hands on a two-hander's grip
  came after (CHANGELOG 2026-09-30 and 2026-10-01). Left:
  - Bows: the guard, aim and shot were not seen in play.
  - Two-handers: both hands hold the grip in every clip since 2026-10-02 (CHANGELOG; docs/weapons.md, "Two hands:
    the grip", with the exceptions and the distances measured). Left: *screen* it in motion (stills only); where the
    grip is pulled in for short arms the heavy swings are shorter than the clips'; a rider with a two-hander.
  - **Combat looks, 2026-10-01** (the user's demo-studio remarks; CHANGELOG has the five landings: the right hand
    strikes, the answer at the blow's impact, swing weight, the crowd over the floor, the super mobs' looks). None of it
    has been seen in motion by the user or in a live fight. Left: *screen* the swings, the hit-stop, the reel and the
    parry spark in the demo studio; contact shares (`EntityView.STRIKES`) measured on one body; riders: done 2026-10-01 (CHANGELOG, "Riders fight
    from the saddle"; its unverified list stands); the combat-text engage hint and bunched
    blows from several attackers *live*; the crowd in rooms larger than a cell and its cost: done 2026-10-01 (CHANGELOG; overflow stands beside the view, the user to judge); rotating the map
    camera does not re-lay the room; from the eyes the player's attacker at 2.2 fills the centre of the view.
  - The Meshy tier for the most prominent names (user, 2026-09-30), once there is an account and the collector has
    examine texts; others' equipment from a look (CharItems.others_equipment) onto named mobs.
  - `WeaponProps.warm()` has no caller; a look live against MUME.

## 9. Bindings and general UI

- **9.1 Keys against the player's habits** (F H · U L · I M · C S) *user*. Built 2026-10-01 (CHANGELOG;
  docs/menu-and-keys.md): no interface function is on an F key. F1 kill, F2 bash, F3 bash the target, F4-F12
  free; Tab the next target (Shift+Tab, Ctrl+Tab), completing the word in the command line; keypad 9 look, Ctrl
  with a keypad direction opens the door, from the user's own powwow binds; Ctrl+T the large transcript; the
  developer's keys on Ctrl+Shift+E and B while the Developer menu is on; Space flees, and held with a click on a
  room escapes that way. Every key is a row of `KeyMap` (`src/hud/key_map.gd`). Open:
  - the door row on F5-F8, F10, F11 and keypad -/+ (needs a current door, `$door`), the skill and spell slots (8.7);
  - his keypad 3, / and * (the labelled and the remembered targets, 8.6); F4 `bash dis`; keypad Enter `stat`;
  - completion from MUME's commands and the character's skills; Ctrl+Tab over charmies (12.0);
  - docs/controls-research.md §8 not answered yet *user*: an interact key; "MUD mode"; V on a letter or in the menu;
  - the fight band's "F1: Hit" and "KP_0: Flee" following a rebinding (8.7).
- **9.2 The inventory's open work** (F M · U L · I M · C S-M each), in `src/hud/inventory*.gd`;
  what is built and the evidence are in docs/inventory.md, "Open work":
  - **Live gives** to someone present in the Room panel: get into Inventory, check the recipient is
    still there, `give`, finish on MUME's confirmation. Give to… works only in the test fixture.
  - **Occupied-slot replacement**: remove, then wear, as one confirmed operation; two-handed weapons
    and cursed items that cannot be removed. Today MUME's refusal is shown.
  - **Nested containers**, a quantity between one and all, a sure identity for two equal items and
    grouped ground ordinals; each needs evidence from the server first.
  - **The missing actions:** Pour out; Recite and Use with a chosen target; Boil (a recipe-like
    flow); Whet (the wielded weapon, a whetstone held); Mend, Resize, Value and Sell (a shop); Empty;
    actions on items inside containers, through a confirmed get first.
  - **Theft wording** from real output, not invented; until then only the ten-second Inventory poll
    sees a theft. Containers learned from a verified listing rather than from the name.
  - **One live MUME test session** with the current bridge: chains, Get all, the actions, a gift and
    a refusal *live*.
- **9.3 Profiles** (F H · U L · I M · C S each):
  - What to do when the session disagrees with the profile (another character, or a race word
    that does not fit). Today it is one line in the Info tab: "Not acted on yet." *user*
  - MUME's class label is not stored as observed data. Hometown has no GMCP field; it could come
    from the first pray landing or from `info`.
  - The XP strip's starting figure and the MMapper URL/auto-connect are not kept per profile.
  - An offline step through a hidden exit records an `offline` visit; the design wants non-hidden
    ways only.
  - A `Room.Info` with no id counts nothing, and the first `Room.Info` after attaching is treated
    as a replay.
  - The real start (persist_settings, auto_load) was never launched, only called from a test.
- **9.4 Counters nobody can see** (F H · U L · I L · C S) *user*. `XmlStream.seen`,
  `relayed_unread`, `CreatureCatalogue.unresolved` (the art backlog) and
  `WeatherState.weather_lines` are shown nowhere. Options: an Info-tab line from a menu item, or a
  print on exit.
- **9.5 The minimap's interaction** (F H · U L · I L · C S). A left drag pans it and a right click
  goes to a room (2026-09-26). Showing exit-jump lines on the minimap was offered; its list is
  closed, so that is for the user to decide *user*.
- **9.6 The screen's look** *screen*. The layout, the player's frame, the spirit look, the room id label,
  the hook UI and the sign emblems were checked by measurement only.
- **9.7 Aliases, variables and key bindings**: parked by the user, 2026-09-29; see Z.
- **9.8 Client profiles** (F M · U L · I M · C M) *user asked, 2026-09-29, refine*. Profiles of the
  client itself, bindings, aliases and settings, beside the character profiles of 9.3. Keys are settled
  (2026-10-01, docs/menu-and-keys.md §6): the client's in `map-loader.json`, the class's in
  `user://keys/classes/`, the character's as `keys.json` in its profile's folder, laid in that order when the
  profile is played; when MUME names another character the keys alone follow it (the rest of 9.3's "the session
  disagrees with the profile" is still open).
  - **Open questions:** what belongs to a client profile and what to a character profile?
- **9.9 Actions on objects in the room** (F M · U M · I H · C M) *user asked, 2026-09-29*. A menu on
  a room object or item (get, open, examine, sit, ...) that sends the command with an exact target.
  Inventory items have one (right-click in the inventory window, docs/inventory.md), containers in
  the room their own (3.5); objects in the room have none, and the targets need the object keyword
  lists (6.1).
  - **Built 2026-10-02/03** (docs/room-card.md; fb32fa3c, d99e7615): every person and thing has a row in the room
    card, and a click on the row or on the figure opens a card beside it with its verbs (a thing: Examine, Get; a
    container: Look in, Open, Close, Unlock, Lock, Get everything; a figure: Examine, Ask, Say, Tell, Follow,
    Protect, the marks), the same list as its right-click menu. Left: a plain thing can be named exactly only where
    MMapper names it and nothing else answers to the word (else Examine and Get go to the command line for the player
    to finish): the keyword lists (6.1); Consider; sit and the like; not seen live.
- **9.10 Cut out descriptions** (F H · U M · I M · C S) *user asked, 2026-09-29*. Leave room
  descriptions out, since the view shows the room.
  - **Open questions:** cut out where: the transcript, the room panel or both? Kept somewhere on
    demand?
  - **Done 2026-10-02** (docs/transcript-filter.md, "As built"): cut from the transcript, by MMapper's filter where it
    has one and by the client's own cut otherwise, with nothing said of it (the user: "Nothing needed, just hide");
    the room card has the text. View › "Room descriptions in the transcript" brings them back. The client's own `prac`
    and level reads are hidden too. Left: nothing was tried against live MUME; the collector's and the inventory's
    reads (5).
- **9.12 The HUD after the user's UX answers of 2026-10-02** (docs/ux-design.md 8-10, docs/room-card.md; owner: the
  session "RC: Combat looks"; its handover is docs/handover-2026-10-03/combat-looks.md). Built and landed, none of
  it seen live or on a real screen:
  - Built and landed (status line, quick actions under the minimap, room card, thing card, room descriptions out of the transcript; 7245b70e, 22745ac1, a8955076, fb32fa3c, d99e7615, 2ec8a795); the list is in docs/history/todo-done-2026-10.md.
  Left, in the order the user gave through the coordinator:
  1. The keeper's card (docs/room-card.md 4; in flight on 2026-10-03): the role's verbs on the card and in the
     right-click menu, an innkeeper's price asked once on a direct click and kept with its room, Rent then "Rent
     now?", the 3D word over a keeper's head retired.
  2. Tab reaches everyone in the room (ux-design answer 9): `CombatTargets.tab_target()` skips whom the friend rules
     spare today.
  3. Keepers at the counter, else a third into the room opposite the entrance, with a ring and their name always on
     (P3, answer 8): the placement functions are Architecture's figure-placement work; agree it there first.
  4. Later: the band's Row B as a target plate and named orders (P5), the sheet that windows open in (P7, answer
     2), speech bubbles over figures (P8), `HudGrid` on today's layout (P1: the branch `ux-p1-hudgrid` predates all
     of the above and is a reference only), Consider on a creature's card, stored spells and potions on the effects
     strip, the wounds' list (it was the bubble's tooltip and is shown nowhere now).
  5. Known weak spots: with Alt held the hints pile up over the quick strip, the effects strip and a card's verbs;
     "Ride" with no mount known is hard to read at 1366×768; all eighteen troubles at once would not fit the line.
- **9.11 Escape, after use** (F M · U L · I L · C S) *user, 2026-09-29*. Esc in the command line:
  revisit after use. It leaves the line and keeps what was typed; the user wants to live with it
  first. The order is settled (user, 2026-09-30): Esc closes the large map first and resets the
  camera on the next press, as built (`ESCAPE_MAP_FIRST`).
  - First person: only Escape switches between looking and a free pointer. The right-button hold
    FIX.5 added was taken out (the user, 2026-09-30: "Right mouse button to look around is a bad
    idea"); a right click with the pointer free opens the room menu. Holding Ctrl to look around
    while it is held is an idea the user named, not decided: *user, refine*.
- **9.12 Review the menu bar as a whole** (F H · U M · I M · C M) *user asked, 2026-09-29*. Rebuilt 2026-10-01
  (CHANGELOG; docs/menu-and-keys.md has the tree): Game, Character, View, Map, Help, and a Developer menu shown only
  when Game › Developer menu is ticked; features register their entries in `MenuRegistry`. Open:
  - a look on a real screen *screen*, and the user's verdict on what went where *user*;
  - the help window as a table rather than one text;
  - a Settings window in place of the three submenus of Game, once there are more settings.

- **HUD v1, landed 2026-10-10** (hud-v1-s2; docs/specs/hud-v1.md, the mockup docs/captures/hud-v1-2026-10-10/). Left from
  the spec: §4 the room as compact MUME prose; §7 the Ctrl+T full reader and the fading preview log; Cast on the Target ·
  Door line; equipment/alias buttons (no model yet); developer gating; reduced motion; panels still on HudStyle
  constants (they take the palette but don't follow a live switch). The avatars are another thread's (src/hud/avatar_art.gd
  is the hook). Nothing seen on screen yet.
  - Windows under 1280 wide: the user, 2026-10-10: "1280 is the minimum" (a minimum window size of 1280, not set yet).
  - **The user's first look in the game, 2026-10-10 evening** (their words, condensed; HUD v1 follow-up):
    1. "Starting screen took like half a minute without any progress": show progress while the game starts.
    2. "Room info does not follow any guidelines. Shows a lot of info, i think not in developer mode?" and "Roominfo also
       takes too much space on the right side", "Description should be a tooltip": the room as the spec's compact MUME
       prose (§4), developer details only in developer mode.
    3. "There is no gradual window drawing. I'd like lower right corner to be almost fully transparent, though text should
       appear, if it reaches this side."
    4. "The window should also be automatically resizing downwards, when there is space" (the spec's Autoresize).
    5. "The HUD design had specific layout. For secrets. For colours. ... Check the HUD design doc."
    6. "The avatars are all a bit too small, details are lost ... your own avatar could be bigger." The name's position:
       unsure.
    7. "Do show skills, log window, stat window, buttons etc. There should be a way to disable all in menu, but default is
       as in the game. Where is all of it?" (they did not show).
    8. "Minimap could in theory also be transparent? Or almost transparent. Just the actual map be drawn."
    9. "All windows and bars should be attached to the window edges, not floating with some margin."
    10. "Log window should also be almost transparent in Log mode."
    Also from the start log: "OpVectorExtractDynamic is not supported yet" x10 and 1 of 144 shader kinds not made in the
    warm-up (a shader indexing by a variable: likely a floor shader or the avatar circle); "4 hand positions no longer
    match (1 frame_rejected, 3 room_not_in_frame)"; the land fill blocking the main thread 200-390 ms (frames 594-603).
    **Second round (branch hud-v1-r2, 2026-10-10, not seen on screen):** 2 the room as §4's prose (MUME's sentences,
    "Exits: north, [east]", door names under them, the number/Copy/Details under that; the description the name's
    tooltip; the developer's fields only in the Details window), 330-390 px; 3, 8, 10 fading grounds (HudFade), none
    under the minimap; 4 Autoresize downward, per profile; 5 secret doors left out of the exits line while shut, named
    under it; 7 the parts shown in the game or not, View › HUD panels hides them (they were hidden by design until
    MUME's Char.Vitals came, not by a saved setting); 9 regions on the window's edges; the capture mark and the log
    header's collector words are the Developer menu's; the shader warning (vectors indexed by a variable, rewritten).
    1, 6 and 11 (start progress, larger portraits, wrapped names) in branch hud-v1-r2-b.
    - Open questions: (a) the player's name above the bars beside the portrait, as the mockup has it, kept: is that
      where the user wants it? (b) how transparent is "almost"? Now the room's ground 0.55 at its corner, the log's 0.30,
      the lower right's 0.16, the minimap none (HudFade's *_ALPHA). (c) colours: the default stays the user's
      "charcoal, parchment and metal" of 2026-10-10 over the mockup's cool near-black, white and #ffd166 gold
      ("classic" is nearer the mockup): should the default follow the mockup after all?
    - Not done: room font size and normal height controls (§4 per profile: only Autoresize is), the reduced-motion
      setting (none exists), the room's entity hit regions beyond one row per figure (rows never wrap).
  - **The user's second look, 2026-10-10 evening (HUD v1 round 3, branch hud-v1-r3, not seen on screen):** 1 the stats
    panel as the mockup (bottom up: system buttons, equipment buttons, a rule, the modes, "OB 60 · DB 42 · PB 55"); 2
    equipment quick buttons (Sword, Shield, Travel gear; a right click edits word and command, kept per character); 3
    and 12 the system strip as framed buttons; 4 the modes as bare words, a click opens every value and a pick sends
    `change mood|spellcasting|alertness <word>`, bold moods and quick/fast casting highlighted warm; 5 alertness drawn
    only while not normal, its room kept; 6 a N/S needle on the minimap turning with the camera (FPS and orbit); 7 the
    portrait 16 px further left; 8 a mage's starter cells, Ennor's own spells (data/ui/skills.json `starters`); 9
    "Target: … Door: …" over the cells; 10 the picture picker (right click a cell, or click an empty one); 11 F1-F12
    are the twelve cells (attack/bash/assist/rescue lose their F keys; KeyMap preset "classic" brings them back); 13
    MMapper's link and the role under the minimap; 14 the log's header (collecting, the expand button) gone, Ctrl+T
    only; 15 Ctrl+T opens the log wider too (up to 48% of the width, clear of the action block); 16 the prioritised
    Log in play (ranked lines while Session.State has `log`, the full stream otherwise and in Ctrl+T's reader; route
    `screen` lines float; a right click on a Log line opens LogRuleEditor).
    - Open questions: (a) ANSWERED 2026-10-10, the user: "One click opens menu. bindings are for speed": keep the
      list on one click; quick swaps belong on key bindings. (b) the equipment
      defaults (`wield sword`, `wear shield`, `wear all`) are plain MUME commands, not his powwow aliases: which three
      should they be? (c) ANSWERED 2026-10-10, the user: "Slots F1–F12": every character starts on the slot plan (F1-F12 the
      twelve cells), not on the "classic" preset, which stays only for whoever picks it. (d) ANSWERED 2026-10-10: "Skills do
      not matter atm, just testing": the guessed starters stay. (e) ANSWERED 2026-10-10: "Just do normal and paranoid
      for now". (f) the system strip as framed buttons: the user "will check the buttons".
  - **Round 4 (branch hud-v1-r4, 2026-10-11, not seen on screen):** the room's name bold and two sizes up, the exits
    line a size up in the title colour, the doors' line, number, Copy and Details quieter; a known door, secret or not,
    on the exits line again ([west] shut, (west) open; the panel's lowercase, as MUME writes it; the user wrote
    "[West]"); the hero frame over the room panel by 1.5 portraits, the room's lines beside it stopping short of it
    (InfoBar.set_cover()); no XP bar on it; the scroll bars of the room's lists and the log on the left; the prompt's
    flags as its capital letters C R S W (H while hidden); "Wimpy N" after OB/DB/PB (the HP bar's mark was there).
    - Open: R against S in the prompt's order, and H's place, were not in the logs (C R S W H used); people's sentences
      beside the portrait are cut ("fightin…"): wrap them, or shrink the overlap? Is the lowercase [west] right?

- **Map areas from far out (branch map-areas, 2026-10-11, not seen on screen):** tint and outline of the cells near rooms
  from a third of the whole-map size out (CameraController.AREA_START_SHARE). Open: the tint's strength and line width
  wait for the user's eye; automatic model picks are not noted in the log yet (they are not the mob database's).

## 10. Other UIs: dialogs, wizards, communication

- **10.1 Shops** (F M · U L · I M · C M) *user asked, 2026-09-29*. Start at `docs/dialogs-handover.md`; the design is
  `docs/shops-and-guilds.md`, the packages spec section 34.
  - **Built (2026-09-30), v1, not yet tried live:** MMapper reads the shop's `list`, `buy` and `sell` and runs them
    (what v1 does: history in docs/history/todo-done-2026-10.md)
  - **Next:** P1 in the handover: `list <number>` (each piece with its price and state), `show`, `value`, `mend` with
    the receipt, `resize`, the refusals, pet shops and stables; P3: "You are welcome in ..." from `info` so an orc gets
    no dialog in Bree (`welcomed_here()` is a stub).
  - **Decided (the user, 2026-09-30):** the window's filter drives MUME's filtered `list`s; the plate shows on a click;
    1 gold = 20 silver = 2,000 copper (lauren, celeb, busc are the elven names); bars, stables and hidden shops are not
    all flagged; any output may be paged; MMapper does the parsing and the complex command handling, may send any
    command and set `change viewer external`, and survives the player changing it back.
  - Open questions: whether MUME sends a GA after the pager, today's `list` format, and every reply never seen in a
    log (itemized list, value, can't afford, won't buy, a refusal for race or side). *live*
- **10.2 Guilds** (F M · U L · I M · C M) *user asked, 2026-09-29*. Start at `docs/dialogs-handover.md`.
  - **Built (2026-09-30), v1, not yet tried live:** MMapper reads `prac` (the teacher's table beside a guildmaster,
    (what v1 does: history in docs/history/todo-done-2026-10.md)
  - **Next:** P2 in the handover: the skills teacher's table (none in a log), out of sessions and "cannot teach you
    more", `train off|on` and `train status`, and `Char.Skills` in the character sheet's "Language and skills".
  - Open questions: the refusal lines and `train status`. *live*
- **10.3 Communication** (F H · U L · I M · C M):
  - speech bubbles over the speaker (speech feeds only the Comms tab today);
  - a view for tells and channels beyond the Comms tab (`Comm.Channel.Text` is counted but not
    copied, to avoid doubles);
  - nothing uses a `character`, `player`, `enemy` or `familiar` element on its own;
  - `<magic>` reaches the `on_magic_seen` stub, which does nothing until a live session shows how
    MUME nests it *live*;
  - decoding garbled spell words with `magsubs.pow` *user*, since it shows more than the character
    understood.
- **10.4 The character sheet** (F M · U M · I H · C L) *user asked, 2026-09-29*. The first window landed
  First window landed 2026-09-30, `info` head read 2026-10-02; history in docs/history/todo-done-2026-10.md.
  shows of it one plain line in Who (title, sex, age) and one in Progress (played, session). Left: height, weight,
  perception, alignment, welcome and the alertness' source have no place in the window until its design is
  settled, and the two new lines do not move their parts' dots.
  Open:
  - `info` is confirmed by the user's paste of 2026-10-02 for a level-2 Eriadorian (`docs/live-checklist.md`, step
    7, lists what it does not show: other races and levels, acts of war, several welcome lines); the message
    MMapper sends for it is worked out by hand and not yet seen from a build (*live*);
  - the look beyond "ugly first" *user*;
  - whether the doubt rules (`mark_stale()`: gear worn or removed, a new mood, an item picked up or dropped)
    match what MUME changes (*live*);
  - the sheet and the inventory, both centred, overlap.
- **10.5 Others' gear and the mob panel** (F H · U L · I L · C S). `show_others_equipment()` (a
  mob's gear into MobDatabase) and `show_peek()` are stubs. The mob panel could say "Body from the
  notable table: <key>".
- **10.6 Inn, post and stables** (F M · U L · I L · C M). The inn dialog is built (2026-09-30, v1): Offer, Rent with
  a confirmation, Retire in MUME's two steps (the repeat only after it asks), ids 480-499. Post is the reader's
  (10.11), stables go with P1 of `docs/dialogs-handover.md`. Open: `offer` with confiscated gear and paying for it. *live*
- **10.7 The room panel's weather line**, such as `Night · waxing moon · rain` (`describe()`
  exists) *user, other session*. A tooltip for it would break the no-tooltips-in-play rule.
- **10.8 A filtered tab beside the whole stream** (F H · U M · I M · C S) *user asked, 2026-09-29*.
  "Tabs: one with all, one filtered." Main has everything, and the sorted tabs keep MUME's colours (FIX.7, done 2026-09-29).
  - **Open questions:** what does the filtered tab leave out: prompts, room descriptions, combat
    spam, something else?

- **10.9 Creating a character and the new-player wizard** (F M · U M · I H · C M) *user asked, 2026-09-30*. Designed in
  `docs/login-and-wizards.md`; P8-P9 in `docs/dialogs-handover.md`. Login and choosing a character belong to 11.8 and
  11.9 (another session's; built there: `MMapper.Account`, `src/hud/account_screen.gd`).
  - Creating: a wizard (name, side then race, sex and subrace, alignment, stats, a play style that is not a class)
    following MUME's prompts after 11.9's `create <name>`.
  - Later, a new-player wizard from docs.mume.org's newcomer pages (just updated) and `help newbie`.
  - **Decided (the user, 2026-09-30):** the map loads behind the login; one profile per MUME character; a new profile
    can import settings and knowledge from another; the profile can be set up from the same screen (passed to 11.9).
  - Open questions: the creation questions are in no log. *live*
- **10.10 Trophies** (F M · U L · I M · C S) *user asked, 2026-09-30*. Built (v1): MMapper reads `trop`
  (`MMapper.Char.Trophies`, with the totals), `Game › Trophies` opens a sortable, searchable table. Next (P5 in
  `docs/dialogs-handover.md`): a button in the mob panel (F7) and the mob's kills and knowledge shown there.
- **10.11 The reader: help, news, boards and mail** (F M · U L · I M · C M) *user asked, 2026-09-30*. MMapper sets
  `change viewer external` and routes viewed texts to `MMapper.View.Text` (built; the client only keeps the last
  text). Next (P4 in `docs/dialogs-handover.md`): the reader window, help through `help -v` with "see also" links, news, boards at a
  board, mail at a mailbox; then writing mail and notes through `change editor external` and MMapper's remote edit.
- **10.12 Bars and games** (F L · U L · I M · C M) *user asked, 2026-09-30*. A bar is a shop (its `list` sells drinks
  and food) and uses the shop window. Chess at the inns' and bars' chessboards (help `chessboards.txt`: `look at
  chessboard`, `move e2 e4`, `setup`, `clear`, `takeback`, `place`): a board window, click a piece and its square.
  Blackjack at a dealer (help `blackjack.txt`: `say Tell me how to play`): a small table once the dealer's words are
  captured. Dice and `flip coin` need no dialog. P10 in `docs/dialogs-handover.md`. *live* for the chess board's text and the dealer.
- **10.13 Groups**: see section 12 (the frames landed as 8.1 phase 2; the roster's Add, Remove, Transfer and Leave go there).

## 11. The rest of the commands and important game modes

- **11.1 Explorer mode** (F H · U L · I H · C M) *live, screen*. Discovery mode is built
  (Map > Discovery mode; docs/explorer-mode.md, "Discovery mode as built"; `tests/discovery_smoke.gd`).
  What is left:
  - *live*: that MUME lists an opened secret door without "closed" in `Room.Info` and
    `Room.UpdateExits` (the design's open question 1), the order of `Room.Info` and MMapper's
    position (question 2), and what an old character is shown of the secret doors it knows.
  - *screen*: a look at it -- the land where nothing is discovered, the eyes' three rooms ahead, a
    secret door found, a model standing once its way in is known. Ask first.
  - A room entered in the dark (`Room.Info` without an id) is not discovered. Pair it with the next
    position, one step from the last room at most, and mark it `dark` (design, "Dark rooms").
  - The start clusters (the Halls of Mandos, the dungeon under Barad-dûr) as special places the
    whole-map view leaves out. (`local:` rooms are re-keyed by their fingerprint after a map
    re-export since 2026-09-28: `ProfileKnowledge.rekey()`.)
  - Offline journeys: visits by known ways offline, "Pray to ..." from `races.json` (five landings
    only `likely`, none for the Shadow), a stand-in for search (Q12, Q13 *user*).
  - The mob panel leaves out the imported sources with the mode on; a per-profile "creatures met"
    set could let it show the rooms of the creatures met.
  - Decisions *user*: Q8, the looks a room takes from its neighbours, which read the whole map for
    now; Q9, which room-panel words a room entered shows (all of them now); whether a room known
    only from the dark shows less.
- **11.2 Doors as commands** (F H · U L · I M · C M), from powwow ideas #1-#3:
  - A current door, shown on its frame, with keys for open, close, lock, unlock, pick, block and
    break by `door_name`. The current door is the one last bumped, found or looked at, plus a slot
    for the one someone else touched.
  - Close or block behind you using the reverse exit's name, sendable before the new room is
    confirmed.
  - Door events on the frame: blur, bright light, gave away, shatters.
- **11.3 Actions with no visuals yet** (F H · U L · I M · C S-M each):
  - sneaking (`Crouch_Idle`, `Crouch_Fwd`);
  - wading in the shallows (the walk is kept, the feet on the marsh's ground);
  - climbing across a side (a CLIMB exit that is not a way up or down: the body walks);
  - carrying a light (`Idle_Torch`, `Idle_Lantern`);
  - getting, eating and drinking (`PickUp_Table`, `Consume`);
  - throwing and shooting;
  - boats and ferries;
  - death and rent;
  - searching and secret doors found;
  - scouting.
- **11.4 PK play** (F H · U L · I M · C M), from powwow ideas #5-#7 and #10:
  - a session-only list of enemy players seen;
  - where they went: a short-lived mark on the exit ("west, 5 s ago"), and an arrow for a tracks
    line;
  - a PK flag that pauses automation (the gatherer, auto-replies, walking from the room menu) after
    an enemy is seen;
  - noise with a bearing, as a ping at the view's edge. Marks on the minimap conflict with its
    closed list *user*.

  Also listed there as candidates: a deathtrap guard on live moves (check whether `request_room`
  covers them), a spell-effort slot, stored-spell counts, blind and phial cooldowns, poison and
  portal alerts, and private notes on players.
- **11.5 A map-less mode** built only from GMCP `Room.Info` (F M · U L · I M · C L). It waits for
  the own coordinate system.
- **11.6 Builds** (F L · U L · I L · C M). A web build is useless until the map XML can be served
  another way, and the single-threaded Web export templates are not installed (a download, so ask
  first). Only the Web export preset exists; Windows and macOS presets must include `data/*.json`.
  That is the porting session's area.
- **11.7 Actions: hit, flee, stat, score** (F H · U M · I M · C S) *user asked, 2026-09-29*. Built 2026-09-30 in
  two passes (CHANGELOG), not seen live or on a real screen. The user: "I think it will sit at the bottom ... We
  can start with something simple and ugly though", then "The UI is a bit bulky, edgy ... mimic the MUME 'UI'". So:
  Built 2026-09-30 (the band's parts); history in docs/history/todo-done-2026-10.md.
  top (`effect_bubbles.gd`), and received tells floating on the left (`floating_messages.gd`). Stat, score and info
  are buttons on the character sheet (10.4). Left:
  - real skills and spells from the character's `practice` list in place of the placeholder (8.11), and icons;
  - live: the player's Group member's hungry/thirsty/poison flags, Char.Vitals' `alertness`, group talk's tag;
  - a proper design (the user: "we need a proper design after all") *user*;
  - **Live**: whether MUME sends Char.Vitals' `sneak`, `swim`, `climb`, `ride`, `ridden`, `hidden`,
    `spell-effort` and `mood` while the matching `change prompt` field is off, and at login; which `climb`
    value MUME's "normal" mode gives (null is shown as off); the spell-effort and mood orders
    (`src/session/char_modes.gd`; handover study prompt-gmcp-study.md). GMCP only: the user dropped the
    MMapper.Char.Modes package and its reply-parsing fallback on 2026-09-30 (the climb "normal" question stays
    with live-checklist item 40);
  - the target's health word exists only for the opponent (`opponent-hits`); a picked figure that is not
    the opponent shows "—", and the buffer (`buffer-hits`) is not shown yet.
- **11.8 Log off, and a quick login** (F M · U M · I M · C M) *user asked, 2026-09-29*. A proper log
  off (rent or quit; closing the MMapper link now just drops the connection). FIX.4 gives it the
  game state: `MMapper.Session.State`'s `game` is "rented", "quit" or "menu" once MUME is back at
  its menu, and the client already shows that quietly (`game_away` in `map_playground.gd`), so a log
  off button only has to send `rent`/`quit` and a login button can show while `game` is not
  "playing". A quick login for an existing character: MMapper's account auto-login
  (`rememberLogin`, the keychain password, GMCP `Char.Login`) exists; tie it to the profile (9.3).
- **11.9 MUME accounts** (F H · U H · I M · C M) *user asked, 2026-09-30*. First pass done 2026-09-30 (CHANGELOG
  First pass done 2026-09-30 (MMapper d997ff38, `MMapper.Account`, `src/hud/account_screen.gd`); history in docs/history/todo-done-2026-10.md.
  `list`, `list <sort>`, `play <name>` and `create <name>`, and plays the profile of the chosen character. Open:
  - a current sample with the user's settings (the user will paste one) *user*, and a check against a live MUME
    (*live*);
  - making a profile from a row where no profile plays that character (race and class are in the row);
  - the quick login (11.8) tied to it;
  - whether "rented"/"quit" should show the screen too *user*;
  - the profile decisions (the map loads behind the login, one profile per MUME character, import from another
    profile, set up from the same screen) are in 10.9 and `docs/login-and-wizards.md` "Decided".

  - **Live test, 2026-10-03 (the user, release build of main 61e160a6 with MMapper 5b4d827d):** the account's
    character list did NOT load by itself at login; it appeared only after clicking **Refresh**, and then needed
    **More** to load the rest (MUME's pager). Expected: the list loads on its own at the account menu and pages through
    without a click. The user will provide a capture (capture-everything was on). To check against it: whether MMapper
    sent the account list package at the account menu, whether the client asked for it, and whether the pager's
    "More" could be answered quietly (MMapper's quiet command, 5b4d827d, refuses while a pager is open).
## 12. Group support

- **11.10 One start screen: the account menu with a profile per character** (F M · U H · I H · C L) *the user,
  2026-10-04, "likely high prio"*. Today the client starts with a profile selection, and the MUME account's character
  selection comes later (11.9's screen); combine them. The flow the user sketched:
  - The first window asks: **play offline** (for now) or **log in**. The client connects to MMapper right away unless
    offline is chosen.
  - After logging in, the account's characters are listed with the profiles stored for them: **one profile per
    character**. Selecting a character loads its profile and plays it.
  - A character never played in the client gets a profile on first play, where the game mode is decided (today's
    profile creation, 10.9 and docs/login-and-wizards.md "Decided").
  - The MMapper connection is kept the whole time. After a disconnect, likely back to the first window (login or
    offline).
  - Folds in FIX.61 (the Info button, a click selects for Play) and 11.8's quick login.
  - Open questions: when the actual connection and login happen (at start, or on "log in"). Whether to store the
    password: MMapper already has an account auto-login (`rememberLogin`, the password in the system keychain, MUME's
    GMCP `Char.Login`, see 11.8). Check that it works with the user's MMapper build (worktree builds use
    `-DWITH_QTKEYCHAIN=OFF`) and whether MUME offers a token instead of a password. What the first window shows while
    MMapper is not running. A design note with options for the user first, then build.
  Design note docs/start-screen-design.md written 2026-10-04; built 2026-10-04 (branch start-screen, MMapper start-screen-remember 6d0d51a9, not merged); history in docs/history/todo-done-2026-10.md. Open parts below.
  - **Decided by the user, 2026-10-04** (docs/start-screen-design.md, "Decided"): connect only on "Log in"; MMapper's
    keychain login silently, plus a "Remember me" checkbox that tells MMapper to remember on its side; MMapper not
    running: a message and "Try again"; after a disconnect, window 1; offline: listed like the account menu, but the
    stored profiles; Log off: `rent` at an inn with the innkeeper's days and money, elsewhere drop the link, or Quit
    confirmed twice with the warning that it drops all equipment.
    twice; src/app/log_off_controller.gd). Unverified live: all of it; to check: the remembered login silent with
    the user's keychain, MUME's reply to `info <name>` at the menu, `quit` with equipment (whether MUME asks again).
- **11.11** done 2026-10-04: The character sheet takes all of `info`; see docs/history/todo-done-2026-10.md
- **11.12 Quests: track them, show the accomplished ones** (F M · U L · I M · C L) *the user, 2026-10-04, "late
  TODO"*: MUME has quests; the client could track the ones under way and list the ones done. Find first what MUME
  states about quests (help files in mume-help, the logs) and what MMapper can parse.
- **12.0 Playing with charmies** (F M · U H · I H · C L) *user asked, 2026-10-01: "huge support for playing with
  charmies"*. Charmed, tamed or summoned followers commanded with `order <name|followers> <command>`. What it needs:
  - **On the map:** their own frames under the group's (name, health in MUME's words, following or not, in
    the room or left behind, G.11), their figures beside the player, and the mount handled as one (lead or ride,
    11.10's riding badge).
  - **Order bar:** order all or one to assist, kill the target, rest, follow, stop and flee.
  - **Targeting:** select a charmie by clicking its frame or figure.
  - **Hotkeys:** order hotkeys that fit the controls research (pet bars in WoW, FFXIV and GW2, minions in Diablo and
    PoE).
  - **Typed fallback:** every order also works as a typed `order`.
  - **Charm state:** how long a charm holds and its warnings, from MUME's up, down and refresh messages, since MUME
    gives no durations.

  MMapper side: whether `Group.*` or `Room.Chars` already marks charmies; if not, a `MMapper.Char.Followers` package
  from MUME's follower and charm messages (6.1). Grows from 12.1-12.4, 8.1 and 8.7.

  **Built 2026-10-01 (steps 1 and 2; `docs/charmies.md`):** from GMCP alone, `Group` lists a grouped creature as
  `type` `npc`.
  - The followers' block under the group's frames: one line each, with label, hit points' word, position, dimmed
    out of the room; the ridden mount left out; a click picks the figure and makes it the one for orders.
  - The order bar over the fight row: Assist, Hit, Kill, Bash, Rescue me, Stand, Rest, Sleep, Wake, Flee, to all
    (`order followers ...`) or to the one by its label (`order one ...`); "Label it" for one without a label;
    each button waits for MUME's answer or five seconds.
  - Keys: `order.*` on Ctrl+F1-F4, Ctrl+F9, Ctrl+F12, and `charmie.next` unbound.
  - No automation of any kind.

  **Built 2026-10-01 (step 4, the client's side of `MMapper.Char.Followers`; `docs/charmies.md`):**
  `FollowersState` (`src/session/followers_state.gd`, the group's `following`) merges the package with the group's
  creatures into one list, and is the one place that says what state a follower is in and whether it can be
  ordered (8.13's action model goes under it).
  - Frames: a state pip; "refused" with the count of recent refusals (the stand-in for the charm's age); "lost";
    left and dead fading out; "not grouped" for a follower outside the group; "all lost" in the block's title.
  - Order bar: "Group it" for an ungrouped follower; MUME's `reply` ends a button's wait at once and the pill says
    "no followers here", a bad order or asleep; orders disabled by the package's `here` too.
  - Without the package everything is as before, but that a follower in another room now also says "lost".

  **Built 2026-10-01 (the figures, with 12.1):** the followers stand right beside the player, marked with a ring,
  and a click on a follower's figure is a click on its line (see 12.1).

  **Still open:** MMapper's `followers` branch landing, and all of step 4 *live* (nothing was seen); charm expiry
  (no wording found); orders in first person; `$charmie` in the
  player's own bindings; the user's answers to docs/controls-research.md §8.7 *live*; the choices listed in
  `docs/charmies.md` (the times, "lost" for another room, "Group it" in Assist's place).
- **12.1 Match group members to their figures** (F H · U L · I M · C M). Built 2026-10-01
  Built 2026-10-01 (`GroupState.figures()`, `RoomOccupants.party_places()`, rings; `docs/charmies.md` "The figures"); history in docs/history/todo-done-2026-10.md.

  Left: *user* to agree to the spot (the `PARTY_` constants of `room_occupants.gd`); the members' state and affects
  on their figures beyond the mark (hit points, affects: with 8.2's icons); all of it *live*.
  `Navigator.place_people()` now passes whether the group's spot is a hand's (`RoomOccupants.set_spots()`).
- **12.2 Group frames** (F H · U L · I M · C M): landed as 8.1 phase 2 on 2026-09-30 (see there). The user
  (2026-09-29) wanted to know first what else the group data carries: MMapper's `CGroupChar::updateFromGmcp` was
  read for the fields (no race, no class); the live session is still to come, and what it shows may change the
  frames *live*.
- **12.3 Friends in a fight** (F H · U L · I M · C M), from powwow #11-#12. Built 2026-10-01
  (`docs/group-fight.md`, `tests/friends_fight_smoke.gd`); nothing is sent without a key or a click:
  Built 2026-10-01 (tinted blows, danger edge and rescue, where a member went, six calls as data); history in docs/history/todo-done-2026-10.md.

  Left: all of it *live* (how a group tell arrives, whether Group carries `leader`); the *user's* choices listed in
  `docs/group-fight.md` (the calls' channel: his own `emote says :` or MUME's group tell; Shift+F9; the tints;
  "left east" outside a fight); an `MMapper.Comm` event with the speaker, the channel and the words apart, so that
  the client need not split MUME's speech lines itself.
- **12.5 Scroll buttons: recite a scroll on a friend or yourself** (F H · U M · I M · C M) *user asked, 2026-10-01*.
  Named buttons such as "Heal scroll" or "Azure scroll" next to the fight row and the group's frames: one press gets
  the scroll from its container (`get <scroll> <container>`) and recites it on the chosen target (`recite <scroll>
  <target>`, on yourself without a target). Reciting is a delayed action, so the cast ring (8.3) shows it. Needs:
  - which scrolls the character carries and in which container (from the inventory; 10.x), and the button hidden
    when none is left;
  - the target from the group's frames, a figure or yourself (12.1), so "Heal scroll" on a dying member sits beside
    Rescue;
  - per-character button sets (the key layers, 9.x), the user's own scroll names first;
  - MUME's wording for a recite that starts, finishes, fails or is interrupted, from the logs (docs/action-rules.md
    for what blocks it).
  Fits 8.13's smart panel later: only offered when the scroll is carried.
- **12.6 The group kept in hard sync with MMapper's group manager and GMCP** (F H · U H · I H · C M) *user asked,
  2026-10-01*: "The group in combat might need a hard sync and update with the group manager / support from the
  GMCP". The frames, followers, figures and fight state follow one authoritative source: each full GMCP `Group`
  snapshot from MMapper replaces the group state (a member missing from it is gone), partial updates apply on top,
  and text-line guesses (fled, dying) are overlays a snapshot overrides. Research first: what MUME's `Group.*`
  sends and when, what MMapper's group manager keeps and forwards, where GroupState, FollowersState and RoomChars
  drift from it; fields MMapper drops become a small MMapper package. Given to "RC: Combat looks".
  Built 2026-10-01 (`GroupState.apply_set()`, docs/group-fight.md "One source"); history in docs/history/todo-done-2026-10.md.
  Open: `TargetBar`'s rescue wait released when the member rescued leaves (two lines, in the doc); MMapper's
  `MMapper.Group.Resync` and `leader` (proposed, not built); a live session to see when a Set comes.
- **12.7 Hover cards: a mob's known stats, an item's stats** (F H · U H · I H · C M) *user asked, 2026-10-01*:
  "Show mobs' stats that we know when pointed at the mob with the mouse, as a tooltip sort of. Same with items in
  inventory. Tooltip with stats, though you need to download the stats first, from something like fain3 site."
  - **Mobs:** pointing at a figure shows a small card from `data/mobs/mobs.json` and what this session saw (level
    or tier, aggressive, spells, hits, xp, notes); unknown fields left out, not shown as blanks.
  - **Items:** the inventory's tooltip card (10.x) gains stats (weight, value, OB/DB/PB, damage, affects, slots) from
    an item database downloaded once from a community site (the user's "fain3" site; identify it first) into
    `data/items/` with its provenance, matched to carried items by name and keywords; plus what the collector's
    `identify`/examine captured.
  - Small and restrained, hidden while the camera moves, never in first person's crosshair path.
  - **Done 2026-10-01:** the mob card (`src/hud/hover_card.gd`: the name, what the figure is doing, what
    `mobs.json` has from mobs.yml and the wiki, what an examine showed, where it was met, the sources named; a
    player's and a group member's card; put away by the pointer leaving, a button, the interface, a window or menu,
    the camera moving); the item card's stats block from `data/items/item_stats.json` (`src/session/item_stats.gd`,
    the wiki's 406 items) and what the collector's examine captured. `hover_card_smoke`, `item_stats_smoke`.
  - **Faine's files in, 2026-10-01:** `data/items/faine/` (weapons, armours, shields, misc, as the user saved them),
    Faine first: 800 items, 795 his, 401 also in the wiki, whose differing values sit under `other.wiki`. The
    comparison, the weapons' basis (both lists give the fully enchanted weapon; the card says so) and the
    near-miss names are in `docs/item-stats.md`.
  - **Later sources, saved in `/home/aza/mume/faine/`, not imported** (they could feed the hover cards, the
    action rules and the capture wishlist):
    - herbs, `Herbs.txt`: each herb's room line, what it becomes when crushed, weight and cost, where it grows,
      which lore or quest uses it;
    - herblores, `herblore.txt`: each lore's text, who may learn it, its ingredients and effect, the poisons;
      `herbalkit.txt`: the seven kit upgrades, who gives each and for what;
    - lockpicking, `lockpick.txt`: what a set adds to the skill and where each upgrade comes from;
    - quests, `quest.html`: by region, each quest's place, aim, text, walkthrough, reward and achievement;
    - subraces, `subrace.html`: every race's and subrace's traits and stat changes;
    - `miscinfo.txt`: formulas and numbers (spells, sanctuary, armour, bears' stats; "not necessarily exact");
    - `strategy.txt`: how to do zones and mobs (where, what to bring, what the mob does).
  - **Waits:** Mob fields nobody records: aggressive (only MUME's live flag today), spells,
    hits, xp; level is there for 274 of 888 mobs. The wiki's alignment words ("Beauty", "Sent") are the wiki's own cell
    text, not a parsing fault (looked at 2026-10-01), and say nothing of a side; side, race, aggro group and
    do-not-anger are in the file since then (tools/mob_sides.py). `identify`'s output is not collected (the collector examines only). Value is in Faine's misc list only (`value`, 50 items).
    A look on a real screen and in a live session. *live* *screen*
- **12.8 Who fights whom, from `look`** (F H · U H · I M · C S) *user asked, 2026-10-01*: a room's `look` lists
  "X is here, fighting Y." (and "fighting YOU!"); those lines update every figure's fight state and tethers, not
  only the blows seen. Check first what MMapper's `Room.Chars` already carries; parsing goes in MMapper.
  Built 2026-10-01 (tethers from `Room.Chars` `fighting`; docs/group-fight.md); history in docs/history/todo-done-2026-10.md.
  whom"; `tests/fight_tethers_smoke.gd`, fast). Open: not seen live (whether MUME sends an Update at every change
  of opponent, or only at a `look`); the user's word on the three looks.
- **12.9 Follow and protect a player** (F H · U H · I M · C S) *user asked, 2026-10-01*: actions on a player's
  figure and frame: Follow (`follow <name>`), Protect (`protect <name>`), and their undo (`follow self`, `protect
  self` or MUME's wording); a button plus the figure's click menu; the state shown on the frame. MUME's lines for
  starting, stopping and refusals from the logs; fits 8.13's rules (not while fighting, etc.).
  Built 2026-10-01 (menus, keys `follow.target`/`protect.target`, frame words; docs/group-fight.md); history in docs/history/todo-done-2026-10.md.
  leader's dot on the minimap. Open: no button on the band (the menus and two keys only); the player's own frame
  says nothing when the player leads; `TargetBar`'s Assist still names the leader by its own rule
  (`TargetBar.leader()`), not `GroupState.leader_id()`; not seen live.
- **12.4 The group on the map.** **Built 2026-10-01** on the user's OK of the mock's variant A ("Arrows, names of
  the group members or maybe colors plus small names. Otherwise looks nice."); `docs/group-fight.md`, "The group on
  the minimap"; `tests/group_minimap_smoke.gd` (fast).
  - Built 2026-10-01 (colour per member, dots and arrowheads on the minimap; docs/group-fight.md); history in docs/history/todo-done-2026-10.md.
  - Open: not seen live; the palette and the names' size are the user's to judge; the 3D map (the distant view)
    shows nothing of the group.

---

## G. Gameplay needs from the logs

From docs/player-needs.md (2026-09-29): 147 powwow logs from 2003-2005 in `powwow/logs/logs`, most of
them PK, plus summaries of four elvenrunes.com logs from September 2026. Needs already filed
elsewhere are not repeated here: door keys and door events (11.2), tracks, noise and enemies seen
(11.4), `label` targeting (8.6), affects, the ring and the bars (8.1-8.5), group frames and calls
(12.1-12.3), the character sheet (10.4), carry weight (10.4). The doc ranks them all together.
Line counts below come from `grep -a` over the non-HTML logs, duplicate sessions included.

- **G.1 Which map the player has** (F H · U M · I H · C S) *user*. MMapper's bundled `arda.xml` has
  no hidden doors (`adra.xml` has 2,646), 433 named door exits against 1,714, 23 deathtrap rooms
  against 70, and no Moria (1,227 rooms in `adra.xml`). Of the 92 door names typed in the logs,
  it has 27 and `adra.xml` 73. Door keys, discovery mode and Moria all depend on the richer map.
  Tell the player on load when the map lacks hidden doors, and say where a fuller one comes from.
  - **Open questions:** can a user get a map like `adra.xml`, or does the client have to learn one
    in play (G.2)?
- **G.2 Learn door names in play** (F M · U L · I H · C M), MMapper plus the client. When a door
  name is missing or wrong ("You don't see any thinbranches here.", `bubby.txt`), record the name
  MUME gives in `look <dir>`, in its door messages and in successful door commands, and keep it as
  an overlay line with its origin, or as an MMapper map edit. Nineteen log names are in neither
  map (`oakendoor`, `wolfgate`, `portcullis`, `icedoor`, ...) *live*.
- **G.3 Door alerts** (F H · U M · I H · C S), next to 11.2. "is opened from the other side" (919
  lines in 75 files) goes by in the fight text. Show it on the door's frame and as a short alert,
  and add a close-if-open key that reads the door's state instead of sending blind (3,745 "It's
  already closed!" lines). An automatic re-close waits for G.13.
  The alert built 2026-10-04 (MMapper fd51f9c2 on night-door-by); history in docs/history/todo-done-2026-10.md.
  per change. Left: the close-if-open key (the door row's Close already dims at a shut door, and its key still sends
  blind: a "close only if open" variant), and the door's frame in the world.
- **G.4 Flee risk on the exits** (F M · U M · I H · C M). Flight goes a random way: 2,781 flees and
  1,001 "PANIC! You couldn't escape!". Players fled into a dead end (`dt_fuc~1.txt`), a hostile
  inn (`from.elvenrunes/woland.dies.caravan.txt`), a river (`EPriest_Drowned.txt`) and a pool under
  a bridge (`Moria_drown.txt`), or were stopped by a guard (`sardo.txt`). While fighting, mark
  each exit that is closed, blocked, GUARDED, FALL, CLIMB, water, no-ride or a dead end, and show
  the moves left against what the way out costs ("You are too exhausted.", 37 times in
  `Icedoor_fight.txt`). This is a mark on the exits in the 3D view, not on the minimap.
  The reading built 2026-10-04 (`FleeRisk`, tests/flee_risk_smoke.gd); history in docs/history/todo-done-2026-10.md.
  end (tests/flee_risk_smoke.gd). **The mark built 2026-10-04** (the user: "Mark on exits, I look live"; CHANGELOG):
  FleeMarks (src/world/flee_marks.gd) stands a small plate of those words, a Nameplate in a muted warm colour, over
  each risky doorway of the body's room while the character fights, and none outside a fight; ", few moves" is added
  when the moves are under a quarter (MUME tells no exact cost of a way, so nothing finer is compared). Not seen
  rendered: the user judges it in play.
- **G.5 Deadly places the map does not flag** (F H · U L · I M · C S) *user*. The Chamber of
  Rainbows, which the logs call a deathtrap, has no DEATHTRAP flag, and the fall from the stone
  bridge at Mahal's Wells has no FALL exit. Add hand entries in the shipped overlay layer, or ask
  for MMapper map edits. In `adra.xml` the Chamber of Rainbows is a plain Moria cavern with four
  exits, so the room that kills may be a neighbour: check which one before flagging *live*.
  - **Open questions:** mume3d's own list, or flags in the map?
- **G.6 Guard typed-ahead moves** (F M · U M · I H · C M), MMapper plus the client. Check each
  queued move against the map's exits and the doors' known state before it is sent, and say which
  step would fail ("Alas, you cannot go that way..." 2,392 lines in 112 files). Drop a queued
  `kill` or `cast` once the room changes, and say where the target went ("They aren't here." 4,319
  lines; about 18 times in `cuba.txt` alone).
  The warning built 2026-10-04 (typed-ahead steps walked on the map); history in docs/history/todo-done-2026-10.md.
  (Discovery mode). Left: the doors' known state on the way (only the body's room's doors are known), the movement
  keys (only typed lines are walked), and the queued `kill`/`cast`: once MUME has the line the client cannot drop it,
  so that half needs MMapper's queue or is not possible.
- **G.7 Scouting, alarms and `where` on the map** (F M · U L · I M · C M), beside 11.4's tracks and
  noise. `scout <dir>` results, NPC alarm yells that name a room ("an intruder ... to the east")
  and `where` lists become short-lived marks at the rooms they name. MMapper recognises the lines
  and publishes them as `MMapper.*` events.
- **G.8 Search hints and hidden figures** (F M · U L · I M · C S), with 11.1 and 8.8. In a room
  where the map knows a hidden door that the profile has not found, give a quiet hint to search,
  within the discovery mode's rules. "You feel a hidden presence." (134 lines), "You have found
  ..." and "leaves ... sneaking" show on the figures.
- **G.9 A sun warning for orcs and trolls** (F H · U M · I M · C S). The profile's race, the room's
  sundeath flag and the clock are all there already. Warn before a sunlit step, and show the ticks
  to night ("we can make it this night in 7 ticks", `woland.quakes.mov`).
  **Built 2026-10-04** (CHANGELOG): a step typed ahead (G.6's walk) into a room MMapper flags SUNDEATH, by day, for
  an orc, uruk, troll or olog (Char.StatusVars' race, else the profile's) says "Step 1, east: Market Square lies in
  the sun; night in 7 ticks." (WorldClock.ticks_to_night(): whole game hours to dusk). Left: the movement keys (only
  typed steps are walked), and the ticks to night shown without a step (a badge), if the user wants one.
- **G.10 Water, falls and exhaustion ahead** (F M · U L · I M · C S). Before a step into deep water,
  a CLIMB or a FALL, say what it needs (swim, moves) and warn at low moves or hit points. Deep
  water was retried six times in a row in `some.fights.mov`, and `Silicon_redhorn.txt` ran out of
  moves and died.
  **Built 2026-10-04** (CHANGELOG): a step typed ahead (G.6's walk) says what it asks: "Step 1, east: a climb;
  Anduin is deep water (swim); only 5 moves left." (the exit's CLIMB, FALL, DAMAGE, GUARDED; the room's WATER, RAPIDS,
  UNDERWATER; the moves or, for a fall or a hurting way, the hit points under a quarter), with G.9's sun in the same
  line. Left: the movement keys, and what a climb or swim costs in moves (MUME does not say; a table would).
- **G.11** done 2026-10-04: A follower left behind; see docs/history/todo-done-2026-10.md
- **G.12 The mount** (F M · U L · I M · C M), with 6.1's riding lines. Show where the mount is,
  whether it follows, and its moves (`Mount:Weak`). Warn before a no-ride room ("Oops! You cannot
  go there riding!" 237 lines) and give one key to dismount, lead and ride again after.
  **The warning built 2026-10-04** (CHANGELOG): riding (Char.Vitals' `ride`), a step typed into a room the map marks
  NOT_RIDABLE says "<room> cannot be ridden into" with G.10's other cautions. Left: where the mount is, its moves,
  and the one key to dismount, lead and ride again.
- **G.13 Which helpers MUME allows** *user*. Automatic re-close, tracking, search and flee choices
  may run into MUME's rules on scripting. Decide which helpers only advise and which may send
  commands.
- **G.14 Portals, death and loot** (F M · U L · I L · C M each):
  - a key book of portal and `watch room` keys by place;
  - after a death, mark the corpse's room and the way back from the Halls of Mandos or the prayer
    city; **built 2026-10-04 as text** (CHANGELOG): the room panel says "Your corpse: <room>, 12 steps: 3e n 2w ..."
    after each position (CorpseRoute, the shortest walk over the rooms entered), and "Your corpse is here." at it.
    Left: a mark on the map and in the world;
  - a corpse panel with one-key get, and the carry limit from `MMapper.Char.Burden` (10.4).
- **G.15 The logs as parser tests** (F H · U L · I M · C S), in MMapper. Door events, track lines,
  noise, yells, "didn't follow" and refused-move lines taken from the logs, as cases for MMapper's
  classifiers. MUME's text has changed since, so check each against a live session *live*. Done
  for `stat`, `score` and `info` (MMapper's `TestCharLines`, 2026-09-30).
- **G.17 Call the gatekeeper: `call` and `say open` on the quick panel and a key** (F H · U H · I S · C S) *the user,
  2026-10-04: "gotta add something for 'call' at portcullis and other similar gates 'call' and 'say open' great
  candidates for the quick panel may be even hotkey. I had one back then."* At a gate a keeper opens (portcullis,
  city gates, the warded doors that answer `say open`), the door row (8.13 step 6, F5-F8) offers **Call** and **Say
  open** beside Open/Unlock/Knock, and a key sends the one that fits the current door (`$door`). Which doors take
  which: from the door's name and MUME's replies to `open` there (a refusal pointing at the keeper), learnt in play
  (G.2) and kept per door; until known, both are offered at any gate-like door (portcullis, gate, wolfgate...). The
  user's old client had such a key: worth asking what it sent.
  - Built 2026-10-04: Call and Say open on the door row, key actions `door.call` and `door.say_open`; history in docs/history/todo-done-2026-10.md.
    in data/ui/action_rules.json (Say open unverified: not in the logs).
  - **The user, 2026-10-04: "Knock, call and say open, though call and say open are usually munually exclusive.
    Either its inside and there are guards or its outside and you call".** Built (CHANGELOG): Knock is back on the
    row; Call stands where no guard is in the room (outside), Say open where one is (inside: DoorRow.guards_here(),
    by the words of the creatures' names); their keys send either anywhere. The row is one button wider than before
    G.17 and still stands whole beside the smart panel and the orders (door_row_smoke).
  - Open questions: which keys to bind Call and Say open to by default, and what the user's old client sent?
- **G.16 What the logs cannot settle** *live*. Exit decorations (`*x*`, `^x^`, `()`: which are
  MUME's and which the player's scripts), the prompt letters `C` and `W`, the zones that seem to be
  gone (the Tower's Basement and Prison, the Burial Crypts, Kormock, Morgul Vale), and anything
  about modern non-PK play, which neither the old logs nor the elvenrunes summaries show.

## P. Performance

The plan is in docs/performance.md §3; CHANGELOG "Faster: why it slowed down, and the first fixes"
› "Left for later".

- **P.0 MMapper stops rendering while mume3d is attached** (F H · U H · I H · C S) *user asked, 2026-10-01*. Done in
  the MMapper fork (`db/frontend-protocol-impl` 9942128c, CHANGELOG): no frames, no heartbeat timer and a hidden canvas
  with a "paused" label from the first frontend client to the last; Preferences > Graphics > OpenGL, "Pause map
  rendering while a frontend client is attached", on by default. Left, *other machine*: the GPU time saved on the
  ThinkPad's iGPU (`sudo intel_gpu_top -l -s 1000` for 60 s over the same walk with the setting on, then off: Render/3D
  busy, each client's share, mume3d's frame time); never seen on a real screen; Wayland untested (the desktop runs
  MMapper with `QT_QPA_PLATFORM=xcb`).
- **P.1 Batch the built world per 4×4 block (B1)** (F H · U M · I H · C L):

  | What | Batched as | Draw calls |
  | --- | --- | --- |
  | Walls | one MultiMesh per piece and material | ~2,170 → ~100 |
  | Props | merged per material | Bree 1,548 → 286 |
  | Vegetation | per block | forest 2,538 → 925 |
  | Terrain | one material, per-room data in a texture | 161 → ~20 materials |

  At zoom 150 a view now draws 4,715 (Bree) and 7,955 (forest; 38% more since the variance work).
  Watch faded walls, hidden copies of shared walls, prop holder nodes and block rebuilds. Needs P.2
  first.
  - State 2026-10-02: the design and probe on main (081acde2, docs/batching-design.md); L0 and L1 landed (185d3200: prop meshes 1,328 -> 224, Forward+ draws at zoom 150 3,195 -> 2,117); L2 (small props cast no shadow and fade beyond ~70 m) prepared on worktree-agent-ab1b956495eb4a347, waits for the user's look; L3+ (BlockBatcher) after.
  - **The user, 2026-10-09**, on the GPU side of the perf study (the floor shader made cheaper, small props without
    shadows and faded beyond about 70 m, i.e. this L2, and the P.8 shadow items): "All of this sounds like must
    have." (L2 itself landed on 2026-10-02 as cf62f072, src/placement/prop_detail.gd; the "waits for the user's look"
    above is stale.) Left with it: the meshes that still cast at full detail inside the sun's reach, the imported
    ones without LODs (139 of 411 in Bree, 2026-10-02; the Meshy and Tripo models since not counted).
- **P.2 Share procedural materials**: done 2026-10-02 (80015c40, CHANGELOG). Left for P.1: the Palette shader materials
  (the bulk of a window's ~398), and transparency per instance if a fade ever needs it.
- **P.3 Room data on worker threads (B2)** (F M · U M · I H · C L). A room costs 4-9 ms, built one
  per frame: 66-74 ms of streaming per open-country step, and 1.3-1.8 s to refill after a
  relocation; towns never catch up. Compute the resolve, boundaries, roads, relief and prop slots
  off the main thread, and only attach nodes on it. Medium-high risk.
- **P.5 Figures (B5)** (F H · U L · I M · C M). Pool built rigs per model, then bake the retarget
  per rig (it costs 0.02-0.04 ms per figure per frame). A model's first use costs about 70 ms; the
  first load of each kit piece was never isolated. 30 standing figures add 2.2-3.3 ms and about 560
  draws.
  - **The zones' models ahead** (the user, 2026-10-02: "We actually know all of the mobs that ever show up in
    different zones ... models may be preloaded"; `docs/perf/figures-2026-10-02.md`, "The zone's models ahead").
  Done 2026-10-01/02 (`ZoneModels`, seed `data/mobs/zone_models.json`, `ZonePreload`, `RigPool.warm()`); history in docs/history/todo-done-2026-10.md.
    Left: a walk of real zones *live* (`docs/live-checklist.md` N); rooms without an area on the map (4,348) file
    nothing: Room.Info's area could name their zone; the seed's names are the database's, not Room.Chars' own
    spelling, so a kind with several models may be seeded with another of them; the seed is refreshed by hand
    (`tools/import_mobs.py` says so when it ends); pinned scenes are never let go (as for every model met); a
    merge is not idempotent (a file merged twice counts twice).
  - **Done 2026-10-02**: figures pooled (38c0bf8e) and each zone's models preloaded from play and a seed (4ac30dde); left: a real zone walked live, and the arrival's own 4-6 ms.
- **P.6 Hill relief on the GPU, or cached (B4)** (F M · U L · I M · C M). It is 2.3-4.1 ms of a
  hill room's roughly 9 ms. `MapTerrain.ground_at` walks every shaped room per lookup and must still
  agree with the result. The terrain shader is shared with the weather session.
- **P.7 A smaller radius while running (B7)** (F H · U L · I M · C S) *user*. Radius 4 makes a step
  about 2.4 times cheaper and streaming about 3 times (54-70 ms against 170-217 ms per step), but
  shows less of the map.
- **P.8 Smaller fixes** (F H · U L · I M · C S each):
  - **Forward+'s GPU time on the iGPU** *other machine*: on the ThinkPad's Intel iGPU it went from 34 to about 56
    ms (`docs/perf/igpu-2026-09-30.md`, "Reruns" and "Round 2"; 44.5 under the performance profile): 10d794d costs
    15 ms, which no single toggle explains (the shadow pass 5.2, fog 2.1, sun gain 1.4, the split sun pass 1.2), and
    d5b5b24's floor hash 7.5 ms, hashed for a third of the multiplies since (88994e6), not measured there. Next:
    round 3 on the laptop when the user is there *user* (`tools/igpu_rerun.sh --round=3`,
    `docs/tasks/igpu-rerun/TASK.md`): 10d794d's shader edits put back one group at a time, and `main-oldhash`
    against main for the hash.
  - **What the iGPU CPU report left** (2026-09-30, ThinkPad T14: the main thread about 11 ms a frame whatever the
    zoom, walking about 7 ms more). The frame rate cap, the loading panel asleep, the lights applied on change, the
    walls' fade on a glide, the lids synced after a step and the HUD's canvas landed on 2026-09-30 (CHANGELOG); none
    of it was timed on the iGPU but the HUD (about 0.3 ms there). Left: `window_rooms()` is most of the rest of a
    step (0.45-0.85 ms on the NVIDIA box, `MapLayout.near_point`); the tooltip and the surround are about 0.05 ms a
    frame each.
  - The collector's word index (2 ms at 40-60 carried items, was 52-107) and the saves of `exits.json`,
    `items.json` and `knowledge.json` on a thread of their own landed 2026-09-30; neither was timed live or in the
    running game.
  - `RoomCeiling.area_votes`' map-wide index (40 ms, once per process, in the first frames after the first-person
    toggle) could be built on the loader thread.
  - Cache `RoomLayout.known_role`'s split phrases; they are most of the 30-40 ms a crowd of 30
    costs on arrival.
  - `MapLayout.near` uses `Array.has` over up to 289 rooms, 0.25-1.4 ms per step.
  - In the whole-map view, lids still draw (`update_roofs` sets `roof.visible`, no longer every frame), and
    the prop tooltip walks the hidden room views.
  - A step through an exit to far coordinates rebuilds the whole window (264 rooms at once on the town walk). The
    window builds within its frame budget (`FrameBudget`, architecture 1.8), but the rooms are still built again:
    so are level 0's 243 rooms after a step down from a storey of the world (1.6-1.8 s at 60 frames a second),
    which could be kept as an instance left is. (check: whether the step down still builds them again, now that
    level 0's ground is kept in memory.)
  - With no shader cache at all (a new build of a shader, a new driver) the first view's programs are built in
    the first frames after the load; the asset packs' own materials (creatures, props) were never warmed.
    (check: the old figure, a 7.4 s frame off screen on the NVIDIA card and 4.7 s with the warm-up, is from before
    the switch to Forward+, which has no warm-up since 2026-09-30; its cold first sight took about 3.1 s there.)
  - The distant map's level reads each room's ground colour through `MapOverlay.resolve()`, a deep copy per room:
    most of what `MapHorizon.make_rooms()` spends (docs/performance.md, "The start, the storeys and the steps into
    a cave"). (check: whether level 0's steps 5 to 8 changed that.) `configure_side_door()` still runs in the step.
  - Set `visibility_range_end` to about 100-150 on props, rubble and vegetation. At zoom 150 the
    camera pass drew 3,557 in Bree, 1,301 of them props.
  - No shadows from low ground cover (grass, reed, stones, scree, rubble). A 2-split sun is
    optional (−6%).
  - Reuse freed rooms of the same kind (freeing costs 0.35-0.83 ms each).
  - The settled lighting is applied only on change since 2026-09-30. (check: whether `update_status()`, the
    container rings and the lamps still run every frame, about 0.1 ms.)
  - Rain and snow particles run on the CPU at 0.8-1.0 ms a frame (a deliberate choice).
  - Occlusion culling gains little, except in first person in towns and caves.
- **P.9 A cache on disk (B6)** (F M · U L · I L · C L), keyed by `MapCatalogue.source_hash`. Only
  after P.1 and P.3, and possibly unnecessary.
  - **First measurement, 2026-10-09** (`tools/bake_probe.gd`, headless, 30 rooms round Bree 117089, the
    ThinkPad): a room built whole on the main thread (`rebuild_rooms()`) median 32 ms (mean 45, max 199); the same
    room packed as a PackedScene, saved as a compressed .scn, loaded 3.2 ms and instantiated 0.4 ms: about 9x
    cheaper. But a room's file is 300-800 KB (median 298, mean 336; its code-built meshes are embedded), so the whole
    map of about 30,000 rooms would be some 10 GB: not shippable as it is. Not measured: the GPU upload (headless),
    the room's own state that a file does not keep (fading lists, lids, soil shared with its neighbours), a second
    place (the probe's `field` view did not move off Bree). Next, if wanted: what the 300 KB is made of (meshes
    shared between rooms saved once, arrays without the scene), and a cache filled as rooms are visited instead of a
    bake of the whole map.
  - **The POC, 2026-10-09 (9806bda5):** not rooms but their RoomPlans plans (bands' bodies, floor arrays) baked for
    the whole map (`tools/bake_rooms.gd`, src/rooms/room_bake.gd; read with `-- --bake=DIR`): 22,244 files, 147 MB,
    32 min; plans made live match their bake (47 checked, 0 differ). An Old Forest room 66 -> 43 ms median, 88 -> 72
    mean: a third, since the bands' setup and walls (38 ms), the tail (14) and the ground's growth (9) are still built.
    The test release mume3d-release-2026-10-09-9806bda5 waits for the user's run with and without it. More gain needs
    those parts baked too (they make nodes, so: their results as data, as the plans are).
    **The user's runs, 2026-10-09 (release 9806bda5, a real window, warm caches):** without the bake the Dwarven
    Halls 3.0 s, the land 273 rooms in 24.4 s (89 ms a room); with it the Halls 3.4 s, the land 246 rooms in 15.1 s
    (61 ms a room): about 30 % off the land's build, as measured headless. A first bake run right after a cold start
    (14:33) built the Halls in 41.5 s with waits of 0.6-1.9 s: the cache's background pipelines, not the bake (the
    warm run after it had none of that). One frame of 3.4 s blocked (before.other) after the Halls in the warm bake
    run, not explained; the plain run had none (one run each).
    **Bands missing (the user's screenshot, Bruinen Moor 7050, 2026-10-09):** the bake at 9806bda5 held EMPTY bands for
    every room (the recorder read a band's original context, the body had run in a copy), so baked rooms drew no
    bushes, hedges or rock along their sides, and the 30 % above is partly bands not drawn: void until measured
    again. Fixed on branch `bake-bands` (3d9d2f6c; also the meshes inside material tokens named); the whole map is
    being baked again into the same folder; then the check, a new release and the user's runs again.
    **Measured again with the bands (2026-10-09 15:20, branch bake-bands, the whole map re-baked: 22,221 files,
    388,072 band pieces, 172 MB, 28 min; 70 plans checked, none differs):** an Old Forest room's whole build,
    medians over three runs each, alternating, load 4-5.5: without the bake 32 / 58 / 53 ms (means 52 / 58 / 61), with
    it 35 / 31 / 31 (means 52 / 51 / 51). Within the noise: at most some 10 %. The bands' bodies are not where a room's
    time goes; laying them (their batches, the nodes) and the rest of the room are. The plans bake is not worth
    landing as it is; a gain needs the built nodes baked (the scene probe's 9x at ~300 KB a room).
    Left: (a) done above, but void (bands); `play.sh -- --bake=/home/db/mume/storage/bake/adra-2026-10-09` and
    without, in the Old Forest and outside Bree, their long frames compared *screen*; (b) reach_preload_smoke's timing
    check failed twice at 9806bda5 (52 % against 55, load 5.4, another session's tests running), not rechecked on a
    quiet machine; with no `--bake` the code path is unchanged but a local. (c) The bake keyed by the overlay and the
    code, shipped in the release; Discovery mode.
    Open questions: go on with the bake (the walls' setup, the tail and the ground's growth as data: a larger gain, a
    larger change), or stop at the plans and turn to the rest of the perf study (P.1 L3+, the floor shader, LODs)?
- **P.10 Measurements** (F H · U M · I M · C S) *screen for the GPU parts*:
  - The Intel iGPU was measured off screen on 2026-09-30 (`docs/perf/igpu-2026-09-30.md`,
    `tools/headless_gpu_run.sh`): Mobile fastest (GPU 14-24 ms median), Forward+ slowest, Compatibility between. The
    user decided: Mobile by itself on an integrated GPU, Forward+ on a discrete one (`docs/renderer-choice.md`).
    Left: an integrated GPU picking Mobile by itself was never seen (no Vulkan driver for the Radeon on the Arch
    box, no cage); the Radeon run there (install RADV, cage, wlr-randr) *user*; Mobile's light limit per mesh (8
    omni, 8 spot) under many lamps; the restart on Windows and macOS; every method has a 30-130 s frame on a cold
    cache on the Intel iGPU, and Compatibility's load there one of 129-332 s even warm (unexplained).
  - The phased 30-second real-window run in Bree (room 117089). It would show whether the frame is
    CPU- or GPU-bound, the cost per draw call on Mesa's Intel driver, and the effect of Mesa's
    glthread and `--render-thread separate` (experimental in 4.7.2; `run.sh` does not pass it). It
    also covers skinning, lamps, rain and snow fill, first shader compiles, VRAM, and shadows at
    zoom 60 and 150.
  - The idle spikes (21-23 ms about every 5 s; 58-69 ms with a crowd or a fight) are unexplained.
  - The "after" numbers predate the stairs, variance, local spaces, raised rooms and exit lines
    (Bree has 28% more nodes). Also unmeasured: a step in a crowded room, the tooltip under a moving
    mouse, and HUD draws.
  - Growth: `MapTerrain._toned` went from 3 to 158 entries over 600 steps, and about one untraced
    object is left per step. The memory of the kept level batches (about 2.4 MB for level 0) and of
    the resolve cache is unmeasured.
  - The background save of `mobs.json` was never run while the importer writes it, and neither save
    was timed inside the running app.

- **P.11 Does GDScript run on several cores in a release build?** *Measured 2026-10-01*
  (`docs/performance.md`, "Release builds and threads"; CHANGELOG). Yes, and in the editor binary too: 1.11's
  "threads take turns" was a `%` in a debug build. What queues the threads:
  - `/` and `%`, and every call on an object, in debug builds (the editor binary, the debug template) only;
  - `object.member` from outside the object in every build, release included (8 threads take 50 times as long as one).

  The load's fan-out gains the same 1.2 to 1.4 s (23%) in the release build as in the editor binary, and the
  release build is 12 to 17% faster on one thread. The tools: `tools/thread_bench.gd`, `tools/export_bench.sh`,
  `tools/export_runner.gd`. Left (F H · U L · I M · C S each):
  1. `MapCatalogue.read_nodes()` reaches its `Reading` 44 times by `reading.member`, several times for every XML
     node: take them into locals (and look for the same in `MapElevation`'s readers), then `perf_probe --layout-only` again
     in the release build and the editor binary. The parse is 2.8 times faster on 11 pool threads now; whether it
     then goes further is the test of the finding on real code.
  2. A lasting switch for the serial load (the measurement patched `may_fan_out()` to read an environment
     variable, not committed): an option of `FanOut`.
  3. Not found: why `native_xml` (XMLParser calls and a `match` per node) gains only 2 on 8 threads in the release
     build too, and why `native_split` takes turns in debug builds. A quiet machine and `--threads=6` would give
     cleaner ratios than the shared one did (load 2 to 8).

- **P.12 The instance cache** (F H · U H · I H · C L) *user asked, 2026-10-01; owner: followups (archived 2026-10-02)*: "If you were in
  them, they are cached. Sometimes you flee in/out/in/out. This must NOT take ages." Measured, designed and built
  Built 2026-10-01/02 (`docs/instance-cache-design.md`; `MemoryBudget`, FrameCache eviction, long frames); history in docs/history/todo-done-2026-10.md.
  thrown away while they compiled, fixed in `MaterialLibrary` (twins kept, `keep()`, `keep_under()`, `pin()`). Left:
  1. The surround (step 9's rest): its key still holds the Discovery policy's revision, so with the mode on a room
     found anywhere makes the next entry gather again (19-31 ms); its built bodies are made again from the mesh on
     every entry.
  2. `DiscoveryController.discovery_neighbours()` misses rooms in the frame drawn (a room beside a room found, with
     the higher id, keeps its old side and props: the design's "Found on the way"); `MapWindow.discovery_beside()`
     is the rule a kept frame uses. One line to swap, about one more room built in the frame a room is first entered.
  3. A side's band of growth differs between two builds of one room (`RoomBands`; found by the digest, left out of it).
  4. The budget measured: thousands of rooms hidden in the tree were never tried (a few hundred were), nor whether
     an integrated GPU wants a lower share than the 50 % it now gets like any machine, nor how much of what an
     eviction frees the allocator gives back to the system (the resident size did not fall when 286 rooms went).
  5. First entries: the spaces are left to the frames now (2 at most in a step, 24-65 ms before); the surround is
     still gathered in the step's frame (`step.surround` in frames.jsonl, 19-45 ms), and the frame of renderer time
     after a crossing is as measured before (open question 1).
  6. A session: doors open as a frame is hidden, lids under a live crowd, a real window, the Intel GPUs.
  7. First sight with a cold shader cache held the frame it was drawn in (`draw` in frames.jsonl: 0.4-0.9 s
     entering a town on the RTX card, 134 s at the start on the ThinkPad): P.14, built 2026-10-02.
  - **Done 2026-10-02**: core and window landed (389f316e and after); the room buffer at most 8 GB (run.sh `--room-budget-gb`).

- **P.13 Rooms preloaded by reach** (F M · U H · I H · C L) *user, 2026-10-01; owner: followups (archived 2026-10-02)*. The user: "I would
  try to preload and stream as much as possible in advance. Imagine spamming on the road like 20e s 20e s 20e", and:
  "The problem is, you do not know in which direction the movement goes. You have to preload a radius of rooms where
  you can land within the next X seconds." Stage 1 built 2026-10-02 (`docs/reach-preload-design.md`;
  `tests/reach_preload_smoke.gd`, `tools/reach_probe.gd`): the window keeps built, beside the rooms it draws, every
  room the body can reach by exits within X seconds of spammed moves (`Reach`: four rooms a second; doors open,
  one-way exits as they go, ways up and down and into another frame a step like any), hidden: of the frame drawn at
  rest (the pool, which now travels with a frame put away), of another frame or storey within 12 steps in the
  cache's entry for it, with what the window would draw past the three nearest gates. A step builds nothing and
  wakes what it comes to (the rooms beside the body in the step, the rest four a frame). X follows `MemoryBudget`
  (half of what the cache's low mark leaves beside the rooms drawn and the frames pinned), 3 s at least and 10 s
  at most, nothing under the low-water mark; the moves sent to MUME and not yet walked (`MoveQueue`) raise the rooms
  along their line. Off by `MUME3D_REACH=off` (which `run.sh` set for a test until stage 2). Measured off screen (40 steps at 250
  ms): rooms built in step frames 1 to 0; of what the window wants at the room arrived in, 60 % / 0 % (median /
  least) to 100 % / 53 % on the East Road into the Barrow-downs, 92 / 15 to 100 / 92 through Bree, 93 / 72 to 100 /
  100 at random; long frames 243 to 168, 195 to 108, 237 to 141. X here 10 s (1,279-1,651 rooms), 6.8 s on a
  machine of 8 GB, 4.8 s on one of 4 GB. Found on the way: `GroundCover` set the cover map as a global shader
  parameter again at every step, which made the renderer set up every material of every room built (two frames of
  60-70 ms a step with a thousand rooms kept, less and unnoticed before): set once now.
  Stage 2 built 2026-10-02 (the design's "As built (stage 2)"): a room built out of sight, and every room the window
  draws but the body's, is built in steps (`RoomPlans`): on the main thread as ever but for the bodies of its
  sides' bands and the arrays of its shaped floor (75-90 % of a room in open country: `RoomPhases`,
  `reach_probe.gd --phases`), which a worker makes from plain data and the main thread lays when made; no fact is
  read on a worker; a room built in steps is the room built at once (`tools/room_fingerprint.gd`, 862 rooms). The
  spaces' roots rest with their rooms and are built ahead (`MapWindow.resting_spaces`); an instance's surround is
  gathered ahead in slices and its mesh kept (`InstanceSurround.prepare()`); the tests run with the reach on
  (`MUME3D_REACH=off` switches it off; `MUME3D_ROOM_PLANS=off` builds every room at once). Measured: a room's part
  of the main thread 14.6 / 8.5 / 28.7 ms (mean / median / p90) to 4.7 / 4.2 / 6.4; the reach built standing
  38-41 s to 21-23 s off screen, 16 s to 12 s headless; on 20e s 20e s 20e the fill's long frames 32 to 6 off
  screen, headless 18 to none (the longest frame 107 ms to 17); no space's root built in a step's frame. Found: a
  side's band followed how many sides had been built before it (`band_steep()` appended to the list
  `NatureKit.present()` remembers): fixed, the digest counts the bands again. Left:
  1. **The fill is twice as fast, not many times**: one worker at a time makes the plans (the lane for
     godot#124010: 8-15 ms a room of open country, about 100 rooms a second), and the main thread's part is still
     4-5 ms a room, spread over cached lookups (`MapOverlay.room_props()` 0.4 ms, asked again for each neighbour;
     `TerrainFacts.relief_of()` 0.3, asked five times a room; `cell_grounds()` 0.3; the dressing settled on the
     ground 0.5). More workers need the engine's fix or the band's code proven free of untyped operators.
  2. The first step into a town or the Barrow-downs at speed with no line typed ahead: a third of its view stands
     (30 %; 14 % before); standing at the gate, all of it. The reach refills at a room a frame where it fits a
     walking frame's 6 ms.
  3. A relocation builds its one room at once in the step's frame still (`--first-step=4951`: 306 ms, 283 of it that
     room, which is 13 ms built in a window that stands there: likely the country's kit met for the first time, not
     looked into). The first room of water built in a process is one frame of 150-220 ms (`WaterFlow`'s field).
     A space's root is one piece of 3-15 ms when built ahead.
  4. `InstanceSurround` keeps what it gathered of a storey until the overlay is taken up (`key = ""`,
     `reload_visuals()`); an edit that goes through `rebuild_rooms()` alone (a room's `looks_out`) leaves a storey
     gathered before it as it was -- as a storey stood in before the edit always was.
  5. Not run: a session (`MoveQueue` against MUME's refusals), a real window, the Intel GPUs, Mobile and
     Compatibility, hours of play (the resident size), a profile with thousands of rooms known in Discovery mode,
     5,000 rooms hidden (a thousand cost nothing a frame, still or with the camera turning); the snow after the
     cover map's fix was not looked at (the tests pass).
  - **Done 2026-10-02**: stage 1 (02bd015d) and stage 2 (fce96b1f: a room built in steps, its heavy data on a worker; the Old Forest whole 9.7 -> 5.6 s; the broadleaf band look the user approved).

- **P.14 The shader warm-up** (F H · U H · I H · C M) *user, 2026-10-02: "I would try to preload and stream as much
  as possible in advance"; "loading a second longer is no big deal"; owner: followups (session "warm-up", archived 2026-10-02)*. Built
Built 2026-10-02 (ShaderWarmup, src/render/shader_warmup.gd; on by default except as noted below; the 2026-10-02 reach-wait fix ef480ea7 and the 2026-10-07 pipeline-cache chunk measurement are history); open parts below; history in docs/history/todo-done-2026-10.md
  for no pipeline (7-9 without, two frames of 0.55 s and 1.3 s), the view 8-11 s later, once. Left:
  1. The ThinkPad's run (the Intel GPU, cold, on against off: TASK.md has the commands); nothing ran on Intel.
  2. Forward+ by default: it gains there too with a cold cache; the user's call (one line, `ShaderWarmup.wanted()`).
  3. The first view is held blind after a cold pass (the body can move): a word in the middle of the screen, or the
     load's own hold, would say so better than the panel's line.
  4. The Shader Baker for the release export (the shaders' compiled code in the build; needs an export under xvfb
     on Mobile and a resource with one material of each kind): not tried.
  5. Rooms built ahead of a walk (P.13) get the same for free: a room standing hidden for a moment before it is
     shown has its pipelines compiled in the background; the window shows a room in the frame it builds it.
  6. The shipped list is recorded by hand (the test prints how; it fails once a walk meets more than 12 kinds the
     list lacks). Shaders made in code other than the surround's, `ImmediateMesh` surfaces and particles are not in it.
  - **The Intel iGPU, the round run 2026-10-07** (docs/warmup-intel.md section 7; the lines in
    docs/tasks/igpu-rerun/TASK.md, "Warm-up session notes, 2026-10-07"): the candidate's six runs on the ThinkPad hung
    in none, the control included; `--warm-hold=hidden` had no frame over 250 ms in the walk (171 ms worst) against
    one frame of 46.9 s with the warm-up off. Landed from the branch `warm-up-intel-off`: the warm-up still OFF by default on an Intel adapter (the
    branch `warm-up` switches it on on Mobile: one line of `ShaderWarmup.default_on()`, after item 1 below), the
    hidden hold there where `--warm-up=on` forces it and the pipeline cache's chunk at 64 MB, the flags as overrides, the sentinel
    trying a dead start once more (off after two deaths in a row on one adapter and driver; a cold pass gone through
    clears the count), the panel's line saying that the world appears once its shaders are ready. Left:
    1. **The hang of 2026-10-02 is not explained.** Mesa (26.0.8-1ubuntu0.3) and the kernel (7.0.0-34) are the ones
       of that day, so no driver fixed it; no run of the round was the hanging configuration itself. A second round
       on another day, the machine idle and on `performance`, with a cold run of exactly that (`--warm-up=on
       --warm-hold=blind --pipeline-cache-chunk=0.25`) beside a cold run with no flag.
    2. After the round the user's display stayed black on wake-up until `hyprctl dispatch dpms on`; cause unknown,
       the round's GPU work is one suspect. The kernel's log as the session that wrote this read it (user in group
       `adm`) has no kernel line at all between 12:10 and 13:28 that day; the user's own check: `sudo journalctl -k
       --since "2026-10-07 12:45" | grep -iE "hang|reset|i915|xe"`.
    3. The everyday start: run 5 (warm caches) was taken for cold (181 pipelines in 7.2 s, 40.04 ms each against
       `COLD_MS_EACH` 40, at a load of 5) and its view held 32 s. Measure a warm start on the idle machine; if its
       pass is near 40 ms a pipeline, the threshold or the hold's wait (32 to 40 s for the workers' clocks to stand
       still, on every GPU) needs work before the default is comfortable.
    4. The same check on the release build (the round ran the editor binary), in a real window, and this tree once on
       the NVIDIA and Radeon machines (their defaults are unchanged; the sentinel's rule and the panel's line are new
       there). Forward+ on Intel is still off by default: nothing ran it.
       The confirmation run (today's main merged, another Godot beside it) had 56 frames over 250 ms in the walk into
       Bree, all of them `fill` (the rooms' building on the main thread, 239 to 799 ms), none the shaders': the
       round's runs on the tree of 2026-10-02 had one or none. Not the warm-up's, not looked into.
    5. A cold start is now 107 to 184 s of loading on this GPU (17.6 s and one frame of 47 s without the pass), then
       13 to 40 s of sky before the world: the user's call whether that trade is the one wanted, or `--warm-hold=none` (no 40 s, but frames of 3 to
       4 s in the first walk), or the Shader Baker (item 4 above).
  - **State 2026-10-08:** nothing of P.14 changed on 2026-10-07/08 beyond the round above. The branch `warm-up`
    (the warm-up switched on for Mobile on an Intel adapter) exists on the laptop only and was never pushed (origin
    has main, `frame-cost` and `tree-lite`); it waits for item 1 of the round. Items 1 to 5 of the round are all
    Intel's and the laptop's; the desktop (RTX 3060 Ti) can do the NVIDIA half of item 4 (a real window: ask first).
    `frame-cost` on origin is a probe to be measured on the laptop's Intel GPU, not landed on purpose.

- **R.3 Outdoor ups and downs drawn as a ledge, not stacked** (F H · U H · I H · C M) *user idea, 2026-10-01*: in NOC
  and other high mountain areas a path often goes A - B, B up to C, C - D, and MMapper (and the grid) put C right
  above B. Two outdoor rooms stacked one over the other make no sense to the eye. Draw them instead as two smaller
  rooms offset along the way's direction, joined by a long climbing stair or ledge:

          C ---- D
         /
        /
  A -- B

  Where: up/down exits between two outdoor rooms (not caves, not buildings), steep by the elevation or the
  height facts; the offset and the ledge's length from the slope; the walker climbs the ledge. Goes with the
  Pandora package (P3/P4, `docs/terrain-pandora-plan.md`) and R.2's ground; the rule is a per-area option in
  `data/world/pandora_areas.json` and a general rule for outdoor vertical exits elsewhere.
  - State 2026-10-02: rounds 1-5 on main, inert until a shipped layer marks a climb; they ship with the mountain block (misty-block), which now waits for the land-as-cliff route the user chose ("no straight lines in the nature"; perf with the Opus adviser, Architecture's shader and mask files to be agreed).

- **R.4 The layout's findings kept as data, not found again on every load** (F H · U M · I H · C L) *user,
  2026-10-01, for later*: "A lot of what the layout and finding castles does may be moved to permanent settings in
  the overlay ... it shouldn't be like the code does instances all the time every run." Today the space rules
  (`src/world/space_rules.gd` and `src/map/space_rules_*.gd`: towers, keeps, houses, caves, mazes) and much of the
  layout run on every load and store only rule plus seed. Instead: run them as a tool, write their results (members,
  footprints, scales, displays) into the shipped layers with provenance (`origin: rule`, the rule and its evidence),
  and let the load read data; the rules run again only when asked or when the map changes (a re-export), with a
  diff to review. Order (the user): the map's layout in a proper state first, then the rendering rules. Also the
  coordinator's "promote" idea: the user's worth-keeping edits moved from `data/world_overlay.json` into the shipped
  layers. Look at it after R.2 and the Pandora package; a design first.
  The catalogue is `docs/dynamic-rules.md` (81 rules); the user's answers to its nine questions are at its end
  (2026-10-01): one `found.json`, fixed ids, footprints stored, the bake reads it, review by diff, thresholds as
  data; elevation later; the duplicates still to go through with the user.
  - **S-2 / R.4: the arrow census and the displaced cut (the user, 2026-10-10, binding):** "The displaced code should
    catch ANY DISPLACED rooms. No rule of 10, even rule of 1." (so cut = 2: any way spanning |dx|+|dy|+|dz| >= 2
    cells). "If there is an arrow - there is most likely something to fix. It should be analyzed. If it is possible to
    make a miniature, that fits into some place and the amount of arrows goes to 0 - win." "Sometimes it might be
    instance instead. Or one room squash. Get rid of arrows, as much as possible." "This shouldn't be a dynamic rule,
    this is very much desired movement." So: an OFFLINE finder proposes; accepted placements are written as stored
    data into the shipped layers (spaces.json, tools/place_by_hand specs, pandora.json, found.json through the found
    tool), each with its evidence (the arrows it removes) and its undo; the game draws them as stated; the live
    displaced rule keeps working as today (rule_settings.json's cut stays 10) for anything not stated.
Step 1 done 2026-10-10 (branch arrow-census: tools/arrow_census.gd/.py, 498 arrows, 89 candidates) and the facing ways' build details 2026-10-11 (branch facing-ways: RoomLayout.placed_ways() `facing` rule; exit_directions 889 -> 861, vertical_ways 275 -> 252); history in docs/history/todo-done-2026-10.md
    - **Step 2 applied 2026-10-11 (branch arrows-apply)** (the user: "Ship the fix, skip the doubtful for now"):
      `tools/arrow_census.py --from=proposals.json --check --apply --hold=docs/tasks/arrows/held.json` writes
      `tools/place_by_hand/arrows.json`, applied into spaces.json as hand lines (evidence `arrow:<id>`, the arrows
      removed, the undo). All 89 still held on main; 58 applied (move 22, squash 23, slot miniature 8, instance 5):
      arrows 498 -> 353, none new, 23 new cuts. Held 31: the 10 partial; 3 doubtful (A020, A062, A081 remove one-room
      jumps); 18 that broke a check (held.json and the tool: SPECIAL/maze ways parted A082-A087, A070; a way down
      A064; found houses or caves A005, A016, A019, A042, A072; A065 an old hand line; A021 Moria's fit; A028, A040
      vertical_ways; A046 local_spaces' window). The doubtful classes skipped (24 one-room jumps, 12 stretched, the
      crossing_cut ways). Owed: the found refresh's review (11 unexplained placements, anchors moved).
      - Open questions: are the one-room jumps MMapper squeezing, to be squashed into half cells, or kept? Are
        stretched roads and rivers reshaped by hand or left as lines? Are the cut crossings arrows to remove too?
    - **The arrows left, to analyse (353, by cause on the new dump):** displaced part 151, one-way 100, unknown 64,
      squeeze 24, stretched 14; plus the 31 held candidates above.
    - **Direction first (the user, 2026-10-11, binding):** "check must check directions as well... First check is
      direction, then all the rest. If direction says up, it is up. However it might be actually to the west, if its
      in open or some mine tricks, or description says otherwise, but most of the time it is just up!" And for a way
      up or down whose rooms are not stacked: "ONE narrow stair in the lower room facing the upper room; the upper
      room shows only the arrow". Done 2026-10-11 (branch farm-and-directions): tests/exit_directions_smoke.gd checks
      every exit as drawn (compass within 45 degrees, up/down over or under), exemptions counted (crossing, maze,
      random/special, deathtrap, open-air ledge), 889 failures in tests/golden/exit_directions.json. vertical_ways
      now fails a same-frame pair drawn beside (262 new "beside" entries). The census counts the "touch", "inside"
      and STEP_REACH ups drawn beside as defects (1643; 1992 defects with the 349 arrows), and finds the
      `flattened_storey` cause.
      - Open: the words saying otherwise have no parsed hint yet (those failures stay in the queue, marked "inside a
        place" where ExitLines says so).
      - **The facing ways, done 2026-10-11 (branch facing-ways; docs/ledge-design.md section 16).** The user's
        decisions: "Up or down exits should be better aligned in the direction of the corresponding room. There is
        could be exactly one ledge with stairs going upwards towards the room"; the partner room's direction wins over
        the words' side, the words still decide the way's look (stairs, path, ladder); south placements stay "but
        possible use a longer stairway"; of the Stairfalls: "Why is the stair facing in wrong direction? The idea was to
        have ONE stair going up, no exit down really needed, just an arrow. The stair could be like 3 times less narrow.
        The upper room could be even higher an more steep, with drop"; "Direction first: up means up; deviations only
        in the open air, for mines or tricks, or when the words say otherwise." Built: RoomLayout.placed_ways()'s
        - Open: no picture taken (14975, 108025, 17756 and an indoor flight); a few facing flights still meet a flight
          linked to the room below (38016, 606, way_placement_smoke prints them); a one-way way down to a room beside
          has only its arrow; the indoor "beside" pairs stay in the queues (stacking them is the fix, the stack proposals).
    - **Stack proposals for the user's review (2026-10-11, not applied):** docs/tasks/arrows/PROPOSALS-stack-2026-10-11.md
      and proposals-stack.json, the fix class "stack": an upper floor MMapper drew beside its lower one moved onto its
      footprint a storey up. 222 proposals, 31 indoor (4811 Noble's House -> 4819 Upper Hall, 5599 -> 5588 Ruined
      Tower, 115525 -> 115524 Guard Tower, 13307 -> 13328 Ost-in-Edhil, 3141 Under the Barn -> 3143 Barn, 102599 ->
      102600 Fornost's Small Tower, 95746 -> 11636 Tharbad's keep, ...) and 191 outdoor slopes listed apart.
      - Open questions: which stack proposals to apply (by id), and are the outdoor slopes stacks or ledges?
  - **Done 2026-10-02**: landings 1-8 on main (the last 7e83c1f6: Hobbiton shipped as the user laid it out, `found bake-input` the one producer, the bake byte-identical through found.json). The S-18 joins (66, the user accepted) are held on worktree-agent-a0cba293e045dbcfe for the user's look, with two red tests.

- **R.6 Path rules** **SWITCHED ON 2026-10-03, 31b59145** (with the land re-baked; revert: `git revert 31b59145`; owed: the
  user's pictures on the laptop, docs/handover-2026-10-03/architecture.md) (F H · U H · I H · C L) *user, 2026-10-02, through the coordinator*: exits to a room beside on
  another side, across 1-3 free cells, across a corner, or a river under a bridge are drawn as trodden paths or a
  channel, not lines. Design docs/path-rules.md. P1, the classifier, landed e60d9108 (behind ExitLines.use_paths, off).
  P2 floors, P3 land and P4 walker are under way; then P5 bake, P6 under-bridge, P8 steep paths and sideways climbs,
  then the switch with captures. P7, the placer, is done (the performance session). Owner: Architecture; the handover
  is docs/handover-2026-10-03/architecture.md.
- **R.7 Room scale by the square root of the area** *user, 2026-10-02*: **done**, abfde9e5 (MapLayout.scale_of() is
  min(1, sqrt(width × depth)); 76 rooms changed scale).

  - **The release build on the ThinkPad, 2026-10-08/09** (release 20e8c90b, `tools/make_release.sh`, Mobile, a
    real window; item 4 of the round, in part). Start 1, 20:34, the default (warm-up off on Intel), the pipeline
    cache last written 2026-10-08 00:00, so cold for the day's shader changes (FIX.80-82): the first view's frames
    of 1.5 and 0.6 s, then `Couldn't wait for Vulkan fence (-4)`, the device lost, the kernel's "GPU HANG: ecode
    12:1:84dfd7f5, in mume3d_release", a crash about 2 minutes in. **So the warm-up off hangs too**: until now only
    cold passes with it on had hung, and off had been one long freeze and no hang. Start 2, the same flags, right
    after: no hang, the Dwarven Halls built in 42.9 s (the pipelines compiled at the draw), the land in 11.2 s.
    Start 3 (01:38), `--warm-up=on`: the pass 10.0 s, 308 pipelines from the caches (33 ms each), the Halls in 2.6
    s, no frame over 0.75 s, no hang; it then crashed at exit (FIX.118). One hang in two cold-ish starts with the
    warm-up off weighs on the default for Intel (item 1).
  - **Done 2026-10-09 (d8e9c49c, merged 2eec44c9):** the warm-up on by default on Intel too (the user: "may be turn it
    on in general?"), hidden hold and 64 MB chunk kept. Left: a cold start on the ThinkPad with the new default, in a
    window (the next release run), and the Shader Baker (item 4).
  - **P.9, the fixed bake (storage/bake/adra-2026-10-09):** the user's window run with it was under heavy IO and swap
    (load 9, 4.8 GB swapped): land 139 ms a room against the morning's plain 89, not a fair comparison; the user: it
    "felt much better than anything before" (render scale, floor shaders and warm-up are in it too). Pending: the
    comparison on a quiet machine (plain first, then --bake, same route; compare "Built the land" ms per room). If the
    bake's file reads block, load the 172 MB in one go at start.
    **Not settled (Release build, 2026-10-10):** the only fixed-bake window run (139 ms/room) was on a swapping,
    IO-loaded machine, and the plain run after it never logged "Built the land"; nearest plain figures: 89 ms/room
    (morning, quiet, Mobile), 147 (evening, busy, Forward+ 75 %). Needs plain then --bake, same route, on a quiet
    machine with the power cable in. Found on the way: the plain run had the same multi-second freezes (2.7, 3.1,
    1.4 s blocked in before.other), so those come neither from the bake nor from the C++ bands.
- **P.16 Render scale on integrated GPUs** (F H · U H · I H · C S) *the perf work handed to the release session,
  2026-10-09 ("Hand performance optimizations work to the Release build thread")*. The frame-cost round on the ThinkPad
  (docs/perf/frame-cost-2026-10-07/RESULTS-2026-10-09.md, 8d9bf00c): at 1920x1080 on Mobile the frame is fill-bound,
  GPU 30-100 ms a frame over seven rooms; half resolution alone gains 63.2 ms (median), all geometry hidden 71.5. The
  game has no 3D render scale (no `scaling_3d_scale` anywhere). To do: Game > Render scale (100 %, 85, 75, 67, 50;
  bilinear or FSR 1 where the renderer has it), a default below 100 on an integrated GPU, the HUD at full
  resolution; measured with tools/frame_cost_probe.gd. The class rows of that round are within the GPU clock's
  noise under the balanced profile (a clean round needs the performance profile, with the user, or many repeats).
  Also handed over: FEAT.8's follow-ups (frame times with the mobs layer on, a full-map check) and the creature
  bodies (31 Tripo, 16 Meshy players, 40 Meshy mobs coming; 800-5,000 triangles, each its own skeleton, no
  MultiMesh, no LOD).
Built 2026-10-09/10 (perf-p16: Game > Render scale, floor shader 138,576 -> 40,348 instructions, floor-land split 6344d5bf, room build profile, fast rooms f4478146); open parts below; history in docs/history/todo-done-2026-10.md
    no change; maze mist maybe ~3 ms (proposal, needs the clean round). Left: item 2, the ground shader (an agent is
    on it); item 4, a clean round under the performance profile with the user present; the look of FSR at 75 % in a
    real window (the user).
  - **The floor shader split, 2026-10-09 (floor-land, 6344d5bf):** full, land and cliff (40k / 22k / 23k
    instructions). Next, not started (no new TODO picking until the user says): the full (water) variant's 223 spills.
  - **C++ band body and plan workers:** WIP on branch `native-bands` (0ac95a23), paused at 99% usage (user-approved
    experiment, not for landing). Bit-exact on 2,656 bands from 4,200 rooms; about 40x faster than GDScript on one
    worker (500 against 13 bands/s), 833 bands/s on 3 workers. Next: re-measure after the thread-safety fix (1 band in
    611 differed before it), the stress test, the fill-time matrix, the gate. godot#124010
    still open upstream. The user, 2026-10-09: C++ (GDExtension) is acceptable for optimization in the end, despite
    CLAUDE.md's "no addons".
  - **Fast rooms on by default since 2026-10-10** (fast-rooms-default f0503e3b); --no-fast-rooms / MUME3D_FAST_ROOMS=0
    switches it off. Open: the gate was red under load 8-10 on reach_preload_smoke (walk 47-52 % against 55, fast
    rooms on), local_spaces_smoke (268 ms against 250) and instance_cache_smoke (node count 43557 against 43561, steps),
    the last two with fast rooms off; to be read on the verifier's quiet run, instance_cache's count compared on main.
  - **Fast rooms in the user's window (2026-10-10):** "much, much faster"; the land fill had 6 long frames of 260-420
    ms and no freezes, against many of 400-1,000 ms plus 2.7-3.7 s freezes before (a busy machine again: the cache
    shrank on low free memory). "Built the land" wall time is no yardstick (pacing); compare long-frame counts from
    frames.jsonl instead. Candidate for on by default once a plain run on the same route confirms it. Next lever: the
    main thread's own fill work (tail, ground growth, props, nodes).
- **P.17 A Graphics settings dialog** (F H · U M · I H · C M) *the user, 2026-10-09: "We need some kind of graphics
  settings dialog, it seems"; on what it holds: "Existing + perf knobs, plus renderer selection. I guess the usual
  resolution, fullscreen, windowed? We also have the trees work stuck somewhere, where we have different quality of
  models already for one case."* Game > Graphics... replaces the Renderer and Frame rate cap submenus. It holds:
  renderer (applies on restart, as now), window mode (windowed, fullscreen, borderless) and resolution, frame rate
  cap, render scale (P.16), shader warm-up (auto, on, off), shadows (on, off), small-prop detail distance (P.1 L2's
  70 m), tree detail (the tree trial's full and light "2k" sets, FIX/A tree trial in section A: the user's walk there
  was ~7 fps with the full set), and a preset row (Laptop, Balanced, Full). Waits for P.16's render scale branch;
  built as one package after it.
  - **Built 2026-10-09 (graphics-dialog dea6c6c0).** Left: the user's look at the dialog in a window; whether the
    stored window mode and size come back at the next start; View > Full screen still toggles for the session only
    (not stored); the tree row only matters once the tree trial ships on.
- **P.15 A performance check after the 2026-10-04/05 landings** (F H · U H · I H · C M) *the user, 2026-10-05: "Another
  TODO - performance check"*. Many landings in two days add work to every room or to the load: R.3 P1b (SettledLand
  stamps the settled floors into a copy of the heights at load, 146 ms), P2 (a Ground child per room view, everything
  under it), P3 (soil skirts under floor edges), the cache fix's deferred heights, Y.5 (223 more lamps with light in
  DARK rooms), Y.13 (hut props, scatter cleared under them), Y.21 (wall meshes swapped per room after its build, floor
  kinds, rugs), Y.8/Y.10/Y.11/Y.15 from 2026-10-04 (skies, side kinds, mist, falls), the Redhorn and FIX.60 re-layouts.
  Measure against the last baseline in docs/performance.md (the probe and its numbers; storage/perf/): load time, the
  frame budget and long frames walking a town (Bree, the Grey Havens), the Misty block and the Redhorn, a reach
  preload round, the instance cache's step back, node and draw counts per room. Headless first (frame_budget_smoke,
  long_frames_smoke, reach_preload_smoke, instance_cache_smoke and the probe at low load, the timings of the build
  steps); a rendered round (GPU frame times, the iGPU on the ThinkPad) only with the user's OK for that run. Then a
  bisect of what got slower and its fix, one landing at a time.
  - Found at the pause (Coordinator, 2026-10-05 evening): local_spaces_smoke (map, serial) fails on main only on
    its timing check "The rules' result is taken again, not worked out": 270.7 and 270.9 ms against 250 in two runs
    alone at load 3.4 (it passed that morning, e.g. in ae9e709f's landing). Find what made re-reading the rules'
    result from memory slower since (the HUD commits, the ranger, the lighthouses' model field: 280.6 ms on that
    branch), then fix it or move the budget with the reason. (Not looked at again; local_spaces_smoke was green in
    the full run on 22f68653 on the desktop, a faster machine.)
  - Found 2026-10-08, by bisect on the desktop (7b3c6f8f, CHANGELOG): R.3 P3's soil skirt took the main thread's
    part of a room from 5.8 to 14.2 ms; the shared readings brought the fill back from 24.7 to 17.8 ms a room
    (14.2 before P3), and a Meshy prop cost its room 20-55 ms until `data/props/imported_pieces.json` was held in
    memory (a prop's placing 7.5 ms -> 0.12). Left, as **the soil skirt's cost in a room built ahead**: the last 3-4 ms a room
    (`SoilSkirt.outline()` / `ground_across()`, `MapRoomView.foot_at()`); with them reach_preload_smoke's readiness
    goes back from 70 to 90 % (T.18). Measured on the Ryzen desktop only; the laptop's numbers were not taken.
- **P.18 The main thread's file writes** (F H · U H · I H · C S) *found 2026-10-11, branch long-frame*. The freezes of
Found 2026-10-11 (branch long-frame): the freezes in before.other were the main thread waiting on ext4's journal in a file write; the long-frame log's flush moved to a thread (FrameBudget.flush_in_background()), waits named by `waits_ms`; history in docs/history/todo-done-2026-10.md
  MainThreadWaits). Left: (a) every `print()` writes `user://logs/godot.log` on the main thread, flushed per line in a
  debug build, so a print can still wait on the journal (frame 4639's "session 416 ms", 409 blocked, is likely the
  collector's "reply to" line): fewer prints in play, or `application/run/flush_stdout_on_print` off, or a log of our
  own written on a thread; (b) the other writes made on the main thread in play, now named as `io.*` scopes (the
  capture's record and status, the console's history at every line sent, the zone scout, the action reports): move
  them to a writer thread (LiveCapture's all-log has one), starting with whichever the next long frame names; a frame
  of 14.6 s in "session" (14.5 s blocked) on 2026-10-11 01:2x was one of them or a print.
  Unverified: frame 4635 itself was not sampled (same signature as the two that were); the fix not yet seen live.
  **(a) and (b) done 2026-10-11, branch io-off-main** (the user: "move every write during play off the main thread:
  one writer thread, batched logs, and the databases saved at most once a minute or at quiet moments"): one writer,
  IoQueue (src/core/io_queue.gd, a thread of its own, installed by the game only), takes the console's history, the
  capture's record, status and all-log, the zone scout, the action reports, the start-up log, the profile files
  (ProfileStore: wimpy, experience floors, group frames, friends) and map-loader.json; appends batched every
  LOG_FLUSH_MS (3 s). The databases (JsonStore's exits/items/zones, mobs.json, a profile's knowledge) save on the
  writer at most once a DB_SAVE_INTERVAL_MS (60 s), sooner at a quiet moment (no input for 15 s, resting, sleeping,
  not connected; not within 10 s of the last save), always on quit. (a) by moving the per-action prints (the
  collector's looks and replies, the room order's mismatches, the stores' "wrote" lines) to user://logs/play.log
  through the writer; `flush_stdout_on_print` left on (the shared test runner tells tests apart by the order of stdout
  and stderr, which an unflushed stdout would break). Left: MobDatabase.prepare_save() still reads mobs.json again
  (when it changed on disk) and compares its bytes on the main thread before a save; FrameBudget's frames.jsonl keeps
  its own thread; settings ConfigFiles (renderer, graphics, inventory, far ways) are written on the main thread when
  the player changes them; the remaining prints (long frames, places built, memory) are rare. Unverified: not seen in
  the user's window yet; the next long frame's `waits_ms` says whether any write is left.

- **P.19 The fill's stalls: the kits' files read on the main thread** (F H · U H · I H · C M) *the user, 2026-10-11:
  "Forest rendering is slow, even old one"; branch fill-stalls*. A long frame of 818 ms, "fill 710 ms", 508 ms blocked
  on folio_wait_bit_common: NatureKit.mesh() load()ed each piece's scene the first time a room asked (273 loads on a
  walk by Mirkwood's edge and the Old Forest; a Meshy prop 20-130 ms each). Done: the fill split in the long-frame line
Done 2026-10-11 (branch fill-stalls): the fill split in the long-frame line, KitWarmer (src/world/kit_warmer.gd) reading the kits' files with load_threaded_request, the soil skirt deferred in slices (RoomPlans.defer_skirt()); switches MUME3D_KIT_WARM=0/1 (off under the headless display), MUME3D_SKIRT_DEFER=0; history in docs/history/todo-done-2026-10.md
  **Next:** the room's sides (room.sides 30-70 ms a wood's room: RoomBands.build_band()'s setup, band_joins() and
  MapPresentation.boundary() read again and again; BuildClock --clock in tools/long_frames_probe.gd shows it) and the
  rest of the build off the main thread or memoised; the props' MultiMesh/transforms on a worker.
  Open questions: none. Unverified: the cold-disk case itself (the probe ran with the files in the page cache; the
  loads it removed are the ones that waited on the disk); the warmer under the real renderers (Forward+, Compatibility)
  and its memory (+150-240 MB static on the walk, the `any` models held 20 s); not seen in the user's window.

## B. The mountain block (misty-block), the user's top priority (2026-10-02)

Owner: "mume3d performance recheck" (RC: Mume3D code review) or its successor; the handover is
docs/handover-2026-10-03/performance.md.

- **B.1 The mountain block ships (first landing)**: **LANDED 2026-10-03, 2b3cc4d0** (the user: land now, check after; the
  iGPU round on the cliff rooms and the pictures are still owed; revert if they show a problem). Was: the cliff look (S1-S4, the far rock, the face rule, the shader
  variant) + the relief on today's positions with the 37 hand fixes and Pandora as an order + climbs + relief_scale +
  P6's 7 rooms + the six Pandora-placed spaces + the bake. Conditions: iGPU round 7b (plain floors at main's cost),
  the whole-branch round after S4, the user's look at round10-cliffs, the candidate's map tier green. Branches
  worktree-agent-ac40eb3ec6f117857 (cliffs) and worktree-agent-aedf559e3f003585c (candidate;
  docs/tasks/misty-block-ship/SHIP.md).
- **B.2 Cliffs, open after S4**: the top line's pitch (straight runs under 6), unmet ends to 10, the sky patches (panels
  46/48), the dark mass (43), one relief light for near and far, the palette tint, a "leaning slope / scree" kind for
  tall faces between rooms no exit joins, no summit in a cell ringed by rooms (relief_read.place_cues()).
- **B.3 West first (second landing)**: the block's outdoor rooms grown from the anchors along the exit graph
  (tools/pandora_grow.py, on main since 2026-10-07 with its drafts under data/overlays/drafts/ and docs/tasks/misty-block-outdoor/GROWN.md; the drafts are not shipped layers); needs
  R.6's path rules; open: the rock tower, the Small Crossing, two rooms stepped out of the trunk, the troll cave that
  turns into a portal; relief, bake and captures re-run on the final layout. The minimap keeps MMapper's grid (the
  user, 2026-10-03, as for NOC): only the 3D follows the grown layout.
- **B.4 The text-driven relief round (after the block)**: the sides supplement run for the block (sd-1, the laptop),
  then per-side constraints into relief_read and a shipped per-side kind (sheer / steep slope / scree / chasm /
  waterfall); docs/tasks/misty-block-texts/STUDY.md and HAND-FIXES.md (which hand entries stay, which are re-read).
- **B.5 The Redhorn Pass, after the block**: shipped another way on 2026-10-04 (3475e728, f1494b3a); the round-2
  branch worktree-agent-a6b9c747390b1ba72 is retired (tag archive/worktree-agent-a6b9c747390b1ba72: its direction-hint
  rules in tools/relief_read.py and the draft area dimrill-south are only there). Plan doc 2.12; no Pandora
  placement (flat on both maps, the user).
  State 2026-10-04 (branch redhorn-b5, MAPEDIT.8): the cause is the land, not a regression: a floor is the baked land
  at its cell, and the draft area `redhorn` was never baked, so the road stands on ME-DEM's trough between Caradhras
  and Celebdil (15164 103.5 falling to 80.1 at 15255, the crest 15266 at 88.3, a low point), unchanged since the
  first bakes of 2026-09-26; only 02f184b4 (2026-10-01, the rivers' re-bake) sank the east descent 5 to 8 more, and
  071d0ecc / 15482a06 (2026-10-02) raised the land north and south of it 7 and 15. The words are in as data, inert
  until the area is baked: 54 hand `order` facts and a peak in data/world/terrain_facts_hand.json. A scratch bake with
  `--areas=<the applied ones>,redhorn` stands the road 82.6 at 15164, 123.4 at the plateau 15255, 100.4 at 15260, the
  crest 126.4 the highest, down to the Mirrormere, every step walkable, cliffs between the serpentine's lanes
  (tests/redhorn_pass_smoke.gd passes on it, skips on main's land; tools/redhorn_probe.gd measures). **Needs a re-bake
  (Map soil):** `"draft": true` out of `redhorn` (pandora_areas.json and pandora_match.json), then the bake; a default
  bake of today's main already differs from the shipped height.bin in 6,337 texels (found.json's drift), so bake that
  first, alone. Open: the land beside the road follows the rooms (area_land()'s membrane), so where the words say the
  ground falls away to bare land (south of 15164, 116221, 15260) it does not; a hand "drop" side for area_land(),
  like the scarps, would.
- **B.6 Place readings** (pr-1; branch place-readings, which holds worktree-agent-af4735cc1a879ce8a merged with main):
  READ, the user's word of 2026-10-07 ("finish it"): all 44 places of the block (284 rooms; the dry run's three and 41
  new), one reader, one pass, each held by the tool's check. **State 2026-10-08: six layouts and ten skies are on
  main and tested; nobody has seen the block-2 places or the chasm drawn; the rest of the proposals are drafts
  nothing loads** (the paragraphs below are in the order things happened; "On main, held and tested" has today's
  state). The drafts: (`data/overlays/drafts/place-readings.json`: 103 rooms of worked stone, 23 skies; `drafts/place-readings/<place>.json`:
  five layouts with a way along the ground; the dry run's two variants in tests/fixtures).
  `docs/tasks/place-readings/RESULTS.md` is the table a place with a recommendation (apply 6, needs a look 11, do not
  apply 10, nothing to apply 17); DESIGN.md's section 11 is the run. Raw: /home/db/mume/storage/readings/place-readings/.
  **Skies, 2026-10-07 (branch sky-changes; the user saw the trial's before and after pictures and took the
Landed 2026-10-07/08: ten skies in seven places shipped as hand entries in data/overlays/readings.json; block 2's 17 readings and the chasm's third design pushed to main; the desktop's held-and-tested run (landing 30768610, counts of elevation_smoke and ledge_smoke); open parts kept; history in docs/history/todo-done-2026-10.md
  Narrow Passage (the valley is not found anew: same 30 rooms, same anchor). Whole map before and after: 13 rooms
  differ, all in those places; no space appears or goes. HELD BACK: (a) the log hut (`inside-the-hut-11187317`, three
  rooms underground to roofed): it becomes a building in the world on 2x3 cells where the baked land holds a level
  footprint of 2x2, and it does not draw right on today's land: the Sleeping Quarters' cell (460,-60) is a mountainside
  falling 5.7 under the floor, its east wall's foot stands 3.46 over the land (ground audit, class a) and the room
  shows as a tall block on the slope; the hut's floor (57.79) is 1.93 under the baked footprint's level (59.72).
  It waits for the next world bake (the user, 2026-10-07: no bake changes while the layout is not final): write the
  three entries (mume:4022231, mume:1160025, mume:14420684, `sky: roofed`), found run, accept, bake-input, bake, then
  measure again. Its Kitchen and Sleeping Quarters are CAVERN and TUNNEL by terrain and drew with cave walls in the
  trial's picture: a look wanted too. (b) the ice cave (`crack-in-the-mountain-wall-5358887`): underground it is drawn
  as a squared stone room with an arched doorway, a built hall, not ice or rock. (c) the abandoned hut's cellar and the
  mountain cabin's cellar: the reading itself says do not apply, a cellar is not a cave (design question 9). (d) the
  troll hole: the stated sky splits its cave. WAITS FOR THE NEXT BAKE, nothing else: the hallway's footprint in
  found.json's `bake` section went from 4x2 cells to 2x2 (`found bake-input` restamped the section, the bake's input;
  the baked land is as it was and holds the wider level patch, on which the cave mouth is seated within 0.3). The
  worked-stone lines (masonry) are not decided and not shipped.
  **2026-10-08 (branch found), through tools/found_refresh.sh:** the private tomb's four rooms roofed to underground
  (`private-tomb-12401207`: only those four differ on the whole map, in their sky) and the Redhorn Pass Watchtower
  underground to roofed (`a-twisting-tunnel-16490480`: the rules' cave holds 50 rooms for it, the Pandora layer keeps
  the room in the cave's frame; only that room differs, in its sky). Both readings' hashes restamped. Unseen.
  **The found tool's check, looked into the same day:** `found run` ends "the migration check FAILED, 3 differences"
  (fit answers, fingerprint, moved) on untouched main: it is 2.22's open guard item, not staleness and not a fault in
  the data. The tool lays its reference out under the rules' fresh ids (`adopt_ids` off), where a hand's statement
  written under a stored id does not bind: the rejections of `house:1764` (spaces.json) and `keep:mume:8041985`
  (pandora.json) and the statements over three more places; 46 rooms in five places differ, the same lines before and
  after this landing. The load paths agree (found_equivalence_smoke). The run still writes its diff, and accept works.
  **Walked by the user 2026-10-07** (trial checkouts try-place-readings, try-place-readings-2): apply the orc mine,
  the Dwarven hall (without its fourth way) and the catacombs valley (Terrace to Flat Terrace raised to 4.6 if the
  place stays sound, Wide Stairs to Raised Dais kept at 2.3): landed 2026-10-07 (4a0a1778; ledge_smoke's count
  1192f64b). Block 2
  (the Redhorn and Dunland, 17 places, docs/tasks/place-readings/RESULTS-2.md): the
  troll cave under the orc cave (natural-cavern-2486918; "Looks good") applied as walked (64524c97); the mountain path
  (471018) redone with the path at 0
  and the heights at +4.6 (as drafted a sunk path got a stretched masonry wall; 5c75a953), which the user has NOT
  seen in its redone form; its hole at 14150 is not placed inside
  the room yet. Open: the mine's third way up is a HIDDEN door ("rocks", 15577975 to 15884516): FIX.87, partly
  fixed; the chamber 13671, now a miniature in Rough Hills' cell (8ce109bd), stands level, so Mountain Bridge's climb
  down has no drop. FEAT.11 to FEAT.16 hold what else the walk raised.
  **Left:** (1) the user's decision a place, for the places not yet walked. (2) Applying what he chooses, as the six
  applied layouts were done: a layout wants a Pandora area for the place, the placer, the outside-rooms
  test on the shipped layer, the counts of elevation_smoke and ledge_smoke room by room, and a look in the game; a sky goes through the found
  layer's run and review, never by loading the draft; a `masonry` line is copied into a hand layer. (3) The design's
  questions 1 and 2 (does a bearing only MMapper's sheet gives move a room: it decides the burned forest and the
  blizzard) and 8 to 11 (a basis for `made`, a word for a cellar, a place entered from two sides). (4) The Dwarven
  hall's fourth way wants a hand's move: the middle Sloping Corridor (mume:15581701) up to the upper one
  (mume:3437136); laid along the ground, the rooms behind it would land in cells other rooms hold (the Back Cave),
  and the placer refuses rather than choose which gives way; someone has to say where those rooms go
  (`place.moves`), or the way stays a stair, as now. (5) A second reader on a sample, and the runner (DESIGN.md, 9),
  were not made.
  **On main since 2026-10-08 (the user: "Push 1, 2, 3, 4 on main. The rest of the readings we will process later"):**
  **On main, held and tested (the desktop, 2026-10-08, landing 30768610; CHANGELOG "The desktop's first landing"):**
  and none read again. **Left of these:** the user's look (the chasm from `mgoto 60190` down, the path at `mgoto
  mume:2903819`; the troll cave he saw in the trial); the chasm's known faults (DESIGN.md there; FEAT.16); and the
  next world bake: tests/world_surface_smoke.gd's `AWAITING_BAKE` names the four areas the readings added without
  one (mine-entrance-6255226, sloping-corridor-11747211, natural-cavern-2486918,
  path-on-the-slope-of-the-misty-mountains-471018), and the bake empties the list. **Later, by the user's word:** (6) the proposals that are not
  layout, which he has not looked at: worked stone (103 rooms in block 1, 118 in block 2; several of block 2's are
  burrows and dug earth, RESULTS-2.md says which) and skies (22 and 12 rooms; the log hut, the ice cave, the private
  tomb under the stone circle are the clear ones); (7) reading more of the map: 531 places have two rooms or more,
  278 of them a way up or down between their own rooms, 260 of those unread (Moria 1,372 rooms, Goblin-town 278, Dol
  Guldur 267 and the Barrow-downs 253 do not fit one reader; the Road to Tharbad 22 places, the Old East Road 19, the
  Lorien Surroundings 24, the Trollshaws 4 with 41 ways, Eregion 15 are the next blocks by count); in block 1 five
  of 18 such places came out with a way along the ground and three were worth applying, in block 2 three of 17 and
  one; before a bigger run a second reader on a sample, and the two decisions of the walk in the prompt (FEAT.14:
  the rise; a bearing only the sheet gives is weak).
  **2026-10-10, P3 (the user's answers that day, under Y's "P3's questions"):** (6) and the layouts' rest done or
  stopped: docs/tasks/place-readings/APPLY-2026-10-10.md. The four AWAITING_BAKE areas were baked on 2026-10-08
  (7a8b0ee0); the blizzard placed; the burned forest and the grey-tiled tunnel prepared for P6's bake; the alley waits
  for a hand's `rooms`.
- **B.7 Housekeeping**: remove the two stray staged files in worktree agent-a9b87d7e001071db8 (the user: "Yes,
  remove"); release the session's stale claims (the handover, section 8); remove the candidate's four scratch
  worktrees; catacombs-valley's shipped form by the found id (verify in SHIP.md).
## Y. Applying the room readings (the user, 2026-10-03: ranked by effort 80%, impact 20%; sound last)

**Finish them (the user, 2026-10-10: "we need to get this things done and finished"; scope "Wire what's read"):** everything
already read or approved gets used and drawn; never-started features (Y.6, Y.14, Y.16, Y.17, Y.19, Y.20) stay out. Owner
"Open area room heights", packages in order: P1 the height bugs of vertical_ways' queue; P4 renderers for mist (Y.11) and
ground cover and particles (Y.12); P2 indoor storeys from the readings (readings_stacks); P3 B.6/Y.22's drafts (worked
stone, skies, the 5 layouts with a ground way; a line against a hand entry is dropped, the hand wins), its open
questions to the user one at a time; P5 frontages (Y.13), tent walls (Y.21), the waterfall add-ons (Y.15); P6 ONE bake
(Y.1 on everywhere through Y.18, the log hut, what P1-P3 leave); P7 docs/readings-overview.md and a picture round
with the user's OK. At most two coding agents at once (the ThinkPad).
  **P6, the one bake: a decision for the user (2026-10-10).** Y.1 (the readings' land heights everywhere) is not ready to
  switch on: the source is built per area (`"readings": "soft"`) but the heights-everywhere dry run (f1b360a2) found it
  "not fit to ship" as areas: it moves 12,418 of 20,403 rooms, lifts rivers over their banks, depends on list order. Its
  own advice: feed the readings into the bake's first map-wide solve (broken hard orders 1,888 -> 242 of 5,397), after
  three world_bake.py fixes (first-area seeds sinking, rivers lifted by an area's solve, the seams).
  - Open questions: (A, recommended by the Open area session) build Y.1 properly first, package 6a, size L, then the one
    bake takes everything; (B) bake now without Y.1 and do Y.1 as a second bake later; (C) bake now and park Y.1 until
    the user has looked. Meanwhile the session does what serves every option: P5, the three world_bake.py fixes and a
    measured Y.1 on scratch bakes; no real bake until the answer.
  The bake itself (any option): main's last bake reproduced first; the burned forest and the grey-tiled tunnel layouts;
  the log hut's roofed skies; the East Gate (16435 to about 79, 16265 to about 74.6); the Lhûn Dwarven Guard Tower's
  footprint to its anchor's floor (`stands: anchor`); the blizzard; P5's cliff steps under falls; every place outside
  the Misty block that moves listed from a scratch bake first.

  **Y.1 measured and switched on (the user, 2026-10-10: yes)**: package 6a (y1-first-solve 6573c8f1) puts the readings
  in the bake's first map-wide solve, `soft`, W 0.5, anchor 0.1, cap 2.3: broken hard orders 1,886 -> 787 (dry land 7.7 %),
  rivers unchanged, no room moves 4.6 or more. The bake fixes: 1 (seeds) yes, 2 (rivers over banks) yes, 3 (seams)
  dropped. Results: storage/scratch-bake/2026-10-10-y1-first-solve/RESULT.md. Next: the real one bake.
  **Baked 2026-10-10 (package 6, branch p6-the-bake; CHANGELOG "The one bake of 'Wire what's read'"):** Y.1 on (soft, W 0.5, anchor 0.1,
  cap 2.3; reading_facts.json made in the run, not committed), fixes 1 and 2, the East Gate, the two layouts, the
  hut's skies (in since U1, readings_places.json); 12,377 rooms moved 0.05 or more, none in the Misty block, 12,281 of them by the readings (at most 2.3).
  Goldens accepted (elevation, vertical_ways). Left: P5's falls step (Y.15), the alley; a look in the game.
  **P6 answered (the user, 2026-10-10): A**, Y.1 built first, then the one bake; and yes to the land change round the
  Redhorn from the first bake fix (first-area seeds: 2,263 texels, no room moved).
  **Rivendell's 11 courtyard lines:** wait for the user's look at Rivendell ("I do not yet know. Haven't seen
  rivendell."); options when they have: look only, keep as today, or apply fully.
  **P3's questions, the user 2026-10-10:** (1) the 129 place-reading lines that would move rooms out of their place:
  "Apply them" (place by place, no room into another's cell, exits checked; every move listed for the picture round);
  (2) Y.8's 60 rooms inside hand layouts: "Yes, readings win" (the hand's value kept as an origin note); (3) "I guess
  keep unqalome as we designed it": the chasm place (dunland-7103648) and the Chasm Trail's 21 hewn lines keep the hand;
  Bear Market's lines against hand entries take the readings (coordinator's reading of the day's answers; named in the
  report); (4) the sun flag (NO_SUNDEATH / SUNDEATH) always wins: its 17 lines skipped, and the two cellars the reading
  says not to apply skipped; (5) Y.8's 12 held rooms (the Rohan catacombs, Theddin's Deep) off SKY_HELD, so the found
  tool takes them; (6) the worked stone: "apply all" (the drafts' remainder, burrows and dug earth staying earth);
  (7) the sky drafts through the found tool's run, review and accept; (8) the ground-way layouts placed where they need
  no bake, the rest prepared for P6's bake.
  **P3 done 2026-10-10 (branch readings-p3-places; docs/tasks/place-readings/APPLY-2026-10-10.md, every line):** the
  first version (120 room-moving lines, 57 + 12 released skies, Bear Market) failed the coordinator's landing run:
  accepted, the stated skies took rooms out of the user's hand and Pandora frames (21 stale lines: Moria's
  patch:mume:1399634, Rivendell north, Bree, Fornost, the Troll Warrens, the White Ship) and out of 24 readings' spaces.
  A stated sky decides a room's space, so "readings win" (the look) cannot be had through it; every line that moves a
  room out of a frame or its reading's space is STOPPED. **Applied:** P3-moves 7 lines in 5 places; Y.8 released 21
  (Weathertop's halls, Carn Dum's two, Dreary Glade; 18 skies written) and P3-held 4; the blizzard laid out with its
  three runs. Against main on the 209 rooms of APPLY-2026-10-10-check.json: stale 0 vs 0, exits not meeting 60 vs 62
  (none new), readings failing 0 vs 0. **STOPPED, a question for the user:** 113 room-moving lines in 23 places,
  Bear Market, 48 released rooms (Rivendell north, Fornost's cellars, Moria's alcove, Sapo's Smial, Arvegil's hall,
  the White Ships, the Greyflood caves, the Rohan catacombs, Theddin's Deep, Inside the Cairn), the Bridgefields'
  holes, the troll hole, Rivendell's courtyards: they need a sky for the look alone (a field the space rules do not
  read), or the user's word that the new spaces are right (hand entries and readings moved to them). **Left:** the
  coordinator's found refresh (35 entries); the alley (a hand's `rooms` for its kiln loop: a question); for P6's bake
  the burned forest and the grey-tiled tunnel (APPLY-2026-10-10.md, "Layouts"). The cellars the reading says not to
  apply were applied earlier (P1, U1, the cellar trial) and are left; the front hall's earth cellar is worked stone
  since P1: questions, not changed.
  **Answered 2026-10-10, the user: "Look-only sky"; P3b done (branch readings-p3b-look-sky):** a room's `look_sky`
  (OverlaySchema) sets the look alone: the light, roofs and ceilings, the dark of rock (RoomSky.look_sky_of(),
  SkyRule.look_sky(); MapRoomView.sky, MapLighting, RoomCeiling, MapBuildings, WallKitRule and the other drawing
  readers), and wins over `sky` there; the found rules, MapLayout, storeys and the space rules keep reading `sky`. The
  sun flag still wins (SUNDEATH stays open; NO_SUNDEATH is never drawn open by it). **Applied:** the 105 stopped sky
  lines of 23 places as `look_sky` lines (accept batch P3b-look, each with its reading's quote and "drop this row to
  undo"; Bear Market included with `over_hand`, readings.json's `environment: interior` kept for its space; their
  `building` flags not written) and 16 of their masonry lines; the 48 SKY_STOPPED_KEYS rooms as `look_sky` in
  readings_skies.json (LOOK_ONLY_KEYS; their `environment` not written): 146 rooms in all. Left out: the 6 masonry
  lines of the Greyflood caves and the Rohan catacombs (they move cave:mume:1586603's, cave:fp:ef1d3f84db63's and
  patch:mume:288842's stairwell seats in the found run). **Still open:** the Bridgefields' holes, the troll hole and
  Rivendell's 11 courtyard lines (FIX.64's temple keeps its house) were stopped for other reasons and are not in P3b:
  each can now go as a `look_sky` line if the user wants it. Unverified: nothing looked at in the game.


**Next after the bug fixes (the user, 2026-10-04):** "After the bugfixes and GH soil and sea, next prio is on the map
analysis results. All the things we can add based on the analysed room descriptions. Walls, props, mist, fog,
lightning, wall textures, etc etc." The Coordinator's order, one fresh session (or worker) per item, independent
files first:
1. Y.11 mist sheets (designed and approved: docs/readings-proposals/ambience.md, last section).
2. Y.5 step 2, light tints and lamps by place (built 2026-10-04 on y5-lights).
3. Y.10 side kinds (data, then Map soil draws them), then FIX.57's outline walls by the towns' words; after FIX.69(a)
   lands, since both write readings_sides.json `side_kinds`.
4. Y.21 wall and floor materials per room (wall textures): the readings' `built.material` (2,192 rooms after a keyword
   pass: stone 775, timber 563), `verdicts.ground` (flagstones ...) and `provenance.built_by` for the masonry by
   culture (Y.17's first half); today these come from the region (data/overlays/regions.json `masonry`).
5. Y.12 particles and ground cover drawn from readings_ground.json.
6. Y.13 new prop kinds (built on y13-new-props) and Y.15 waterfalls.
7. Y.17 ruins, Y.18 the relief pass; Y.19 wind and Y.20 sound last.

From docs/readings-proposals.md (task 2) and the user's decisions in docs/proofreading/review.md (A1-A11 accepted,
B1/B2 fixed, D "soft": the readings' heights as a well-used hint, big mismatches to hand work or closer analysis).
Score = 0.8 x ease (S 5, S-M 4, M 3, M-L 2, L 1) + 0.2 x impact (highest 5, high 4, medium 3, low-medium 2, low 1).
Implemented one by one, in this order; each visual step shows the user its listed captures
(docs/readings-proposals/captures.md) before it counts as done, and every capture is asked for first.

- **Y.1 Heights, first step** (score 5.0; C S; I highest): a `reading` source in tools/terrain_facts.py (soft facts
  weighted by basis, docs/readings-proposals/heights.md), measured against Pandora on the misty block, nothing drawn;
  the big-mismatch list as a hand-work queue. Owner files: terrain_facts.py (performance session's: claim first).
  Open questions: which area is first without Pandora, the Trollshaws or Bree's surroundings; rivers a bank's drop
  below their banks (D2)?
  State 2026-10-03: built, switched on nowhere (an area takes it with `"readings": "soft"`); the bake ranks it 5,
  under Pandora, and skips held facts; the shipped bake is byte-identical. Measured in
  docs/readings-proposals/heights-measure.md: on the misty block's relief, 69% of the soft rises agree, 7% conflict,
  89% of the stated ways go the land's way; Pandora draws 97% of the block level and cannot calibrate. After the
  user's correction (order near-hard, amount soft) each rise has a hard `order` bound and a long-range tier is held
  apart: the land breaks 12% of the hard exit orders, 16% of the quoted long-range ones. Queue of 242 rows (95 in
  the block) in heights-queue.md, for a person. Next: the area entry without Pandora (`"pandora": false`)
  once the user picks the area; relief_read's intake (heights.md section 2) is what would move the misty block.
  **The user, 2026-10-04:** "Turn them on everywhere": the readings' height hints (a soft source, orders kept, amounts
  soft; memory mume3d-readings-height-soft-hint) go on map-wide, not area by area. Map soil's (the relief and the bake),
  after its R.3 chain.
  - The bake's three faults (heights-everywhere REPORT, "What the bake needs" 1-3), 2026-10-10, branch
    bake-three-faults, scratch-tested, NOT landed, one commit each: 1 seeds (babc7c07) changes main's land round
    the Redhorn (2,263 texels, no room); 2 rivers (0758e201) lets 22 Redhorn rooms down (Mirrormere 8.0), rivers over
    a bank 20 -> 9 on main, 101 -> 7 with the 39 areas; 3 seams (47a459a2) joins touching areas of the same settings
    into one solve (the list's order then moves nothing; main unchanged), but its exact pass then carries the
    Redhorn's and the Misty block's step cones across the joint region (Eregion's plains up to +40).
    Open questions: land 1 (the Redhorn's land without the Misty block's fins)? Recommended: yes. Land 2 (the
    Redhorn's rivers let down, Mirrormere 8.0 lower)? Recommended: yes. Fix 3: keep it for "everywhere" only after
    the cones are handled, or go to the report's map-wide solve? Recommended: hold 3, decide with Y.1's design.
    **Answered (the user, 2026-10-10):** fix 1 yes, fix 2 yes, fix 3 dropped (kept reverted, 27ab3592 on
    y1-first-solve, so it can come back from 47a459a2).
  - **Package 6a, option A built and measured (2026-10-10, branch y1-first-solve, shipped off):** the readings in the
Bake faults answered 2026-10-10 (the user): fix 1 yes, fix 2 yes, fix 3 dropped (kept reverted, 27ab3592 on y1-first-solve, can come back from 47a459a2); package 6a measured (branch y1-first-solve: W 0.5, anchor 0.1, cap 2.3); history in docs/history/todo-done-2026-10.md
    Open questions: count the orders between two water rooms as the water's (dry land alone: 351 of 4,582 broken,
    7.7%, passes) and bake with mode soft? Recommended: yes, after a look at the Trollshaws and the ABR mgoto places.
  - **Baked 2026-10-10 (package 6, branch p6-the-bake; CHANGELOG "The one bake of 'Wire what's read'"):** mode soft, W 0.5, anchor 0.1, cap 2.3 in
    bake.json; data/world/reading_facts.json in .gitignore, made again before each bake (`tools/terrain_facts.py
    --readings-everywhere --map=...`; the bake stops without it). The land is the measured R cap 2.3 byte for byte;
    12,281 rooms moved by the readings, median 0.29, p90 1.16, 382 at the cap; 380 orders broken at the end. The base
    land of the Misty block's sequence is baked with `--readings off`. Not looked at in the game.
- **Y.2 Blocked sides, existing kinds** (4.8; S; high): a generated data/overlays/readings_sides.json `boundaries`
  layer, rock and hedge for natural sides, stone only for built walls (docs/readings-proposals/sides.md).
- **Y.3 B3, the indoor test and the town branches** (4.7; S; 302 rooms): **DONE on branch readings-Y3 (a75ea6c5),
  for landing**: indoor() follows an underground sky (274 rooms indoors, all as their readings say); the rock words stop
  misfiring ("carved into the road", "hewn from oak", Michel Delving); 28 of the 39 surface-town rooms now open or roofed,
  11 left (Valinor's guild rooms, Hewn Halls, Stone Stairs, the Summer Terrace, Animal's Court) for Y.8's sky part;
  found.json re-made (53 entries, storage/readings/proofreading/y3/found-review.txt).
- **Y.4 Props, kinds the client has** (4.6; S; medium): a generated `add` layer with the reader's quote as evidence.
- **Y.2b The band renderer's straight runs** (from Y.2's captures, 2026-10-03): long hedge and rock bands run straight
  along cell edges at overview distance (RoomBands.build_band()); older than the readings, but it breaks "nothing
  natural on a straight line". Owner: whoever holds room_bands.gd (Architecture).
  **DONE on branch worktree-agent-a1e11940f15315e1e (2026-10-04), for landing; unseen** (nothing rendered): a natural
Built 2026-10-04 (branch worktree-agent-a1e11940f15315e1e, RoomBands.band_line(): natural bands follow a wandering line; tests/band_line_smoke.gd), for landing, unseen; history in docs/history/todo-done-2026-10.md
  - Open questions: is the swing enough from the overview camera (b3-overview:116654), or too much (bands now reach
    4.8 into a room)? Should a band between two rooms of different ground follow the ground's own blend line
    (terrain.gdshader's ground_warp(), shader-only today) instead?
- **Y.5 Light tint per place** (4.6; S; medium): per-room palette/saturation from the readings' light look, by place,
  never darker than today.
  Step 2 built 2026-10-04 (CHANGELOG, branch y5-lights): the readings' named light sources as room lamps (182 rooms
  drawn: torch, fire, campfire, lamp, fungus; DARK rooms keep exactly today's lamp, the flag standing, their 261 named
  sources kept in the layer as `dark` data only), golden, green and red tints and bright or glowing looks as palette
  nudges (380 rooms), and step 1's saturation fixed.
  Open questions: under rock the lamps are kept low (x0.75), since lamps in caves once read "way too obvious": right,
  or should glowing fungus not glow at all? Other tints (silver 27, white 26, blue 25, grey, pale) are left out:
  wanted? Lamps in DARK rooms whose words name a fixed fire: held by the flag rule; wanted?
  **The user's answers, 2026-10-04 (to the Coordinator):** keep the lamps as built until the user looks, "however the lamp model we use it
  way too modern. IS there anything more fitting to the style and time?" (A.10); add the silver, white, blue, grey and
  pale tints, muted; DARK: "DARK flag means that there is no sunlight, that the room is genuinely dark. If you come
  without light (campfire, stone fireplace etc) you see nothing as man, elf etc. Orcs do see in such rooms ... But if
  the description says lamp or lantern or fireplace - add them, with light source." So the 261 held DARK lamps are
  drawn (with their light), the room keeps no daylight.
  **Step 3 built on branch y5-dark-lamps (2026-10-05), for landing; unseen** (nothing rendered): 223 of the 261 DARK
  rooms' named sources drawn as lamps with their light (torch 72, fire 71, lamp 40, fungus 23, campfire 10, lava 7;
  under rock x0.75 as built; the room's sky and gloom untouched, so no daylight comes with them); 38 skipped as no fixed
  light: 16 a player's small campfire in the contents alone, 16 lit from the next room, 2 carried ("your torch"),
  4 out or unlit (tools/readings_light.py DARK_NOT_LIT). Silver 31, blue 31, white 26, grey 16 and pale 15 rooms
  tinted, muted (12% toward a stone-grey shade of each, never darker). tests/room_lamps_smoke.gd, test_readings_light.py.
  - Open questions: the 182 non-DARK lamps had no such check (some may be lit from the next room); lava and glowing
    fungus in DARK rooms are drawn too (not a lamp, lantern or fireplace): right?
  **The user, 2026-10-05:** "YES": lava and glowing fungus in DARK rooms stay lit as built. Circular Chamber 116943
  ("a musty cave amidst the collapsing ruin") stays under rock (the Coordinator's call, left to it by the user).
- **Y.6 Secret doors' looks** (4.4; S; low-medium): the readings step docs/outdoor-doors.md plans (its "Files and
  landings" item 5: a hand entry `door_looks` keyed by the edge, and a readings layer whose door field is read before
  the name); the outdoor-doors branch it waited for landed 2026-10-07, so it can start. With the wall kits (2026-10-06, FEAT.3/FEAT.5): a secret door that is a piece
  of the wall (RoomDoors.hang_slab_leaf(), slab_mesh()) is still cut from the dungeon kit's wall, so in a dwarven or
  elven room it turns as a slab of dungeon stone in a wall of the kit's; it wants the kit's wall for its slab when
  this is taken up. Not started.
- **Y.7 Herbs and sign texts** (4.2; S; low): **PARKED (the user, 2026-10-03: "Not now"); the data stays in the readings.**
- **Y.8 Skies, indoors, aloft (A1-A11)** (4.0; S-M; high): the found tool takes the accepted verdicts and the sky rule
  reads them under the hand overlay. Decided (the user, 2026-10-03): a plain shipped overlay layer under the hand layers, each room with its quote as evidence (as readings_sides.json, readings_props.json), not through found.json. Comes after Y.3 (which fixes A2's rule part) and writes only rooms the rules still get wrong then; split agreed with Map Editing: its P2 owns A1 entirely (the 597 CITY rooms, per-room roofs in data/overlays/readings.json, notes "A1"/"town words"); Y.8 owns A2-A11, skips every room with a P2 line and reports disagreements with one to Map Editing instead of overriding. P2's rooms: `python3 tools/town_roofs.py --list=roof` (245 rooms environment interior, 10 also sky roofed; on main 22004567, the next round 15389375 queued); it left 158 A1 rooms read under rock (Blue Mountains 113, Ost-in-Edhil 40) to Y.3, and FIX.51 (Rampart Road 1608, read under rock by the "carved out of" match) to Y.3.
  First part on branch readings-Y3 (221a6904): only `up_a_tree` (A7, A8: 117 rooms) ships; the skies wait.
  Open questions: accept the space review that ships A2-A6's skies and environments for 554 rooms? Written, they make
  the found tool propose 938 entries against found.json (61 spaces gone, 43 added, 95 placements, 390 skies); run
  `python3 tools/readings_skies.py --with-skies`, then `found run`, review and accept.
  **The user, 2026-10-04, on the held space review:** "DO what apply per description says. Apply "common sense" and zone
  knowledge as well. We do the visuals, they may be different. game applies hard flags." So the skies part is applied
  (tools/readings_skies.py --with-skies, found run, accept), with common sense per place; no list review. Next after
  FIX.67b's found refresh lands (both touch found.json).
  **DONE on branch y8-skies (2026-10-04), for landing; unseen** (nothing rendered): the skies are written by default now
  (--hold-skies for the old behaviour): 461 rooms (underground 276, open 105, roofed 18; 62 only up_a_tree), 97 held in
  `SKY_HELD` with a reason each; found.json takes 754 entries (23 spaces added, 51 gone, 53 changed), bake-input, a second
  run proposes nothing. Per place and why: docs/readings-proposals/y8-space-review.md, "Applied 2026-10-04" (Mirkwood's
  web tunnels open and aloft under the region's canopy gloom, not rock caves; roofed open-sided shelters keep their roof).
  - Open questions: 60 rooms held because a hand layout builds on their old space (Rivendell's north in FIX.52's keep
    frame, Fornost's cellars in its hand instance, both White Ships' decks, Dreary Glade in FIX.64's temple, Carn Dum's
    court, the Greyflood's River Bottom caves, Pandora's Moria alcove, Sapo's Smial, Arvegil's Stone Hall, Weathertop's 20
    hall rooms in its hand instance, the Bridgefields' 3 hobbit holes): should those
    hand spaces take the words (Map Editing's call)? 12 held for found-tool limits (the Rohan catacombs: L-4 moves rooms
    of a frame as world rooms and the load refuses the stored moves; Theddin's Deep: a stored fit the load does not
    reproduce, main's "fit answers differ"): fix the tool, then drop them from SKY_HELD.
    **Tried 2026-10-08 after FIX.88 (branch found): the tool takes all 12** (stated, `found run` passes its three
    checks and tools/found_refresh.sh explains and accepts every entry), **but none is taken, because each moves a hand
    instance of the user's**, so they join the 60 as the same question (SKY_HELD's reasons say so). The Rohan
    catacombs' ten (7 entries: 4 skies to underground, the patch's anchor, seat and evidence): the way into the user's
    instance patch:mume:288842 (TODO 1.18, "the Underwater Tunnel under the Isen") goes from the Isen (mume:288842 down
    into the Underwater Channel) to the battlefield (mume:12925058 down into the Battlefield Tomb) and all 16 of its
    rooms are seated elsewhere (2 cells west, 2.3 lower); nothing else on the map differs; the bake's input changes in
    that one space. Theddin's Deep's two (14 entries, 5 flagged maze): a cave of ten rooms (cave:mume:2714657) splits
    out of the Weathertop instance patch:mume:16715582, whose patch takes another anchor, kind and parent; 82 rooms
    differ. To apply the catacombs if the user wants the battlefield's way in: the ten rooms as `sky: underground`,
    `environment: interior` (the generator's A2; on this machine its classes file is missing, so by hand in
    readings.json with the reading's quotes), then tools/found_refresh.sh. Hollow trees found as houses
    (Old Forest Road 3, Lorien's Treehouse, the Ent-home): a trunk's look rather than a house's.
  **Released 2026-10-10 (the user: "Yes, readings win" for the 60; the 12 off SKY_HELD; TODO B.6 P3):** after the
  found run, 21 stay released (tools/readings_skies.py SKY_RELEASED: Weathertop's Great Hall and halls, Carn Dum's
  two, Dreary Glade; 18 skies written, three not under NO_SUNDEATH); 48 are SKY_STOPPED_KEYS (their sky takes rooms
  out of the user's frames or a reading's space) and the Bridgefields' three stay in SKY_HELD. Still held besides:
  A3's 17 roofed shelters, the six Mirkwood web rooms, the arbour, Barad-dur (docs/tasks/place-readings/APPLY-2026-10-10.md).
  **2026-10-10, P3b (the user: "Look-only sky"):** the 48 SKY_STOPPED_KEYS rooms written as `look_sky` (LOOK_ONLY_KEYS:
  33 under rock, 15 open, the sun flag winning; no `environment`): drawn as read, their spaces unchanged (TODO B.6).
- **Y.9 Water current** (3.6; S-M; low-medium): the reading's current as each room's base speed in WaterFlow.solve().
- **Y.10 New side kinds** (3.2; M; high): cliff, thorns, wood edge, fence, each a natural line inside the cell.
  Open questions: wanted, or cliffs from the heights only?
  **The user, 2026-10-04:** the hedge-and-gate kind approved: in open country a door the words call a gate, wicket or
  fence (Grazing Land 110579) is drawn as a hedge or fence side with a wooden gate, not a stone arch; town gates stay
  stone. Build it with Y.10's fence kind.
  **DONE on branch soil-y10 (2026-10-04, Map soil), for landing; unseen** (nothing rendered): tools/readings_sides.py
  writes `side_kinds` beside the coarse `boundaries` (cliff 320, wood_edge 450, thorns 396, brush 78, fence 66, scree 63,
  ruin_wall 8; height high 142, low 12; `along` supported, no quote names a part yet) and the hedge-and-gate on 59 door
  sides (fence 57, hedge 2, both rooms of each door); sea edges unchanged (58). A cliff only where the baked land steps
  by 2.4 (482 cliff rows on flat land and 254 on level hills left out) and, when drawn, only where the floors or the
  drawn ground rise 1.0 across it (else the rock band). Drawn by src/rooms/side_kind_bands.gd through RoomBands' band
  (MapPresentation.side_style() reads `side_kinds` first); the gate is RoomHedges.build_gate() (posts, a railed leaf
  that opens as a door). tests/side_kinds_smoke.gd. Rooms to look at: cliff 110495 W, 4311 S, 262 N; scree 7303 E,
  8774 S; thorns 102010 S, 7300 E; brush 110169 N, 117369 E; wood edge 636 N, 2989 W; fence 2528 N, 99027 E; ruin wall
  116893 S, 9014 W; gate Grazing Land 110579 S / Small Paddock 110582 N.
  - Open questions: the look of each kind (heights, density, the forest pack's fence piece as a rustic post-and-rail)
    waits for the user's eye; cliffs on level hills ("cliff" words, 254 sides) stay the plain rock band: should they
    be scree or a low crag instead? Slopes, banks and hills keep the plain rock band (no kind of their own): wanted?
    Fences in towns stay the town's (FIX.57).
  **The user, 2026-10-04 (after the landing, 5474b060):** the 254 cliffs on level land get a low crag or scree band (a
  broken rock band, scree at its foot, along a natural line, no fake drop); slopes and banks get a soft bank kind of
  their own (a grassy or earthen rise, no rock, height from the words; the land still decides the real drop).
  **DONE on branch soil-crag (2026-10-04, Map soil), for landing; unseen** (nothing rendered): `side_kinds` crag (rock)
  on all 254 cliff sides where the land is level and rock stands (a low band of the kit's outcrops and boulders, 0.7-1.4
  high before the words' height, gaps, tapered ends, scree at its foot; no face, no drop) and bank (hedge) on 76 sides
  whose words say slope, bank, incline, rise, mound, hillside, embankment, escarpment or an earthen wall, not rock, not in
  the mountains, a town or under rock (a mound strip on the drawn ground in the two rooms' ground colour, about 0.6-1.3
  high, uneven top, gaps, no rock, no shadow; left out over a step between the floors). The other kinds' entries are
  unchanged. Rooms to look at: crag 110495 S (Valley Bend), 111551 N (Rocky Plateau), 117849 S (Steep, Hilly Heath),
  112931 E (Hilly Nook); bank 20345 E (Under the Oaks), 122729 E/N (Brushy Dead-end), 117365 N (Depression of Rocks),
  118355 S (Gentle Stream, the bank on the land across). Also the sea cliffs (FIX.69(a) Q2): see FIX.69.
  - Open questions: the look of both (crag height and density; the bank's height, colour against the floor's shader);
    the 482 cliff rows on flat land outside rocky country stay unwritten: crags there too? Cliff words that are
    chasms or drops ("a deep trench", "a vertical drop") are crags on level land as well: fine?
- **Y.11 Fog per place** (3.0; M; medium): mist sheets per place. **Designed 2026-10-04 (Fable adviser,
  docs/readings-proposals/ambience.md, last section):** not the global weather fog (shader rebuilds, occludes); ground
  sheets along each misty place's outline reusing maze_mist.gd, fainter than the maze, fading at night and under
  weather fog; mist and fog drawn, haze a nudge at most, smoke and steam to Y.12, dust skipped. First step data only
  (readings_mist.json).
Built 2026-10-04 (CHANGELOG): place mist sheets in maze_mist.gd from readings_mist.json, Game > Ground mist on / faint / off; nothing rendered yet; history in docs/history/todo-done-2026-10.md
  Open questions: the look and the default strength (on as designed, or faint) wait for the user's live look or an
  off-screen capture of a misty place in both renderers; a room misty "over the water" with no water room beside it
  on the grid draws nothing; the dawn peak and haze's saturation nudge were left out.
  2026-10-10 (P4, branch readings-p4-mist-ground): the place mist thins near the camera (0.2 within 4 units, whole
  from 16; the maze's mist unchanged). Left: the picture round.
- **Y.12 Particles and ground cover per place** (2.8; M; low-medium).
Built 2026-10-10 (P4, branch readings-p4-mist-ground): src/world/place_cover.gd and place_particles.gd, tests/place_cover_smoke.gd; nothing rendered yet; history in docs/history/todo-done-2026-10.md
  Open questions: the look, colours and amounts wait for the picture round (both renderers, by night too); whether
  the readings' snow should give way to the weather's snow cover (GroundCover) where both lie; smoke still waits for
  a source model.
- **Y.13 New prop kinds** (2.8; M; low-medium): corpses, nests, roots, pools, ropes. Approved (the user, 2026-10-04:
  where the fit is not perfect, a list to generate with Meshy later, with placement, colour tone, culture).
Built 2026-10-04/05/10 (branches y13-new-props, y13-hut-frontage, readings-p5-built): seven new prop kinds, hut frontage and barn/stable/house frontage written by tools/readings_props.py; poor fits listed in docs/meshy-generation-list.md; all unseen (nothing rendered); history in docs/history/todo-done-2026-10.md
  Open questions: the look of the seven stand-ins waits for a live look or an off-screen capture; which Meshy entries
  to generate, and whether a hut seen beside a room becomes a frontage piece.
  **The user, 2026-10-04:** "Yes, if the fit is not perfect, make a LIST of things to generte with meshy later, prepare a
  file with as much description as possible for such an object. placement, color tone, culture etc etc" (built, above).
  **The user, 2026-10-04 (later):** huts seen beside a room become frontage pieces along its side (culture by region, no
  mannish huts in elven places). Meshy: "I've found mumedb.org. Another agent is currently downloading the whole DB,
  but we will have a great mobs descriptions! So, collect names of bad mobs and models, important items (armour and
  weapons, not other items yet). THe generation will happen a bit later and slower." So the Meshy list also collects
  mobs drawn badly or with a poor model, and important armour and weapons; nothing is generated yet.
  **Huts beside a room: built 2026-10-05 on branch y13-hut-frontage, unseen.** A `hut` prop kind (data/props/rules.json,
  Open questions: the look of the stand-ins; barns, stables and houses seen beside a room (about 40 readings) as
  frontage too?; several huts seen (a village's, a hold's) draw one hut: more?
  **The user, 2026-10-05:** "If possible": barns, stables and houses seen beside a room (about 40) become frontage too,
  by the same rules (side named by the words, culture by region, none in elven places); where the words see several
  huts (a village's, a hold's), draw as many as fit the side. The hovel's door: keep +Z as the town frontage (check at
  the first look). Approved, not started.
  **Built 2026-10-10 (wire what's read, package 5, branch readings-p5-built), unseen.** Kinds `barn`, `stable`, `house`
  Open questions: the look (the cubby and woodshed's facing at this use, the cottages' size beside a room); the
  layer's other drift since its last regeneration (6 statues, a table, 2 campfires, a candle stand) was left out: a
  full regeneration takes it in.
- **Y.14 Views as landmark candidates** (2.8; M; low-medium): data/landmarks.json, horizon_landmarks.gd.
- **Y.15 Waterfalls** (2.8; M; low-medium): a new effect in 96 places.
Built 2026-10-04 (tools/readings_water.py, src/world/waterfalls.gd) and 2026-10-10 (package 5: storey falls, falls in a stream's channel; tests/waterfall_addons_smoke.gd), unseen; history in docs/history/todo-done-2026-10.md
  - Open questions: the look (width, opacity, spray) waits for a live look or an off-screen capture; most falls lie on
    the eased slope between two rooms (median drop 2.5, steepest median 0.7), so a true curtain wants a drawn cliff
    (Y.18): wanted there? Falls between world storeys (down/up exits) never draw, since the world draws one storey at a
    time: hang a sheet into the storey not drawn? Land rooms beside a stream (27 "neither room water"): draw them too?
  **The user, 2026-10-04:** yes to a cliff step drawn under each fall (a curtain over rock where the words say
  waterfall); yes to falls in the stream's channel beside the 27 land rooms; yes to falls between storeys (the sheet
  hangs into the storey that isn't drawn).
  **Two of the three built 2026-10-10 (wire what's read, package 5, branch readings-p5-built), unseen.**
  Not counted on adra.xml (the --census run is slow): how many of the 27 land rooms and the 10 storey falls now draw.
  The 5 storey readings with no side (readings_water.py drops them) still draw none.
  **(3) The cliff step under each fall is package 6's (the bake changes the land; not built here).** What the bake
  needs, from this package: its input is data/overlays/readings_water.json's `waterfall` entries (123 rooms: the room,
  its `side` or "" for the largest drop, `partner` across/down/up, `role` top/foot); per fall across a side, the step
  between the top's and the foot's ground made at least a cliff's (over 2.56, GroundEdges.cliff_side()) where the words
  say waterfall, the foot lowered rather than the top raised, the step's line wandering (no straight edge); the client
  then needs one rule change, outside the bake: a fall's side counts as a cliff side though a way crosses it (today a
  way up or across keeps a side a slope), so the curtain hangs over the faceted rock. waterfalls.gd already lays its
  sheet down a drawn cliff's face. Falls between storeys need no step. Not touched here: map_elevation.gd,
  world_bake.py, data/world.
  **(3) left over by package 6's bake (2026-10-10):** the bake reads no input for it (bake.json's hand `drops` are for
  sides with no way); deepening the 123 falls to a cliff's height along a wandering line is new world_bake.py code
  (read readings_water.json's `waterfall` entries, lower the foot), then a bake of its own. Not built.
  **Hand fixes 2026-10-10 (the falls package, branch falls-hand-fixes):** the readings gave five rooms of three falls a
  partner between storeys whose up or down exit leads to the room beside, not over or under, so Waterfalls.place()
  skipped them ("the room it falls to is not drawn over or under it"): hand `waterfall` entries in
  data/overlays/readings.json (partner across, the true side) for the Stair Falls 116235 / 14975 (across the corner
  they share: the new hand `corner`), Rapid Water 7431 to Below a Waterfall 7457, and the Glanduin 12354 / 12353
  (MAPEDIT.25). No map-wide rule. **For later:** by MMapper's cells, 5 more rooms of 4 more falls share that skip:
  A Pool beneath the Waterfall 16444 / At the Top of a Waterfall 16426, Top of the Falls 15666 (to 15667), Above a Small
  Waterfall 21858 (to 21857), Bottom of a Waterfall 8210 (to 8211). Either more hand entries like these, or
  readings_water.py writes `across` with the side the exit's room lies on where it is not stacked; not decided.
  The hidden way between Branch to River Bruinen (7430) and Below a Waterfall (7457), a DOOR + HIDDEN exit with no door
  name, hung a boulder (door_look() fell back to the words and the land: rock); now open by hand (`boundaries` none on
  both sides, RoomSides.stated_open()), passing behind the fall's curtain.
    - Open questions: should hidden doors with no name generally draw no leaf (the way open, or only a gap in the
      bank), rather than what their words and land make of them? Not changed yet.
- **Y.16 Wading pose for A10** (2.6; M; low).
- **Y.17 Ruins and builders** (2.2; M-L; medium): masonry by culture, ruin props, wear later.
- **Y.18 Heights, the relief pass** (1.8; L; highest): the soft facts into the relief and the bake, area by area,
  after Y.1's measurement.
- **Y.19 Wind and sway** (last for now; L).
- **Y.20 Sound** (last for now, the user; L): there is no audio system.
  - **Y.20a Zone music** (F H; U M; I M; C S; *user*): the user asked 2026-10-08, separate from Y.20's ambience and so
    not held back by it. The music already exists: MUME/audio (github.com/MUME/audio, tag v26.04.0, fetched by
    MMapper's external/audio/CMakeLists.txt into its build dir) has 43 area tracks (`areas/<slug>.mp3`, 132 MB) and
    `sounds/level-up.mp3`. Licence: CC BY-SA 4.0, Lewis Buckingham (AI stems, remixed by hand), so credit and
    share-alike; level-up.mp3 is CC BY-NC 4.0 (Freesound). MMapper plays them itself (src/media/AudioManager.cpp:72,
    MusicManager.cpp): the room's area name lowercased, a leading "the " dropped, spaces to "-", folded to ASCII
    ("The Old Forest" -> old-forest); no match leaves the music as is, an empty area fades it out. Two players
    crossfade over 2 s, each loops, and a track's position is kept and resumed on return. The README lets a player
    replace a track by dropping a file of the same name in `areas/`.
    mume3d has no audio code yet, but the area name already arrives (Room.Info `area`, src/session/zone_scout.gd:13
    and 191; the map's `area` field). The work: an autoload MusicPlayer with two AudioStreamPlayers on a Music bus,
    the same slug rule and crossfade, a resumed position per track, a music volume (and mute) in the menu's settings,
    the credit in the about/licence text, and silence in the editor. The demo stage feeds areas too, so it can be
    tested headless (the slug rule and the switch, no sound). Godot 4 loads mp3 at run time
    (AudioStreamMP3.load_from_file), so it need not be imported.
  - Open questions: (1) where the files come from: (a) read MMapper's audio folder at run time (nothing copied, the
    user's replaced tracks win, but the web build has none), (b) commit the 43 tracks into mume3d/assets/audio
    (132 MB in the repo, works everywhere, the usual asset rule), (c) MMapper sends the track's name or path in the
    protocol, so the slug rule lives in one place. Recommended: (c) for the name with (a) for the files on desktop,
    (b) only for the web build. (2) Also play level-up.mp3 on a gained level (non-commercial licence)? (3) Should
    music stop or soften in fights, or when the character dies?
- **Y.22 The readings' 412 uncertain lines** (2026-10-09; the list: docs/tasks/place-readings/PUSH-UNCERTAIN.md on
  branch `readings`, tag archive/2026-10-09/readings): the lines whose reading would change a room's stone (natural,
  hewn, worked) or sky (open, roofed, underground) but are doubtful. **Decided by the user, 2026-10-09:** "You can use
  it to affect the lightning, visible lightning, but the sun flag for SUNDEATH of trolls always wins". So the sky
  readings may set how a room is lit and looks (light from above, the dark of a roof or of rock), while whether the sun
  reaches a room (a troll's sundeath) follows MUME's own flag (NO_SUNDEATH / SUNDEATH) alone, as the 17 sun-flag
  lines already say.
  - **The stone lines (171 rooms): apply all** (the user, 2026-10-09), the hand entries' and the holds' rooms too; the
    user complains where a wall looks wrong. Not applied yet: tools/place_readings_apply.py on branch `readings`.

  **Applied 2026-10-09** (0e75e22f): 212 lines in 63 places; left out 17 against the sun flag, 28 against the user's
  hand entries and holds, 129 that would take rooms out of their place, 5 stone lines on open rooms. Places to look at:
  docs/tasks/place-readings/CHECK-2026-10-09.md.
  **2026-10-10 (TODO B.6 P3; docs/tasks/place-readings/APPLY-2026-10-10.md):** of the rest, 11 lines applied (7
  room-moving, 4 of Weathertop's held rooms); the other room-moving, hand and held lines stopped (they take rooms out
  of the user's frames or their reading's space: a question); the 17 sun-flag lines skipped for good (the flag
  always wins); the chasm's two skipped.
  **2026-10-10, P3b (the user: "Look-only sky", TODO B.6):** the 105 stopped sky lines of 23 places (Bear Market
  included) applied as `look_sky` lines, the look alone, with 16 of their masonry lines; the sun flag still wins.
- **Y.21 Wall and floor materials per room** (3.2; M; high): the readings' walls, floors, masonry by culture and wear
  (Y.17's first half) instead of the terrain's and region's defaults; today every built wall above ground is the
  dungeon kit's dressed stone, a wooden hut's included, and every indoor floor paving
  (docs/readings-proposals/materials.md). Step 1 (data) built 2026-10-04: tools/readings_materials.py writes
  data/overlays/readings_materials.json, not loaded (it needs an OverlaySchema validator): 7,957 rooms; walls of 3,242
  (dressed stone 838, hewn rock 756, timber 502, living rock 485, earth 239, marble 163, rough stone 156, brick 53, hide
  32, wattle 13, living wood 5), floors of 2,832 (earth 915, flagstones 837, planks 377 ...), culture (mannish 1,379,
  dwarven 1,210 ...) and wear (ruined 1,030, neglected 936 ...). Next: load it, `family` into `masonry`, then the walls'
  tones and the floors (materials.md, "The proposed drawing step").
  - Open questions: timber walls (502 rooms) need new wooden wall pieces or a wood grain on today's wall: which? Keep
    the building fill (1,077 rooms take their building's walls)? Rough stone and earth their own look, or tinted cave
    rock for now? Carpets and rushes as floor tints or as props? Is the culture vocabulary right?

  **The user's answers, 2026-10-04 (to the Coordinator):** (1) timber walls as new wooden wall pieces (an asset search); (2) keep the
  building fill; (3) rough stone and earth get their own looks; (4) carpets as rug props where named, rushes as a floor
  tint; (5) the culture overrides the region's masonry.
  Step 2 (drawing) built 2026-10-05 on y21-materials-draw (docs/readings-proposals/materials.md, "As built: step 2"): the
Step 1 (data, readings_materials.json, 2026-10-04) and step 2 (drawing, 2026-10-05, branch y21-materials-draw; docs/readings-proposals/materials.md 'As built: step 2') built; the 2026-10-04 questions are answered below; history in docs/history/todo-done-2026-10.md
  sand); rug props where the words name them (16 rooms on adra.xml, the quote as evidence). Nothing rendered: the look is
  unverified, and the GPU compile of the terrain shader (capture tier) is owed.
  - Open questions: the look wants captures (asked for first): a timber hut, a rough-stone and an earth room, a pale
    marble hall, the plank, earth and rushes floors. Hide (32 rooms, tents) and wattle (13) still draw the kit's stone
    (wattle tinted as plaster): cloth walls for tents? Should the crude cultures' natural rock also reach orc rooms above
    ground outside a region of masonry (left as today: 125 rooms)?
  **Decided 2026-10-05 (the user left these to the Coordinator):** tents with hide walls (32 rooms) get cloth walls;
  orc and troll rooms above ground keep today's walls (no word asks for rock); a roofed room gets a vaulted ceiling only
  where its words name a vault or arch, not because its masonry is new (undo that default). Approved, not started.
  **Tents' cloth walls built 2026-10-10 (wire what's read, package 5, branch readings-p5-built), unseen.** The `hide`
  walls hang as cloth from a ridge line between poles in soft folds (WallPieces.build_cloth(), the kit's module, a
  doorway and a tied-back flap variant): canvas or leather by the words their evidence quotes (MaterialRule.tent_look():
  canvas, cloth or linen first, then leather, skins, hides, furs; a padded or upholstered lining keeps the kit's walls).
  Of the layer's 32 hide rooms: canvas 14, leather 12, padded linings 6 (the Training Room's building fill and its own
  room). No wall kit under a cloth look (WallKitRule.kit_for() already drops one under any look). No asset fitted (no
  cloth wall piece in assets/; the survival tent is a whole tent). tests/tent_walls_smoke.gd. Not done here: the
  vaulted-ceiling default and a tent's cloth roof (look_sky decides a roof; untouched).
  Open questions: the look (fold depth, the canvas and leather tones, both renderers).
## T. Tests and tooling

- **Next: terrain_smoke red on main** (2026-10-11): 8 errors (open rooms, the R2c mask, river bank 21449, hill sides,
  the rock sides of 2548 and 113164). Bisect and fix, or re-baseline. Not started.

- **T.20 Direction first in the checks** (F H · U H · I M · C S) *the user, 2026-10-11: "First check is direction,
  then all the rest. If direction says up, it is up."* tests/exit_directions_smoke.gd (map tier, its golden the open
  queue) and vertical_ways_smoke's "beside" (R.4's "Direction first"). Next: a check that fails a hand line or a
  placement which adds an entry to that queue (land.sh names the test for layout changes today only by its picks).

- **T.18 The tests as they stand on the desktop (2026-10-08)** (F H · U H · I H · C M) *the coordinator on the Arch
  desktop; docs/handover-2026-10-08/desktop.md, docs/perf/desktop-test-times-2026-10-08.md*. The scheme (CLAUDE.md,
  "How to run and verify"): a session runs `tools/quick_gate.sh` and hands over; the coordinator lands with
  `tools/land.sh --gate`; `tools/verifier.sh` has run on the desktop since 2026-10-08 01:43 (six slots,
  `GODOT_SLOT_STAGGER=0`), takes a head in minutes and named the landing that broke architecture_smoke within twenty
  minutes; a full run (`tests/run_all.sh --tier=all --no-cache`) is by hand. The last one, on 22f68653: **279 of 280
  in 1,835 s (about 31 min)**. The two tests the item T.x of 2026-10-07 listed as failing are green (buildings_smoke since FIX.85, 397f94b8;
  instance_cache_smoke since 7b3c6f8f, with `timeout=1200`). Open:
  - **`reach_preload_smoke` holds 70 % where it held 90** (b245ad85; the user, 2026-10-08: "I guess reduce the
    threshold?"). "What the window wants at the room arrived in stands" is 74-80 % at the median (67-68 before
    7b3c6f8f; 93-100 before R.3 P3; 100 on 17452f56 of 2026-10-02 on this machine). Bisected: the soil skirt of R.3 P3
    (c4ad2bfa) made a room about 5 ms dearer on the main thread (the fill 17.8 ms a room against 14.2). 70 holds
    today's state against getting worse; put the 90 back when P.15's last 3-4 ms a room are gone. On a fast walk the
    difference shows as rooms not yet standing when the body arrives. With this every test was green on b245ad85
    (279 of 280 in the full run of 22f68653, and this one alone).
  - **Its "least" check is printed, not held** (branch test-process, 2026-10-08): the load is read now (one
    `machine_load()` in tests/test_support.gd for the three tests that had a copy; reach_preload's read
    /proc/loadavg with `get_as_text()`, which gives nothing for a proc file, so the check had never run on any
    machine). The least is 3 % today (59-62 % on 17452f56), so holding 40 would be a second red check for the cost the
    median's 70 stands for: the line says `TODO P.15, not held`. Hold `ready[0] >= 40.0` on a quiet machine again
    when the readiness is back at 90.
  - **The verifier on the desktop runs the whole map tier** once the coordinator installs `.git/verifier/config`
    (`jobs`, `map = whole`, `stagger = 0`; tools/verifier.sh's header) and restarts it (branch test-process,
    2026-10-08): every non-serial map test at every head, the serial ones when no newer head waits and at every
    third at least, a report the moment a test is red twice, a `red/` file for every red test, and a verdict that
    counts what ran. Left: a real pass's time on the desktop and whether `jobs = 6` with one slot left free keeps the
    gates near 30 s; the confirming run of a red test goes beside the pass, so a test that only fails under load is
    said so only after one more run alone; `python_unittests` holds wall-clock deadlines and may go red beside six
    Godots; sessions killed with -9 leave their Godots running in the verifier's worktree.
  - **Errors after a test's verdict** (the same branch): a SCRIPT ERROR logged in a shared Godot while a test's nodes
    are freed and its timers run out fails that test, and its plain ERROR lines are counted (`errors=N`). Left: six
    fast tests log `Lambda capture at index N was freed` after their verdict (room_card_smoke 31 of them; ghost_look,
    friends_fight and keeper_card 2 each; creatures and far_ways 1; a full fast run of 2026-10-08): a timer or tween
    that outlives the node its lambda captured, each to be read in the game's code (does the callback outlive its
    node in play too?). Not looked into: plain ERRORs fail nothing.
  - **The verifier records no dependency list on the desktop.** Each of its five recording passes of 2026-10-08 ends
    "now fine-keyed: 0; failed under the tracer:" followed by every test it tried (149 of 149, then 169, 172, 174,
    166), each pass over in under ten seconds (`.git/verifier/verifier.log`). `strace`, which the recording runs the
    engine under, is not installed on this machine (`which strace` finds none): the likely cause, not confirmed by
    installing it. Until it records, every test keeps the coarse key (the whole tree), so a landing re-runs more
    than it need; the tests themselves are green outside the tracer. Whether some tests also fail under a working
    tracer (timing checks under strace) is not known here.
  - `world_surface_smoke`'s `AWAITING_BAKE` list (four areas, B.6) and elevation_smoke's and ledge_smoke's counts
    change with the next bake or applied place.
  - No nightly run is set up: the full runs of 2026-10-08 were started by hand (T.17b). With the verifier's
    `map = whole` the desktop needs none for the map tier; the capture tier (geo_tool_smoke@render since 2026-10-08)
    stays on request.
- **T.y The ThinkPad crashed twice on 2026-10-07** while a worktree re-imported about a thousand new assets and three map
  tests ran right after (`--jobs=3`). Until the cause is known: import alone, tests `--jobs=1`. A logger of load,
  memory and temperature writes /home/db/mume/storage/perf/crash-watch-2026-10-07.log.
  Since the evening (the dev-speed report's measures 1 and 2, branch `slot-helper`): `tools/godot_slot.sh` queues first
  come first served, staggers the starts by 20 s, waits while a sensor is hot, allows one Godot under the
  `performance` profile and takes imports alone; the machine's limit is `.git/godot-slots/limit` (3);
  `tools/thermal_log.sh` logs every zone. docs/handover-2026-10-07/meshy-batch.md, "Machine". Open: the cause of the
  shutdowns is still not known; a session whose worktree has not merged main runs the old helper.
- **T.17 What is left of the dev-speed report** (/home/db/mume/storage/perf/dev-speed/REPORT.md, section 3;
  measures 1 and 2 built 2026-10-07). `.git/test-runs.log` and `.git/godot-slots/runs.log` now record the waits, the
  worktree and the commit, which measures 3 to 5 need for their numbers.
  - **T.17a, T.17c: built 2026-10-07** (73598ce7, the finer key 9c97c892, verified under Godot e5fe0f76; CHANGELOG):
    the result cache, the quick gate and the verifier; CLAUDE.md has the rule. Left of the cache: the fine key needs
    recorded lists, and none is recorded on the desktop (T.18).
  - **T.17b A budget for a landing's map-tier picks, and the whole map tier at night** (measure 4, S + M): the budget
    is built (`tools/pick_tests.py --map-budget=900`, the verifier's), and the whole tier at every head is the
    desktop verifier's `map = whole` (T.18). Left: the ThinkPad keeps the budget; nothing runs the capture tier.
  - **T.17d The desktop (aza) for the map tier** (measure 6, M): the work itself moved to the desktop on 2026-10-08,
    which runs the verifier and the full runs (T.18). Left only if the laptop is to send work there: there is no ssh
    route from the ThinkPad.
  - **T.17e The twelve slowest map tests** (measure 7, M, one at a time): a sample per landing, the full sweep under a
    tiers.txt variant for the nightly run. `instance_cache_smoke` is fixed (7b3c6f8f; 513-529 s on the desktop, its
    own limit of 1200 s).
  - Question for the user: under the `balanced` profile three Godots at once ran at 67 °C; whether to try 4 in the
    limit file.
- **T.16** done 2026-10-04: town_sides_smoke outgrew the suite's timeout (per-test `timeout=` word in tests/tiers.txt); see docs/history/todo-done-2026-10.md
- **T.2 Shader errors in the tiers**: `tests/shader_compile_smoke.gd` (2026-09-30) checks the language headless and
  compiles every shader under xvfb in each renderer (its header has both commands). Done 2026-10-01 (CHANGELOG "A
  cold-cache run and the GPU shader compile in the capture tier"): `tests/run_all.sh --tier=capture` makes both xvfb
  runs (`shader_compile_smoke@forward_plus`, `@gl_compatibility` in `tests/tiers.txt`). Left: nothing runs the capture
  tier by itself (tools/land.sh runs the fast tier only), so a shader change still wants it run by hand.
- **T.4 Leaking tests**: `trade_windows_smoke` no longer leaks past the default allowance (the app's own 112 objects
  were a menu lambda holding its MenuRegistry, fixed 2026-10-01, a66e6b6). Still listed in `tests/leaks.txt`:
  first_person_smoke 1,730, hooks_smoke 1,360, unit_frame_smoke 140, key_hints_smoke 140: the map's class_name
  cycles reached through Hud -> Minimap (Combat looks' finding, 2026-10-01), to fall as the model/view knots break.
- **T.5 `tests/session_live_smoke.gd` has never run** *live, screen*. It needs a live MMapper, a
  window and `--no-profile`.
- **T.6 Missing tests**: `journey_smoke`, which waits for the journeys themselves (11.1, not built).
- **T.9 `skin_binding_smoke` was relaxed with the packs** (F H · U L · I L · C S). The skirts: done 2026-10-02
(CHANGELOG): `HipMotion.raise_leg()` turns a lying body's leg up about its hip when its skin lies under the floor; one limit for every body's legs, -0.02; history in docs/history/todo-done-2026-10.md.
  Left: the Ghost (no foot bones, so no HipMotion: it sinks 0.40 lying; measure its hip height from the skin, or
  give it no lying clips).
- **T.11 `room_signatures` loads no land** (F H · U M · I H · C S) *found by perf, 2026-10-02*. `tests/room_signatures.gd`
  loads through `MapReportTool.load_map`, where `has_land()` is false, so "signatures byte-identical" says nothing about
  land-dependent behaviour: easing, land spans, faces against the land, footprint blends. Several landings of
  2026-10-01/02 cited it for land-aware code (Architecture's R.2 parts also had ground_edges_smoke and captures). Until
  a land-loaded check exists, a land-aware change cites one (captures, ground_edges_smoke, perf's land-loaded probe).
  Done in part (2617ef30): `tools/land_signatures.gd`, the check with the land loaded (a map-tier smoke). Since 0b683e36
  room_signatures loads the land too. Left: re-check 2026-10-01/02's land-aware landings with it.
- **T.12 Tests picked by the files a landing changes** (F H · U H · I H · C M) *the user agreed, 2026-10-03*. land.sh
  runs the tests that load the scripts, scenes or data a branch changed (a file-to-test map from the tests' res://
  paths and preloads, transitively), plus a small fixed core, instead of the whole fast tier; the whole fast tier runs
  on main a few times a day (Release building) and catches what the map misses. Owner: Tools and resources.
  **Built 2026-10-04** (branch t12-test-map): tools/pick_tests.py; land.sh picks by default, `--all-fast` for the whole
  tier, `--show-tests` to see a branch's picks. Code picks the tests within 2 steps of it in the class graph (and the 3
  nearest that reach it at all); data the tests that opened it, recorded by `run_all.sh --record-deps` (strace) into the
  common git directory's test-deps/. On 16 recent landings: 5 to 81 of 136 fast tests, most about 10; a change to
  found.json picks 10 instead of 121. Left: record the map tier's deps (its suggestions fall back to the code graph,
  nearly every map test for a change to data/overlays/); have the fast tier on main run with --record-deps.
- **T.13** done 2026-10-04: One Godot process for the fast tier (tests/shared_runner.gd); leftover `own` tests are tracked in T.15; see docs/history/todo-done-2026-10.md
- **T.14** done 2026-10-04: pandora_surface_smoke red since the path rules (the test counts drawn lines plus trodden paths); see docs/history/todo-done-2026-10.md
- **T.15 The shared fast-tier runner leaks state between tests** (F H · U M · I M · C S) *2026-10-04*: five tests run
  in a Godot of their own (`own` in tests/tiers.txt: weapon_assets, hover_card, keeper_card, figure_pool, thing_card)
  because an earlier test's timers or signal connections outlive it. A reset of those between tests would let them
  back in. Owner: Tools and resources.
  **Built 2026-10-04** (branch t15-runner-reset): between tests the runner runs time 50 times as fast for 5 s of game
  time (the leftover SceneTreeTimers and tree tweens fire there, in no test), puts Engine.time_scale back to 1, the
  root's size and content scale back, lets go of held mouse buttons and actions, and takes off what is connected to
  the tree's signals. figure_pool, thing_card and hover_card are back in the shared lists. Still `own`: weapon_assets
  (the carried 2H_Ranged_Aiming on the body it builds; its reference is not the cause) and keeper_card (after
  place_trade_smoke only; what carries the inn's price across is not found).
  **Later 2026-10-04:** hover_card went back to `own` (it failed twice more in the shared runner after T.15; the
  Coordinator). So three are still `own`: weapon_assets, keeper_card (after place_trade_smoke only) and hover_card.
  Next: trace what each picks up (docs/handover-2026-10-04/tools.md has what was ruled out).
  **Second step 2026-10-04** (branch t15-shared-runner): five leaks found, each reproduced with a two-test list and
  green after. The frames' pacing (ground_model_fixture_smoke sets OS.low_processor_usage_mode_sleep_usec to 0: every
  later test ran unpaced; eye_height, unit_frame, thing_card), the wheel's bits left in the mouse mask (room_card's
  wheel_at(); hover_card's card never came up), RoomLayout.known_roles (place_trade's landlord answered a shop list;
  keeper_card's landlord was a shopkeeper), the pointer's last position, and the first frame after the drain stepped
  50 times as long. The runner puts them back (and a short list of static switches and memories, STATICS). Two were
  the tests' own: thing_card clicked a fighting orc while it still walked to its place (now waits until the figures
  stand still), weapon_assets sampled 2H_Ranged_Aiming after presentation_smoke had looped the shared clip (now samples
  it unlooped, as its file has it). Back in the shared lists: eye_height, unit_frame, thing_card, weapon_assets,
  keeper_card, hover_card. Still `own`: relief_scale, red even alone in some checkouts (the Coordinator) and the first
  test of its Godot both times in the runner, so no carry-over; not reproduced here; its message now says the drawn
  scale and the view's. Next: catch it failing with the new message.
  Between Godots (the Coordinator's question): every worktree's tests share one user:// (~/.local/share/mume3d-tests),
  and in it the space rules' cache (cache/spaces). Its key is the map's hash, the six SOURCES scripts and the
  constants; the rules also call MapPresentation (boundary, cave_mouth, room_text), RoomSky.sky_of, MapLighting,
  MapLayout (lay_out, realise, scale_of), RectIndex, GridSky, MapCatalogue.exits_of and OverlayKeys, which it does not
  hash. So a worktree on another commit can leave a result the next worktree's test reads as its own; relief_scale's
  made-up map (8f221a977f44) is cached there. Not proved to be relief_scale's or buildings_smoke's cause. Options: a
  user:// per worktree (losing the warm shader cache), or a key that hashes what the rules call.
- **T.10 The Arda look sweep: pictures of most of the map, checked for anomalies by a model** (F M · U H · I H · C L)
  *user, 2026-10-02; after the refactoring and the rendering work (R, P.1) settle, as the user said*. Off-screen
  captures (`tools/world_capture.gd` under xvfb, nice 19) on a grid over Arda: per area an overview, a few orbit views
  and the play view at its busiest rooms, in Forward+ (and a sample in Compatibility). A vision model (Sonnet, Opus
  for the hard ones) looks at each picture for anomalies: stray marks (the yellow arrows, unexplained chevrons), rooms
  floating or sunk, seams and straight cell edges, holes in the land, odd props, wrong grounds, things that simply
  look wrong. Each finding records the picture, the pose, the rooms in view and the layer (`--hide` tells which one
  draws it). Then: group the findings by cause, trace each group to its rule, file or data (a found.json entry, a hand
  entry, a code bug), propose the fix, and give the user a review sheet. The room reading (R.5) feeds it: a room's
  reading says what should be there, the picture shows what is. Kept as a baseline, so a later sweep diffs against it
  (the batching's look change, a bake). Prepared before then, cheaply: the pose grid and the anomaly checklist.

- **T.19 The test audit's leftovers (pins and goldens)** (F M · U M · I M · C S) *the test audit of 2026-10-08, the
  "pins" branch*. Done there: one Pandora test with a case an area; the raised rooms and the rooms' props as golden
  records (tests/golden.gd, `tests/accept_golden.sh name_smoke "why"`); the architecture test names file:line and the
  allowlist's line. Left:
  (a) tests/ledge_smoke.gd `placed_climbs == 12 and hand_climbs == 2` (another session had the file): count nothing by
  hand; for every `climb` of the three layers hold that the layout made it a ledge, or a slope where its rise is under
  RoomWays.ledge_kind_for()'s, and that no other room has one, naming the rooms.
  (b) tests/tiers.txt: `pandora_outside_rooms_smoke map` is `pandora_areas_smoke map` now.
  (c) The pins left as they are, each with what would end the hand work: tests/local_spaces_smoke.gd's Hobbiton table
  and small street (:1744-1770; the user's hand layout: a golden of the seven miniatures' boxes), its Bree `== 191`,
  `components == 35` and the 25-row float table (:1477-1573; goldens too); tests/big_places_smoke.gd's 152 / 152 / 80
  / 1372 (hold `members.size()` against the layer or the found layer's own count, as Moria's is against Pandora's);
  tests/world_surface_smoke.gd's LAID_CELLS and AWAITING_BAKE (read them from data/world/bake.json's stamp, so a
  bake updates them); tests/collector_perf_smoke.gd's two digests and tests/ground_model_fixture_smoke.gd's ten md5
  (fixture maps: leave, they are specifications); tests/waterfront_smoke.gd's room lists (leave: four days old).
  (d) tests/side_kinds_smoke.gd holds three sides the readings give a kind and the game draws otherwise (brush and bank
  drawn as thorns, a cliff as plain rock): why is not looked into.
  (e) The accept's rule is a rule, not a check: nothing fails a commit that changes tests/golden/ beside other files.
  The adviser's objection stands for the user: a separate accept commit leaves the commit before it red (bisect), and
  a squash removes the separation; the alternative is the golden in the data's own commit with a `Golden: why` trailer.

## A. Assets and licences

- **Hobbit houses, done 2026-10-10** (hobbit-models 5d5dd3a9; the user: "Existing house is too catrooney and bright. Take
  over those", the procedural hill "very slow ... Can we replace it with these?"; answered "Models everywhere"): nine
  community hobbit houses; 30 of 43 room-drawn hobbit houses now stand under a model, 13 keep the hill. Not looked at in
  the game's view.
  - Open questions: the Mosswood Cottage (a remesh, 5 credits, or drop it); the garden decor sheets and the round-door
    sheet as a Shire props kit; a model over a house's rooms has a door far larger than a hobbit's (it covers 16-unit
    rooms).
- **FIX.132 pandora_areas_smoke red on main** (found 2026-10-10 at the one bake's test round; the same failures with main's
  land swapped in): the blizzard 4 checks, Moria 1, NOC 4; likely from package 3 and the East Gate. Owner: none yet.
- **FIX.131 buildings_smoke red on main** (found 2026-10-10 by the models session, on 0fecb077 alone, 10 errors): rooms
  6894, 113256, 119464 "under rock and in a building, and no layer states it a cellar"; Flet of the Bards (22528) trees
  reaching into its lid. Also its smial checks skip on adra.xml ("the Shire's houses are not on this map"); the new
  tests/smial_roofs_smoke.gd covers the houses drawn as rooms. Owner: none yet.
- **Pictures in bulk, done 2026-10-10** (bulk-images 1b06620e; the user: "It turns out openai desktop chatgpt
  application can generate images en-bulk. Adjust pipeline to tell me to generate images based on bulk description
  files."): tools/images/bulk_images.py export/import/status; batches in storage/images/bulk/NAME/ (prompts.md to
  paste, inbox/). Not tried with the app yet: the first real batch tells whether it keeps one picture per block and
  the names.
- **A.18 Replace every Standout 7 body** (F H · U H · I H · C XL) *the user, 2026-10-09: "We need to actually replace
  all standout 7 models, eventually. They are too cartoonish, too bright. Their style does not fit. ... Mark all standout
  7 models for replacement. ... Quaternius is ok."* All 49 bodies under `assets/creatures/standout7` are marked for
  replacement (sheet: docs/captures/bodies-standout7-2026-10-09.png); Quaternius stays. Each replacement takes over the
  uses listed (player races from `data/races.json`, mob kinds from `data/creature_catalogue.json`, named mobs pinned in
  `data/mobs/notables.json`), in the muted Tolkien look (Freyja's paintings, A.11), rigged for the shared library.
  The player bodies are A.14's first batch (at least a man and a woman for every playable race); the rest by use, most
  named first.
Built 2026-10-09..11 (history in docs/history/todo-done-2026-10.md): the 49 Standout 7 bodies replaced by Meshy bodies (16 players, 40 common, townsfolk fallback, 63 named mobs re-pinned, shadow-bodies' 16, the last six), no Standout 7 body in any pool or pin; weapons from MumeDB (user: "Only the ones that have only standout 7 and known descriptions"), zone_models rebuilt, Bree tower and rigged blacksmiths; tools/blender/close_fists.py closes the fingers and adds knuckle marker bones (user: "on the screenshot neither open arms nor closed actually \"hold\" the weapon"); the moss cottage is off the garden cottages (user: "unless we know there is alchemist or elf sage somewher out in the wild, do not use it"), placed only at Silglin's Laboratory (103028); the per-file list of the 49 bodies and their uses is archived.
  - **How, decided 2026-10-09** (the user): Meshy with its biped rig, animated by the shared library (the trolls',
    orcs', hobbit's and giant's road), about 30 Meshy credits a body.
  - **Order, decided 2026-10-09** (the user): first one player body per race and sex, 16 (a man and a woman for each of
    the eight playable races; the orc, troll and dwarf women are missing today), about 480 Meshy credits; then A.14's
    first batch; then the mobs.
  - **Open hands** (the user, 2026-10-09: "the models generated somehow have open hands. This will probably cause issues
    holding swords and staves"). Checked: the prompts ask for fists, but most pictures show half-open hands and Meshy keeps
    the picture's hand; the rig has one bone per hand, no fingers (sheet: docs/captures/hands-meshy-2026-10-09.jpg).
    **Decided 2026-10-09** (the user): no credits for it, the existing bodies stay: try a Blender script that bends one
    model's fingers into a fist, and check whether the animations (a weapon in the hand) work with the hands as they are.
    **Next, after the user has tested it** (the user, 2026-10-09: "Put in TODO after testing. I am not sure how it looks
    like. Possibly, add both models in demo.sh with open and closed arms. Name accordingly"): in ./demo.sh, under the
    proposed looks, "Trial: man warrior, open hands (as made)" and "Trial: man warrior, closed fists (close_fists.py)"
    (Man_Warrior_Male_Meshy.glb and Man_Warrior_Male_Fists_Meshy.glb; wield a weapon to compare). If the user likes the
    fists: run close_fists.py over every rigged Meshy body (131; the originals kept in storage/meshy/), with `--bend 0`
    (markers alone) where the hands are closed already (the dwarf warrior's), and send a hands sheet; then drop the two
    trial rows. The Tripo bodies (no fingers either) want the markers too.
  - Open questions: next, A.14's caster and scout bodies (34, about 900 Meshy credits) or the Standout 7 bodies the mobs
    still use most (the townsfolk fallback first)?
  - **Asked 2026-10-09** (the user: "Please, replace last standout 7 models. And make demo.sh always load all models
    used in the game, plus an additional list of \"specials\", like the one with the fixed hand."): six bodies (Tom
    Bombadil; a hooded wraith for the wraith pool, the Ebon Wraith, the Dunland vellum spirit and Willow's soul; a
    ghostly knight for the ghostly captain and the spirit knight; a shapeless shadow for Unqalome; Nagrorh the vampire;
    a dwarven statue with a visored helm), about 160 Meshy credits; then no Standout 7 body in any pool or pin. The
    demo studio lists every body the game uses, read from its own tables, and a list of specials (data/demo/specials.json).
    **Done 2026-10-09** (branch last-standout): the six bodies (156 credits), no Standout 7 body in any pool or pin;
    the studio's "Every body in the game" and "Specials" groups. Open: whether the Standout 7 pack's files stay (tests
    and tools still load them as fixtures), and its weapons (data/weapons.json) are still Standout 7's.
  - **Asked 2026-10-10** (the user: "Added ruin catacom, may be a great entrance to underground 'ruin' places. Exit
    down."): the Meshy community Ruined Catacomb Entrance (CC0) at outdoor ways down into underground ruins. Chosen
    from the data (docs/catacomb-entrances.md: 27 clear, 17 doubtful); **the user, 2026-10-10:** the 27 clear ones.
    **Done 2026-10-10** (branch catacomb-entrance): 16 of the 27, the places entered by that very way down (a space's
    new `stairwell_model` in data/overlays/spaces.json, the catacomb at the anchor's stairwell in place of the built
    stair head). Open: the other 11 lead into places entered elsewhere (Fornost's and Ost-in-Edhil's instances, the
    Rocky Plains' crypt behind its gate, Rohan's Battlefield Tomb, the Strange Hill, the Ruins of a Fort, A Circle of
    Stones, End of Animal Track, Sheared Observatory, Ruined Tower 5586), where the way down is the room's own way
    (RoomWays): a catacomb there wants a way piece of the room's kind, not wired.
  - **Thirteen Meshy community imports, done 2026-10-10** (new-imports c537170f; the user: "New imports: better death
    trap sign, new tower to replace most of our white towers, prison cage, cave entrance with a door, boat, a few more 2
    storey cottages", then "Take all of them, assess where to use"): census on adra.xml: tower 5, ruined tower 5, white
    tower 2 (Mindon, Elostirion), guardpost 2, cottage 23, cave door 24, ruin 3. Not looked at in the game's view. The
    iron cage stands on the floor (the map has only two small hanging cages).
- **A stray dog drawn as a man, done 2026-10-11** (stray-dog; the user: "Thats not really a stray dog"): a follower,
  not marked "npc" by the room packet, went the player's way and got the townsfolk; a name of several words now reads
  as a creature's (CreatureCatalogue.resolve_player()). Not seen in the game's view.
- **FIX.128 The Meshy bodies lie, die and sit 3-7 cm off the floor and hold two-handed and bow grips wider than KayKit's**
  (found 2026-10-10 when Standout 7's fixtures left: animation_floor_smoke and skin_binding now check the library's own
  people, weapon_assets allows 0.3): fit RetargetedBody's hip motion / floor contact and the arm retarget to the Meshy
  rig, then move the checks back onto the Meshy player bodies. Owner: none yet.
- **FIX.129 rider_combat_smoke red on main**: "the rider stoops to one on foot: 0.17 rad". Owner: none yet.
- **FIX.130 rooster_death_smoke red on main**: the fowl pool holds the Tripo swan (Swan_Tripo.glb), which has no clip to
  die or lie down by. Owner: none yet.
- **FIX.127 way_kit_smoke red on main** (found 2026-10-10 by the models session, on 80bba685 alone): "109552 up to
  109553 (north) / 109560 up to 109557 (north): both rooms stand way_timber in the wall: nothing, nothing". Owner: none
  yet.
- **The catacomb over the room's own way down, done 2026-10-10** (catacomb-rooms 1ec1acde; the user: "cant we put the
  same miniaturized way down in the room? As a way down."): the other 11 places have it (`way_models` + `way_head`).
  Not looked at in the game's view.
  - 7 of the 11 (3965, 5640, 18242, 5808, 101155, 10972, 13189) are MUME HIDDEN doors; the user, 2026-10-10: keep the
    catacomb on them as now.
- **FIX.126 props_smoke red on main** (found 2026-10-10 by the models session, on a45b52eb alone): "A room's own props
  replace the derived ones" and "An author's variant overrides the text's" fail. Owner: none yet.
- **A.17 Animals that must move are generated on Tripo only, and only with the user's yes** (F H · U H · I M · C S)
  *the user, 2026-10-09: the other agent generated models for rabbit, snail, fish; "Meshy is known for not being very
  capable of rigging such models. If we'll have to regenerate the models to autorig them with tripo, the generation was
  a waste ... put a note to only generate such animals on tripo, with my approval."* Checked 2026-10-09 on main
  (0b1c955a): of the night's 35 bodies in `assets/creatures/meshy`, the 17 humanoids carry a skin (Meshy's biped rig);
  18 are static meshes with no skeleton and no clips: Bat, Beetle, Bruin, Crow, Duck_Mallard, Fish, Fornost_Cephalopod,
  Fungus, Leopard, Mouse, Rabbit, Slug, Snake, Songbird, Squirrel, Swan, Tusker, Vines. Meshy's rig is for humanoid
  bipeds only, so they cannot be rigged there. They stay as they are (they stand still in the mobs layer) until
  replaced.
  **Rule from now on:** any animal or other non-humanoid that must walk, fly, swim or crawl is made with Tripo
  (`tools/tripo/tripo.py`, docs/tripo.md: image3d, then the free `rigcheck`, `rig --type ...`, `animate`), never with
  Meshy, and only after the user approves the list and its price. Plants, fungus and still props may stay on Meshy.
  **Not wasted:** each of the 18 has its Meshy picture (`*_Meshy_Image_0.jpg` beside it; the jobs in branch
  `meshy/store`), and `tripo.py image3d JOB --from-meshy MESHYJOB` (or `--image`) makes the Tripo body from it, so only
  the Meshy 3D step is lost. Price per animal: 30 (v3.1) or 50 (P1) + rig 25 + about 10 per clip; `rigcheck` (free)
  says whether a slug, fish or snake can be rigged at all and as what.
  ~~Open questions: which of the 16 animals (not Fungus, Vines) to remake on Tripo, and with which clips; ask the user
  with the price before spending.~~
  **Done 2026-10-09** (the user approved $25 of Tripo credit; landed 8209eda9, f9fc49e0): 13 of them remade on Tripo
  from the night's full-size pictures, rigged and wired (bear, boar, lynx, rabbit, squirrel, mouse with the wolf's or
  the fox's twelve clips; beetle, snake, fish with Tripo's walk; crow, duck, songbird, swan with keyed Idle, Walk,
  Death). The slug (refused by the rig check) and the bat ("others") stay still Meshy bodies. Then 9 bodies of
  docs/tripo-generation-list.md (entries 5, 6, 7, 9, 10, 11, 13, 17), pinned in notables.json. Tripo balance 485.
  Left: the beetle stands tipped in Tripo's walk, the drake's tail curls on the wolf's clips, birds with folded wings
  have no Fly, nobody looked in the game; the list's water-drake (barely described) and tentacle (cut it from the
  kraken first) not made; the night's full-size pictures sit in storage/images/creatures/night outside git.

- **A.16 On the laptop: stamp the catalogues' sources, and take the store's scripts and prompts into git** (F H · U M · I H · C S)
  *the user, 2026-10-08: "Which catalogue paths do you mean? Why are they laptop only? How to fix this and block from
  happening?", then "For the props, we probably need some metadata instead, md5, name, time, relative path in the
  storage outside of repo. Add todo for the laptop, I'll tell it to fix it."* **For a session on the laptop (the
  ThinkPad, user `db`): only it has the files.** Done on the desktop that day (branch `store-paths`): the 74 sources of
  `data/props/meshy_kits/*.json` are records `{"path": <relative to the Meshy store>, "name": <file name>}` instead of
  `/home/db/...` strings; the tools find the stores beside the main checkout on any machine (`tools/store_paths.py`);
  `tests/test_store_paths.py` fails on a machine path in data or tools. What is left needs the store. Self-contained
  steps (docs/meshy.md, "On another machine", and docs/meshy-kits.md, "3. Catalogue", have the background):
  1. A worktree branch off main as CLAUDE.md says (`git worktree add .claude/worktrees/a16 -b a16 origin/main`), then
     `tools/store_paths.py`: all five folders must show without "(not here)" (meshy is `/home/db/mume/storage/meshy`).
  2. **Stamp.** `tools/meshy_kit/stamp_sources.py --dry`, read it, then `tools/meshy_kit/stamp_sources.py`. It adds
     `md5`, `time` (the file's modification time, UTC) and `bytes` to each record and touches nothing else. Expected
     last line: `74 sources ...: 74 stamped, 0 changed, 0 as recorded, 0 not here; 18 catalogues rewritten`. A
     `missing` line names a source that is not in the store any more: find the file (was it renamed, or kept under
     another job folder?) and correct the record's `path` and `name` by hand, or, if it is gone, leave it unstamped
     and say so in the commit; never invent a stamp. Run it once more: `0 catalogues rewritten`.
  3. **Check.** `python3 -m unittest tests.test_store_paths` (the records are well formed), and
     `git diff --stat data/props/meshy_kits/` shows only the 18 catalogues, one changed line per source.
     `python3 tools/meshy_kit/install.py data/props/meshy_kits/stairs-flights.json --no-blender --no-import` must
     leave that catalogue and `data/props/rules.json` unchanged (`data/props/imported_pieces.json` comes out with its
     pieces sorted by name, which main's file was not on 2026-10-08: restore it with `git checkout
     data/props/imported_pieces.json` in the worktree, or commit the sorted file as a change of its own).
  4. **The helper scripts, into git.** They live only in the store and the docs name them; they are code. Copy, do
     not move (the store keeps its copies until the docs point at the new ones):

         S="$(tools/store_paths.py meshy)"; T="$(tools/store_paths.py tripo)"
         cp "$S"/fit_box.py "$S"/bisect_mirror.py "$S"/mirror_front.py "$S"/turn_glb.py "$S"/render_views.py tools/meshy/
         cp "$S"/community-weapon-sheets/cut_tip.py "$S"/community-weapon-sheets/strip_normals.py tools/meshy/
         cp "$S"/single-wooden-stair/cut_above.py "$S"/tools/provenance_union.py tools/meshy/
         cp "$T"/stand_prop.py "$T"/sheet.py "$T"/anim_frames.py tools/tripo/

     A name that is not where this says (`find "$S" "$T" -maxdepth 3 -name '*.py'` lists every script there): take it
     from where it is, and take any other script that list shows and a doc or a provenance note names. In each, a
     `/home/db/...` literal becomes `store_paths.store('meshy')` (as `tools/meshy/meshy.py` does it) or an argument:
     `tests/test_store_paths.py` fails on one and its allowlist is not to grow.
  5. **The prompt files and notes, into git** (prompts are sources; the user asked for prompts beside the models):

         mkdir -p docs/meshy-prompts
         cp "$S"/HANDOVER.md docs/meshy-prompts/HANDOVER.md
         cp "$S"/elven-kit/PROMPTS.md docs/meshy-prompts/elven-kit-PROMPTS.md
         cp "$S"/elven-kit/PROMPTS-2.md docs/meshy-prompts/elven-kit-PROMPTS-2.md
         cp "$S"/moria-kit/PROMPTS.md docs/meshy-prompts/moria-kit-PROMPTS.md
         cp "$S"/moria-kit/WALL-PACK.md docs/meshy-prompts/moria-kit-WALL-PACK.md
         cp "$S"/shortlist-2026-10-07/SHORTLIST.md docs/meshy-prompts/SHORTLIST-2026-10-07.md

     and any other `PROMPTS*.md` the store has (`find "$S" -maxdepth 2 -name '*.md'`). Read each before adding it:
     **no API key or token may be in a committed file.**
  6. **Point the docs at the new places**: `grep -rn 'fit_box\|bisect_mirror\|mirror_front\|turn_glb\|render_views\|cut_tip\|strip_normals\|cut_above\|provenance_union\|stand_prop\|sheet.py\|anim_frames\|PROMPTS\|WALL-PACK\|SHORTLIST\|HANDOVER.md' docs tools/meshy/family.json .claude/skills assets/props/meshy-ways/README.md`
     and change `storage/meshy/<script>` to `tools/meshy/<script>` (and the Tripo three, and the prompt files); in
     docs/meshy.md, "On another machine", drop the paragraph "Still in the laptop's store only" and the note that no
     source is stamped. Provenance notes in `data/` that say where something was made stay as they are (history).
  7. `tools/quick_gate.sh`, commit by name (`git add data/props/meshy_kits/*.json tools/meshy/<each> tools/tripo/<each>
     docs/meshy-prompts docs/...`), the CHANGELOG entry in the commit body, hand the branch to the coordinator.
  **Also open, either machine:** the 40 tools that still spell a machine's folder (`tests/store_paths_allowlist.json`:
  mostly `--map` defaults of `/home/db/mume/adra.xml` or `/home/aza/mume/adra.xml`, and the readings' and perf
  stores) want one helper for the map and `storage/readings` as `tools/store_paths.py` is for these; the list only
  goes down. And `data/images/library.json`'s 115 `kept_at` lines are the laptop's absolute paths, kept as a record
  of where each picture's other copy lay (no tool reads them; `img.py` writes new ones as `storage/meshy/JOB/image.png`):
  rewriting them means rewriting the store's own records on the laptop, then `img.py index`.

- **A.14 Proper player character models, several per race, class and sex** (F H · U H · I H · C XL) *the user,
  2026-10-06*: "we need proper, really proper character models. More then one per class, race, sex. A few variants."
  First of the model work. The list is `docs/player-character-models.md`: MUME's nine playable races from the help
  files (subraces left out for now, except the Beornings), the classes that make sense for each (Warrior, Ranger, Scout,
  Healer, Mage, and Shaman for the Shadow's casters), both sexes, three variants each: 30 race and class pairs, 62 cells,
  186 models. Trolls and Beornings are warriors only; the Beornings are a special case with two forms, man and bear
  (the user, 2026-10-06).
  Today a dwarf, orc or troll of either sex shares one or two men's bodies, hobbits are scaled townsfolk, and the bear
  has none (`data/races.json`). Every model is a rigged humanoid the Universal Animation Library drives (the bear a
  quadruped with its own clips), at its true height (A.13), with no weapon in its hands.
  - **First batch, generated before any other model** (the user, 2026-10-06): per race a warrior type, a caster type
    (where the race has casters) and a slender type, male and female; trolls get warrior and slender, Beornings the
    warrior in man shape and the bear. 50 models, one each, standing in for every class of their type until the rest
    land. Table in `docs/player-character-models.md`, "The first batch"; prompts in `docs/player-character-prompts.md`.
  - **Open questions:** three variants per cell everywhere? Is the Shadow's caster a
    sixth class, Shaman, in `races.json`? Whole models per variant, or one base body per race and sex with outfits?
  - **Done 2026-10-09** (f923a279): the first batch's warrior man and woman for each of the eight races (16), rigged,
    first in data/races.json.
  - **Done later the same day (player-classes, 3055533e):** the caster and scout man and woman of seven races, the
    Beorning man and woman, a slender troll man and woman (no troll scouts or casters, the user); the Beorning's bear
    form names Bear_Tripo.glb but is not drawn as a form yet. Open: the second and third variants per cell (A.14's
    three per cell).
- **A.9 Buildings by culture and age** (F M · U M · I M · C L) *the user, 2026-10-04 (FIX.64b)*: models for the place icons and
  buildings by culture and age (an elven ruin, a new orcish building, ...); generate or find, muted Tolkien look.
- **A.15 The Meshy community batch's follow-ups** (F H · U M · I M · C M) *the user, 2026-10-06/07: "Process all of
  them"; docs/handover-2026-10-07/meshy-batch.md, docs/meshy-kits.md*. Landed: the rustic kit, the stairs, ten prop
  kits, five single props (the floral archway came back broken from the remesh and was removed, 2026-10-07), eight creatures, the weapon sheets, the Shire's hobbit-holes, the entrances (FEAT.7); on 2026-10-07/08 the second batch's "Import first" group (with 30768610), the hobbit homes outside the Shire as small models (ae165641), the Tripo crate beside the rustic one (f24e279a; a wide crate held to the kind's footprint, 3a60def3), and our own way kit (FEAT.12, cd6deff2). Left:
  - **The two models the user asked for on 2026-10-08** (a cap of 150 credits for the two; 21 spent, the balance
    6,683 to 6,662): the bigger dark tower is made (MAPEDIT.16 item 2; branch meshy-two); the two-sided dwarven
    open archway was NOT generated because it exists: `assets/wallkits/dwarven/gate.glb` is an open archway carved on
    both faces, and what stands shut is the stone leaf hung in it (U, "The outdoor doors"; entry 15 of
    docs/meshy-generation-list.md has the evidence). Left: the user's look at the tower; the leaf rule (U).
Done 2026-10-08 (history in docs/history/todo-done-2026-10.md): img.py merges the index (branch models); measured with tools/model_usage.gd (the user: "all the new props imported, new kits, the hanging props, new mobs - are they all assigned and in use?"): 232 of 451 imported pieces drawn, the rest put to use by their kinds, held by tests/meshy_looks_smoke.gd.
  - **Statues by who and state, 2026-10-08** (90 credits; docs/meshy-generation-list.md entry 20): the `statue`
    kind's `facets` (MapProps.faceted()) choose a dwarf lord, an elf, a king, a stone troll, a bear, the orcs' totem
    or a plain hooded figure, whole, broken or fallen (the last two cut from the whole model in Blender), by the
    room's words, else the makers' culture, else the place's state; 36 prominent statues keep the built shape and
    wait for the user (their quotes are in entry 20). *Left:* a look at them in play; the statue rule's false rooms
    (trees "like statues", mobs' lines); Moria's coloured stone (every dwarf statue is grey granite).
  - **Follow-ups, 2026-10-08:** a place's model file is drawn half way into the land's palette
    (PortalIcon.model_material(), MODEL_OWN_COLOUR 0.5: Bree's turf was a bright pasted tile); the hay is dyed
    straw-gold (`tint` on its pieces); the hollow-tree rule skips rooms that are the inside of a tree or a flet. A
    headless probe of real rooms found every new wall prop facing right (the notice board, torch, huts and stele to
    the room; the settle's back and the bed's head to the wall). **The statue: of 193 statue rooms the texts name a
    king in 1**; by the words near "statue": dwarves or Mahal about 39 (Moria: "stalagmites ... carved into statues
    depicting Mahal"), broken or fallen 34, trolls and other evil 15, warriors 14, elves 14, beasts 11, a man or a
    figure 3, a hobbit 1, unnamed 46, no statue word 15: the one king of Arnor is wrong in most; the user's to
    decide what to make (a plain weathered figure as the default, and looks by word: dwarf, broken, troll, elf).
  - **Bree, 2026-10-08** (69 credits): from outside it is a hedged village at the foot of its hill
    (assets/town/meshy-mannish/Bree_Village.glb, `model` on patch:mume:15286448; docs/meshy-generation-list.md entry
    19); two gate leaves are made for its gates (WallKitRule.TIMBER_GATE_LEAF, IRON_GATE_LEAF), hung by the walls
    work. Off-screen pictures of the new props in twenty rooms (captures-2026-10-08/models/08-props-in-rooms/) show
    them standing at believable sizes (bench, bed, table with stools, trestle table, statue, haystack, cage, cart,
    well, round hut, roots, lectern, torch burning); *not judged from them:* facings (the cart's, the settle's), the
    sheaves beside the haystack (not made out), the hollow tree (out of frame), the lean-to, the notice board (a
    black frame); the haystack draws pale under the room's palette.
  - **First props, the laptop's batch 3, the Prancing Pony, 2026-10-08** (318 credits; docs/meshy-generation-list.md
    status, entries 2, 3, 18): thirteen props made and in their kinds (bench or settle, haystack with sheaves, wooden
    cage, trestle table, box bed, notice board, statue, roots, wall torch, round hut, lean-to); of the laptop's batch
    3 (origin/meshy-batch-3) in use: the ruined gate and the ruin's stair (entrance look `ruin`, now four), the
    roofed well, the cart, the table with stools, the stone pick where orcs built, and by new word rules a heap of
    bones (22 rooms), a hollow tree (13) and driftwood (10). *Not used, for the user:* the bar counter (5.3 x 2.6: a
    wall counter's footprint is 3.2; it wants a `bar` kind in inns), the stool (no kind stands a stool at its own
    height), the lion fountain (the built jet rises in the basin's middle, not from the mouth), the arch of mossy
    slabs (0.67 m clear: no figure passes), the gilded shield (whose halls?), the Forest Sentinel (a second huorn or
    ent body: its crown's weights are unchecked). The hollow-tree rule also fires in two rooms that are the inside
    of a tree. The Prancing Pony's model is made and waits for its `model` line (FIX.117).
  - **Timber walls and the stone walls of Men, 2026-10-08** (204 credits; docs/meshy-generation-list.md entries 8
    and 17): rooms with timber walls are drawn with the Meshy timber wall, braced wall and doorway
    (WallPieces.MODELS; the built boards stay as the fallback); worked stone in the region `bree` wears the kit
    `mannish` (WallKitRule.PLACE_KITS: wall, buttress wall, round gate arch, corner pier, plank door). Both rooms of
    a kit's door now hang the same named leaf (RoomDoors.leaf_name(); 5 of Moria's 132 two-way doors were named from
    one side only). *Left, the user's:* does Bree keep the stone, and which regions follow; the timber set reads
    darker and busier than the built boards (the braced wall is two fence panels on one another); nothing seen in
    play.
  - **Wall kit pieces, 2026-10-08** (180 credits; docs/meshy-generation-list.md entries 9 to 13; FEAT.3, FEAT.5,
    A.13): the dwarven kits hang their own leaf at its true size (the slab; the iron-bound oak leaf for a door called
    door, gate, iron, oak or wood), the elven kits a pair of leaves in the open archway (the doorway modelled shut is
    kept, undrawn); a kit may draw a piece with one of several files (`variants`, WallKitRule.variant()): a kept
    dwarven hall's walls with a half-column, a niche or a band (a fifth of them), a ruin's two broken walls, cracked
    doorway and broken pier; the elven house wall is plain, the windowed panel its variant. *Left:* nobody has seen
    them (Moria is too dark in the off-screen pictures); the band is a square meander; the choice by a room's words
    (a room that says columns takes the half-column) is not built; the defiled kit has no variants of its own; a
    grand portal (A8) and the pillars C2 to C9 are not made.
  - **Places seen from outside, 2026-10-08** (the user: the Grey Havens "drawn with the Men's walled-town model",
    "one for other elven places too", "fix blue mountains as well"; 120 credits; docs/meshy-generation-list.md
    entry 16): Ost-in-Edhil, Rivendell, Lorien, the haven of Valinor and the Dwarven Halls of the Blue Mountains are
    drawn by models of their own (their `model` in data/overlays/spaces.json; entrance_models_smoke,
    portal_icons_smoke). *Left:* the Grey Havens' model (`assets/town/meshy-elven/Grey_Havens_City.glb`) is
    installed and waits for its `model` on patch:mume:10231973 and on Forlond's outside (FEAT.4, the havens work);
    the user's look at all six; data/overlays/found.json's `layout_inputs` hash is stale after the spaces.json edit
    (found_fresh_smoke; the coordinator refreshes it at landing).
  - Look at all of it in the game (nothing was seen there): the kit props decimated in Blender to a quarter (gaps?),
    the rustic kit's sizes and the cart's facing, the fences' joins, the bright plants of the forest and garden kits
    under the rooms' palette, the stairs stretched to the built footprint (a gentle model's steps grow tall; the walk
    follows the built flight's line), the spiral's last steps, the creatures' rigs in motion, the hobbit-holes'
    textures beside the turf, the weapons' grips. A screen check list for the V section once the user can watch.
  - If a decimated kit item crumbles: Meshy's remesh per item (5 credits) instead of Blender's decimation (docs/meshy.md).
  - 192 of the 408 installed kit items have no kind yet (296 of 409 before the second pass of 2026-10-07, which put 78
    more into kinds as `any` models: docs/meshy-kits.md; the Secret Tree Bunker's diorama was dropped, the user,
    2026-10-07: its files, piece, catalogue and provenance are gone, the download stays under storage/meshy/; a third
    pass hung 25 at walls, below). What the rest would need, for the user to choose:
    - **A new kind with its word rule:** the six big rock spires and the flat-topped outcrop (a `crag` for "crag",
      "outcrop", "pinnacle"?), the three watchtowers and the palisade platform (a `watchtower` prop, or an entrance
      look), the skull totem and skull banner (orc camps), the wheelbarrow, the hand cart, the wicker basket, sacks and
      spilled coins (a hoard?), the gates in a fence, the winches and gear posts (a mine's or a gate's machinery).
    - **Hung at a wall: built 2026-10-07** (the user: a place to hang things; docs/meshy-kits.md "Hung at a wall"): a
      piece's `hang` height, at the wall slots, off the gap of a way through. In use: 8 hanging lanterns as the `lamp`
      under a roof or rock (139 rooms; the street lamp is as it was), 6 chains as `shackles` (26 rooms), 4 clumps of ivy
      as `vine` (380 rooms), 3 fire baskets beside the floor brazier as `torch:brazier` (4 rooms), and, only where orcs or
      trolls built, the demonic kit's 2 amber lanterns (1 room) and 2 hook chains (12 rooms). Nothing seen in the game.
      **Left, for the user:** the lantern under a green gem and the potion goblet (glowing), the arcane banner pair and
      the demonic banners (whose?), the chain bar and the hook bracket of the demonic kit (wide single pieces; the
      bracket's split is doubtful), the punching bag (modern, and it wants a frame). Questions: only 4 rooms' words say
      "brazier", so the fire baskets are nearly unseen: should some wall torches (304 rooms) be fire baskets too? Should
      the demonic wall torch (`dungeon_wall_torch_single`) be the torch where orcs built (36 rooms)? Words for chains
      were counted (124 rooms; most are "a chain of hills" and chain mail, and the `shackles` rules already read the
      ones that hang), so no chain rule was added. Hanging from a ceiling, in the middle of a room, is not built.
    - **Things that stand on a table or a shelf:** flasks, tomes, orbs, potion trays, candles, goblets (about 20):
      a "on the table" slot for kinds that have one, or left to the containers' contents.
    - **Ground cover, not props:** 11 grass tufts, 5 bright broad-leaf plants, the thistle, thorn bush and ferns, 4
      jungle plants; the undergrowth lists (NatureKit shrubs, ferns, tufts) are drawn in bulk, and models of 1,500
      triangles each there need a cost check on the Intel GPU first.
    - **Held back for their look, by the catalogues' notes:** the trees of "Evolution of a Tree" (15 models; flat bright
      green, cartoonish). **Tried in one wood, 2026-10-07** (the user: "Try in one wood, show me"): Chetwood by Bree, 62
      rooms, behind `data/props/tree_trial.json` (`on`, ships false; or `MUME3D_TREE_TRIAL=1` for one run); off-screen
      before and after pictures and a verdict per tree in /home/db/mume/storage/perf/kit-trees/pictures/index.md. Under
      the palette alone they come out near black, not bright; tuned (`saturation` 2.5, `lift` 0.08) the colour fits;
      the sculpted style beside the faceted trees and hedges does not. The user, on the pictures: "The trees look
      good to me"; so the trial grew to Mirkwood and Fangorn (60 rooms each, picks from the rooms' words; 352f9a79).
      Walked there on the Intel GPU it was "very slow. Sluggish" (about 7 frames a second, three to five times the
      primitives), so the 15 trees were made again at about 2,000 triangles with Meshy's remesh (75 credits; pieces
      grove_*_2k, `"set": "2k"` the trial's default; 2665f091). *Left:* nothing of the light set was drawn in Godot
      (no frame time, no picture); a light tree has about as many vertices as the first, so whether triangles were
      what the Intel GPU was short of is not known; the user's walk with the light set, then keep, tune or drop.
      The trial still ships off; its code and file go when that is decided. Also held back: the yellow and
      purple toadstools (fairy-tale), the demonic kit's banners, dais, crystals and skull archway (evil places only:
      needs a culture's appearance), the crystals of both kits (the built ones take their colour from the words;
      models would need one appearance per colour).
    - **Tried and taken back:** the three cauldrons over a fire (the built cauldron has a fire only where the words
      light one; the models always burn: they want a `fire` appearance of their own), the long and leaning drying
      racks (too deep for the clothesline's strip along a side).
    - **Fused or doubtful items:** the desk with a jar, the trough set, the coffin with its lid, the winch with a
      pillar, the brown lump with a skull; the four forest floor slabs (`forest_floor_tile_*`: installed, unused,
      still open).
    - **Single pieces:** the footbridge (the bridges are built spans: FIX.84), the rune chest (dwarven hoards:
      FEAT.5), the stepped wall, the fan of steps.
  - A way to choose a stair model by hand in the editor (the overlay's `way_models` is read but only a hand edit sets it),
    and the same for a kind's `any` piece.
  - Open questions: (the crate kind draws the Tripo crate and the rustic ones since 2026-10-07, f24e279a; the chest
    kind has the wide-model fault the crate had: FIX.86); (demonic weapons reach evil bearers by the bearer's side since
    2026-10-07, one name in two: the share and the dark staff for evil staves are to be looked at);
    whether the dark bull's-skull shield stays in the general shield row; who carries the crystal staff; (every
    entrance tower is the Meshy one since 2026-10-07); whether ruin words should be read
    from descriptions too (names only now: 2 ruins on the map); whether houses drawn in place get hobbit-hole models
    too (their walls would have to hide under the roof; since ae165641 a home NAMED a hobbit hole or smial outside the
    Shire is a small cosy model as an instance, but four roofed homes in Bree are still town houses: 117692, 117696,
    117697, 119462, each wanting a hand space) and a way to force the hill on a house that got a model;
    whether the Enchanted Forest's four floor slabs are wanted at all (they stay installed and unused).
  - **The second batch of downloads (2026-10-07, 52 models in `/home/db/mume/manual_downloads/`).** Every file is
    described, with its evidence, pictures and credits, in `/home/db/mume/storage/meshy/shortlist-2026-10-07/SHORTLIST.md`.
    Its "Import first" group is in (the user, 2026-10-07: "Import first group and try one tree-monster with rooted
    feet"; docs/meshy-kits.md, "The second batch"; docs/meshy.md, "A body on roots"). Open, each pointing at its table
    there:
    - **"Worth importing"** (20 models, about 110 credits): three more tree creatures (Forest Sentinel, the second
      Forest Guardian, the Lanternwood Guardian: 10 each, and they come back as the first did, so decide first whether a
      second and third ent body is wanted), the ruin stairs as an entrance, the rough mossy archway, a stone well,
      the lion-head fountain (its jet's place), a table with stools, the U-shaped bar (the `counter` kind is a
      stretched table), a wagon, the primitive pickaxe (orc and goblin mines: the `of` appearance the dwarven one
      uses), the gilded shield, a second chest, the carved rock stair, three driftwood logs, two stump scenes, the
      bones heap (a den's floor, not the small `bones`).
    - **"Only with a decision"** (12 models, about 50 credits): the woodland pavilion (no kind), the fairy-tale tower,
      the hollow split tree, the mossy dead tree, the redwood, the pole tripod, the nest, the barbarian dais (orcs
      only), the desert ruins, the hollow log called an arch, the vivid mossy log.
    - **"Skip"** (8): unless the user says otherwise.
    - **From the first group, for the user to look at or decide:** everything in the game (nothing was seen there);
      the mossy kit's two arched doors, two more arch frames and floor slab (pieces without a use: the ways between
      kit rooms may want them); the arch frame's fit (a 1.5 m opening over a 0.19 m threshold at the `archway`
      kind's height: wider needs a stretch that flattens its point, so a wider arch wants its own model) and whether
      the `worked` archway should be a frame too; the hearth's colour (charcoal: it may draw near black under a
      room's palette) and its fire's size; the lantern post beside the rustic one in towns of Men; whether the
      trees that are mobs (ancient oak, giant yew, birch tree: the `plant` pool) should be a third ent, as they are
      now by the pool's hash, or stay treants; a "dead"/"withered" appearance of the `tree` kind from the two dead
      trees (installed as pieces, the huorn's bodies now); the porcini as one mushroom of 0.5 m among clusters (a
      cluster of three wants a built group or a smaller size) and as a body for the fungus mobs (`Mushroom_*`);
      the Forest Lord trial (a notable of its own, marked a trial: keep, drop, or mend its head's weights).
- **A.10 A lamp model fitting the period** (F H · U M · I M · C S) *the user, 2026-10-04 (Y.5)*: the lamp model in use is "way too
  modern"; find period lanterns, sconces, braziers, torches in the installed packs first, list candidates for the user.
- **A.11 Freyja's zone art as the style reference** (F H · U M · I H · C S) *the user, 2026-10-06*: MMapper's Description
  Panel ships 43 area paintings by Freyja ("MUME Aerial & Artistic Landscape Image Pack" v1.0.0, DALL·E 3 with her art
  direction, 1152x768 JPG), from github.com/MUME/images, shipped by MMapper with its assets (`../MMapper/build-release/assets/areas/`, installed as share/mmapper/assets/areas). They are keyed
  by normalized area name (`areas/lhun-valley.jpg`: lowercase, no leading "the ", spaces to `-`, ASCII), the same rule as
  `MMapper/src/media/DescriptionWidget.cpp`. Uses: a per-zone palette and mood reference (sky, ground, foliage, stone
  colours) for the regions' looks; a style prompt or reference image for Meshy generations of that zone; a picture in the
  area intro or menu. Terms (`LICENSE.JPG.md`): "non-commercial/fair use" for MUME MMapper, attribution to Freyja, contact
  via the MUME Discord. Decided 2026-10-06: do the zone palette and mood and the Meshy reference first, together; showing
  the picture (perhaps as the room info panel's background) is wanted later, not now; 2026-10-06 later: wanted on the zone page (FEAT.6). Open questions: whether to ask
  Freyja (Discord) for her prompts, originals and the zones not yet painted. The user contacts Freyja (2026-10-06).
  - **Painting colours measured (2026-10-06).** Median ΔE 21 between paintings, 17 between their ground halves.
    Chroma averages 21. 25 of the 43 are lit golden, which is light, not land. The paintings fall into five looks:
    dark mountains and evil places, dim warrens and marsh, olive Eriador, warm elven and Arnor stone, and bright open
    green-gold.
  - **Proposal.** Derive regions.json's `palette`, `saturation` and `ground_color` from the paintings' ground halves,
    toned muted, and show off-screen before and after captures. Later, a subtle per-look light and fog shift in
    MapLighting. Models stay neutral and are tinted at draw time; nothing is made per zone.
  - **Open questions:** go ahead with the proposal? Drop regions.json's rule that ordinary country shares one palette
    (only 5 regions have their own ground colour today)?
- **A.12 Prompt fixes from the 2026-10-06 audit** (F H · U M · I M · C S) *the user, 2026-10-06*. **Done 2026-10-06**:
  - f433207d and faf36eac: tools/meshy/family.json and prompt.py, picture first, culture, age and zone slots, light
    turned into effects, the measured kit sizes.
  - 73d9296a: the docs, storage/meshy's prompt files and the provenance prompts.
  - 11c986d8: img.py --style reads family.json.
  - Left: no picture has yet been made from the new prompts. Picture prompts of 1,800 characters are untested on
    nano-banana-2. The audit list as it stood:
(The audit list as it stood, done with the commits above: one family file, prompt.py fixes, picture-only prompts, size table, stale references, colours, contradictions: docs/history/todo-done-2026-10.md.)
  - **Provenance.** Record the prompt verbatim and the task id in data/asset-provenance.json.
- **A.13 One size table for models** (F H · U H · I H · C S) *the user, 2026-10-06: "double check the sizes, this is
  important"*. `docs/model-sizes.md` holds the sizes measured from the code and the installed GLBs, plus every wrong
  number in the docs. The key numbers: 1 unit is 1 m; dwarven walls 1.0 deep (drawn 0.5 a face); the dwarven doorway
  opening 1.44×2.75; a dwarf 1.25 tall. A bug came out of it: there is one shared door-leaf file, scaled from
  3.0×3.6×0.8, so a leaf modelled at its true 1.44×2.75 would be drawn 0.66×2.06. Open questions (the doc's "Open",
  each with a recommendation):
  - Door leaves, decided 2026-10-06. The user: "I would hope we would model proper sizes in the future and remove the
    workarounds. For now, there apparently needs to be a workaround with the sizes." So:
    - The goal is every model made at its true drawn size, with no scale-to-fit.
    - Prompts and the size table always give the true size (dwarven leaf 1.38×2.69×0.25; elven a pair of 0.82×3.6×0.12).
    - For now, a native leaf size per kit in `WallKitRule.KITS` (file, W/H/D, single or pair), so true-size leaves draw
      right. The shared 3.0×3.6×0.8 stretch goes once every kit has its own leaf.
  - Dwarf-scale furniture, decided 2026-10-06 (the user took the recommendation): `dwarven` appearances in
    `rules.json` for table, chair, bench, chest and bed at about 0.74× (table about 0.62 high), low and broad, modelled
    at that true size. Hobbits later, the same way, at about 0.65×.
  - Heights, decided 2026-10-06: a dwarf is 1.25 (the client's value; fix the prompts' 1.35), and a troll is 2.6 as a
    mob and as a player alike (the client's player table says 2.3 and changes).
  - Decided 2026-10-06 (the user took all three recommendations):
    - New dwarven and elven wall panels are 1.0 deep raw, house walls 0.6.
    - A grand dwarven portal is its own kit piece with its own measured opening; the kit doorway stays 1.44×2.75.
    - Hobbit-scale furniture waits until Shire interiors get their own pieces.
**Landed 2026-10-06 (466b0c7f; history in docs/history/todo-done-2026-10.md):** per-kit `own_leaf: {file, size, pair}` in `WallKitRule.KITS`; table and anvil native heights; dwarf-size furniture by resizing (table 0.62, chair 0.70, bench 0.66, chest 0.55, bed x0.735).
  - **Left:**
    - The leaf models themselves, made with Tripo P1: dwarven single 1.38×2.69×0.25; elven a pair of 0.82×3.6×0.12.
      Then add `own_leaf` to each kit and drop the shared-leaf stretch (it is marked TODO A.13).
    - The elven switch to gate-open plus its pair, after the user's look at the Tripo work and tripo-trial's landing.
    - Proper low and broad dwarven furniture models; the user holds these.
    - The player troll at 2.6.
    - No dwarven open archway is wanted as a model: `dwarven/gate` is one, open and carved on both faces (looked at
      2026-10-08; docs/meshy-generation-list.md 15). The open question is when its leaf hangs (U).

- **A.1 Packs to fetch by hand or buy** *user*. On 2026-09-29 the Standout 7 Wizard, Elf, Army,
  Skeleton, Golem and Horror tiers, the Universal Base Characters and Outfits (as raw stock in
  `assets/creatures_stock/`), the Treant pack, the Low World kit (gitignored,
  `tools/install-lowworld.sh`), the Easy Enemy Frog and Wasp and the Farm Sheep were installed
  (`docs/packs-wanted.md` has what is still missing); the Base tier and the Bestiary Source were
  not. The tables below are the list as it stood. Put each in its folder,
  as `assets/creatures/README.md` describes. Free Standout 7 LOWPO tiers from itch.io (licences
  unrecorded):

  | Pack | For | Folder |
  | --- | --- | --- |
  | Wizard | Gandalf, Saruman, Radagast, guild mages | `standout7/wizard/` |
  | Elf | Elrond, Glorfindel, the elves; perhaps a female elf | `standout7/elf/` |
  | Army | Gondor, Rohan and town guards | `standout7/army/` |
  | Skeleton Army | barrow undead | `standout7/skeleton/` |
  | Golem | constructs; renamed into `standout7/troll/` it replaces the troll stand-in, and a lava recolour is a free stopgap Balrog | `standout7/golem/` |
  | Horror | wraiths, undead, the werewolf | `standout7/horror/` |
  | Base | a generic NPC body | none named |

  Other packs:

  | Pack | Terms | For | Folder |
  | --- | --- | --- | --- |
  | Quaternius Universal Base Characters + Modular Character Outfits – Fantasy | CC0 | put each outfit on a body and save it first, e.g. `Ranger_Man.glb` | `quaternius/universal/` |
  | Tennessippi Free Treant Pack | free | ents, huorns, willows | `treant/` |
  | Low World – Forest Animals Kit | US$9.99 | bear, boar, deer, fox, moose, rabbit, stag and wolf, with the only animal sleep clips found | `lowworld/` |
  | Quaternius Bestiary Source | Patreon, QAL v1.0 | demon knight (Balrog), armoured brute (troll, giant), werewolf (warg) | `quaternius/bestiary/` |

  Buying the Bestiary, and putting QAL files in a public repository, are the user's call.

  Optional:
  - the Drive glTFs of the Modular Farmer, both Adventurers and the Witch. They would replace the
    poly.pizza copies and settle the Witch's label; `races.json` would change .glb to .gltf.
  - Easy Enemy Frog and Wasp (CC0, Drive), for frogs and lizards;
  - the Farm pack's Sheep (CC0).
- **A.2 Creatures on stand-ins or silhouettes** (`data/creature_catalogue.json`):

  | Creature | Stand-in today |
  | --- | --- |
  | Troll (also the troll player race, and Bert, Tom, Bill and Crusher) | none since 2026-09-29: the Standout 7 Rock golem as Stone_Troll |
  | Giant | the Thug at 3.2 |
  | Bear, including Beorn's | the Low World bear where installed (gitignored), else the wolf |
  | Boar | the Low World boar where installed, else a pig with only Idle and Jump |
  | Warg | the wolf (the Low World one too where installed) |
  | Wraith | none since 2026-09-29: the Horror Ghost, darkened |
  | Balrog | Ash_Walker at 3.5, with embers |
  | Treebeard and the Ents | a bark-tinted Monk |
  | Old Man Willow and huorns | a tree silhouette until 2026-09-29; the plant archetype (willows, huorns, ents) draws the treants now |
  | Hobbit (a stout, barefoot hobbit is wanted) | townsfolk at 1.10 |
  | Wose, crow, songbird, mouse, big cats | other stand-ins |
  | Arwen, Galadriel and Goldberry | the male Elf_Archer, although women's bodies now exist |
  | Uruks | generic orcs |

  - Since the packs of 2026-09-29 (merge db891f3, `docs/model-coverage.md` has the counts): the
    troll, wraith, ents, wizards, elves, soldiers, skeletons, golems, bear, boar, frog, wasp and
    sheep have models; badgers and wolverines are drawn as the Low World rabbit; the Vampire and
    the moose are only choosable by hand; Cethiel's dragon (converted, four clips) rests 0.30
    below the origin and needs grounding before it is vendored; the Forest Monster (converted,
    six clips, textured) is not vendored yet, for troll or huorn once its look is judged; both
    in `../assets/downloads/fetched-2026-09-29/blender-proof/`.
  - Update the notables' `stand_in` notes; a female elf body is still wanted.
  - There is no dwarf woman and no orc woman.
  - 15 kinds are plain silhouettes: snake, bat, fish, insect, crawler, plant, undergrowth, fowl,
    sheep and goat, lizard and frog, dragon (including Mithnaur), demon, construct, kraken-like
    beasts, mist.
- **A.3 Decisions** *user*:
  - Traveller_Female wears a short top and shorts, yet is still first for elf and half-elf women
    and preferred for rangers. Keep her, drop her, or move her down?
  - Women are offered the realistic Quaternius bodies and the big-headed Standout 7 Healer in one
    list.
  - The Witch is labelled CC-BY 3.0 on poly.pizza, though her pack is CC0. Until that is settled,
    credit "Witch by Quaternius (poly.pizza)".
  - **Bestiary Puglin is committed, although QAL v1.0 §3a forbids redistributing the files.**
    Nothing uses it. Drop it, or gitignore it and install it by script like the town pack. Its
    provenance entry says "custom", and its licence file is not beside it.
  - Standout 7 licences are unrecorded; by the user's word they are assumed free until the
    repository goes public. The CC0 for King and Medieval_Woman came from notes, not the vendor
    page, and the Items pack's URL was never fetched.
  - The heightmap data's licences: the ME-DEM's origin is uncertain, and ME-GIS asks users to
    request permission. Neither is in provenance.
  - Blender 5.2.2 LTS is installed in `~/opt/blender` (2026-09-29, docs/models-pipeline.md). The
    .blend-only models it unlocks: Cethiel's dragon is converted and staged (four clips), the Wolf
    too; the Forest Monster is a .7z and the machine has no 7z; the boar and the raven are not
    staged yet.
  - The unused `_RM` animation copies and `Mannequin_F.glb` are committed.
  - Accept or undo the edits made outside their owners' files in the creatures round (the banner
    dye in `map_props.gd` `kit_piece()`, the edits to `tools/model_report.gd`, and the new
    `tools/make_silhouettes.gd`), and the hand assignments made at 00:40 in `data/mobs/mobs.json`.
- **A.4 The town pack on other machines**. `tools/install-town-pack.sh` is bash, so on Windows it
  needs Git Bash or copying by hand.
- **A.5 Model coverage and the smobs** (`docs/model-coverage.md`, rerun `tools/model_coverage.gd`): of 928 mobs and notables, 514 draw a model of their own kind, 174 a stand-in, 71 the townsfolk, 169 a silhouette; 35 of 50 models (all library bodies) play every main action, the 15 animals lack sleep, get up and a real knockdown; of the 35 smobs 7 are acceptable, 21 on stand-ins, 7 with nothing, each with a proposed body, size, tint and prop, and 21 mobs.json hand entries listed.
  **User, 2026-09-30:** use the proposed models (docs/model-coverage.md §3); see them in a demo mode (7.14).
- **A.6 Anachronisms and miscasting in models and terrain** (F H · U M · I M · C M) *user asked, 2026-10-03*.
  Go through every model, prop, texture and terrain material in use and check it against the Third
  Age look: anything modern or out of period (clothes, tools, firearms, lamps, glass, machinery,
  modern building parts) and anything plainly miscast (anime or big-headed cartoon bodies, flashy or
  too bright colours, sci-fi or high-fantasy trim). For each hit: replace it at once where a fitting
  model or material is already on disk (with a CHANGELOG entry and the reason); otherwise flag it in a
  list (`docs/model-audit.md`: asset, where it is used, what is wrong, proposed replacement or pack to
  fetch). Judging from files and `tools/model_report.gd` is headless; looking at the models on screen
  (the demo studio, 7.14) is *screen*, so ask first. Feeds A.1 (packs to fetch), A.3 (Traveller_Female,
  the Standout 7 Healer) and 7.11.
- **A.7 Very low-quality models** (F H · U M · I M · C M) *user asked, 2026-10-03*. Find the models
  that look too crude beside the rest: too few polygons, no or broken textures, silhouettes and mounds
  standing in for real creatures (the kraken draws `silhouettes/mound.tscn`, A.2, docs/model-coverage.md),
  wrong scale, missing clips. Replace where something better is on disk; otherwise list them with the
  replacement wanted in the same `docs/model-audit.md`, so the list for packs to fetch or buy (A.1) grows
  from it. Same *screen* rule as A.6.
  **Audit from metadata 2026-10-04** (`docs/model-audit.md`; headless, nothing drawn or changed): 21 of 58 archetypes
  have no model of their own, 10 drawn as silhouettes (beast/kraken mound, dragon, demon, snake, bat, fish, crawler,
  vapour, fowl, undergrowth) and 11 by borrowed bodies (bear and warg as the wolf, boar as the pig, giant as the thug,
  wose as the monk, hobbit as the adventurer, birds as the eagle, small beasts as the rat); the lowest models in use are
  the farm animals and the wraith (about 600 triangles), then the golems and the stone troll (about 1,200). The
  bought Low World kit was installed the same morning (bear, boar and rabbit models of their own; 18 archetypes left
  without one). Left: pictures of the section 2 and 4 models
  with the user's go-ahead, and the replacements.

- **A.8 Elvish city models** (F M · U M · I M · C M) *the user, 2026-10-04*. The elven towns (the Grey Havens, Rivendell,
  Lórien) have no street frontage of their own: TownKit.frontage_for() fell back to the hamlet hovels, which Map
  Analysis is turning off for those regions (FIX.48), so their streets stand bare until this lands. Find (or buy) elvish
  town pieces: house fronts, walls, arches, small towers, lamps, in the muted Tolkien look (graceful, pale stone and
  timber, no fantasy-game glow), CC0 or other licences the user accepts; record them in data/asset-provenance.json and
  add an elvish frontage set to TownKit for the elven regions. Owner: Tools and resources (models and assets).
## D. Docs that lag the code

(F H · U L · I L · C S)

All done on 2026-09-30 (CHANGELOG "Docs that lag the code (TODO D)" and, for MMapper's `FrontendReplayCache.h`, "FIX.3").

## W. The weather session's open items

These are in the weather session's area; coordinate before touching them. From docs/weather.md,
"Not built yet" and "Order of work":

- **`MMapper.Weather.State`** (sky, fog, light as sun/moon/dark/artificial, darkness, `exposed`,
  `lastOutdoor`, `source`). It needs:
  - a `light` signal on GameObserver and a builder in `FrontendMessages.cpp`;
  - the `NUM_GMCP_*` bumps, TestFrontend tests and a spec section.

  `MumeXmlParser::parseGmcpCharVitals` collapses sun and moon light into "lit", and a `" "` weather
  and a null one both into NICE; the package must keep them apart. `_set weather` and `_set fog`
  come through as `source: override`, with a test.
- **`MMapper.Weather.Map`**, from `map weather`, `weather global`, `map fog` and `map darkness`: zone
  cells with the time they were seen.
- **Not built:**
  - the darkness spell's room line (the wording is *live*);
  - cloud shadows;
  - fog drifting in from the side that `Weather.Event` names;
  - dense fog drawing `Someone` as a grey silhouette;
  - sound, with thunder 1-4 s after a flash;
  - wind in the vegetation.
- **Decisions** *user*:
  - seasons: autumn tints and bare winter trees need a vegetation material key of their own;
  - the room panel's weather line;
  - removing, or showing, the `WeatherState.on_element()` stub's `weather_line` and
    `weather_lines`.
- **GroundCover never reaches the world-surface land** (`world_terrain.gdshader`). Snow, frost, ice
  and wet are laid on the rooms' floors (`terrain.gdshader`'s `cover`) and on props and roofs, but
  the land between and around the rooms reads no cover, so a snowed or rain-soaked room stands in
  dry, green land.
- **Minor:**
  - the proposed `fog` uniform for `MapHorizon` does not exist;
  - MMapper's weekday disagrees with MUME's help, though nothing depends on it;
  - the `SkyModel` values were tuned only through llvmpipe.
- Its live questions are in L.

## L. Live-session checklist

- **L.0 Capture mode** (2026-10-01; CHANGELOG): `docs/capture-wishlist.md` is the list of MUME's lines still to see,
  with what to do to bring each about; Game › Capture writes them down while playing (`user://captures/live/`), and
  `tools/capture_review.py` turns the captures into proposed patterns. Open: a first live session with it on; lines
  no parser matched (MMapper's to log); a "wanted here" hint in the room panel; turning each capture into an MMapper
  package and its entry to "confirmed".

*live*. Everything so far was fed by unit frames and by logs that end in 2012. One session with an
MMapper frontend log (GMCP on), using one new and one old character, settles most of this.

**Rooms and the map**

- `Room.Info`'s shape (`id` a number) and its order: before the room text and before MMapper's
  position? `Room.Chars.Set` before the prompt? Is it sent again on a repeated `look`?
- `Room.Info` when blind, in magical darkness, in fog, or in an unlit room at night: no id? a null
  name? exits with ids? MMapper assumes there is no id (`room.cpp:106`).
- Are hidden exits listed only once found, and flagged `hidden`? What is the wording of a
  successful `search <dir>`? It is in none of 1,822 logs.
- Does an exit behind a closed door carry its destination id? Does MUME send `closed` plus the name
  for a shut door that is not secret?
- `Room.UpdateExits`' shape: single-letter keys? the whole exit restated? `false` for removed? Does
  it apply to the last `Room.Info`'s room?
- Room.Known: does it persist across logins, rent and death? How long is a veteran's list? Do
  `scout` or `look <dir>` add to it or send a Room.Info? What is `look <dir>`'s wording?
- MMapper never makes up a `Room.Info` of its own; this rests on a grep.

**The character**

- StatusVars `race` and `subrace` words for characters other than trolls; only
  `{"race":"Troll","subrace":"Cave Troll"}` is known. What does `subclass` hold? Does a Beorning's
  bear form change them? How are subraces chosen today?
- Where does a new evil character first stand? Where do prayers land?

  | Pray to | Candidate rooms |
  | --- | --- |
  | Grey Havens | 17219 or 1607 |
  | Shire | 2432 |
  | Blue Mountains | 74 |
  | Anduin Vale | 104493 or 9191 |
  | Tower Hills | 1594 |

  Also: does a Black Númenórean land at Tharbad or at random? Are Goblin Town, Zaugurz Outpost and
  the Troll Warrens landing rooms?
- `Char.Vitals`: does it carry every field or only changes? Does it send `ride`, `bashed` and
  `waiting`, and when do they flip? What does `position` say while bashed? The 4 s and 2.5 s holds
  assume sitting. Does it flip to fighting on engagement?

**Fights**

- Readings to confirm:
  - "Your head stops stinging." ends the player's bash (624 of 723 cases);
  - "You stand up." gets the player up;
  - "You are stunned..." and a `condition` event lay the figure down;
  - a dodged bash floors the basher ("you topple over").
- Cast messages: broken and refused casts, "Impossible! You can't concentrate enough.". The
  player's own cast is taken as `done` at the first prompt after it, which would also fire after
  "You mispronounced...".
- Markup and keywords:
  - how MUME nests `<hit>`, `<damage>` and the participant tags;
  - the vocabulary of `Room.Chars.flags`, and how a bashed mob is reported;
  - whole-word or prefix keywords (`2.orc`, `examine 1.rat`, `look ur`);
  - where a newcomer joins the room order, and how long a knockdown lasts.
- Rider and mount in Room.Chars:
  - `riding` or `driving`, on which half, as an id or a name?
  - does the player's own mount name "you"?
  - when both halves carry `riding`, the first in MUME's order is taken as the rider.
- On the player's own death, the relocation to the death hall restores the pose from Vitals, with a
  30 s fallback.

**Items and containers**

- `wear X finger` is inferred and never appears in the logs. Also check `wear X neck|wrist|belt`,
  today's wear labels, and `worn about waist`.
- Container numbering (are worn containers counted before carried ones?) and `look in 2.pouch`.
  Keyword guesses: "sable", "skin", "set". `used as light` appears only in 2005 test-server logs,
  and a drop there sends `hold X`.
- Object markup:
  - Does MUME still wrap room lines in `<object>`? A top-level `<object>` may be an inventory line.
  - Are stacked objects written `[ 3] ...` or `... [3]`?
  - Does Room.Chars `desc` equal the room line exactly?
- Lock readings: "You manage to enable the lock." means locked, "You seem to be unable to pick this
  lock." pickproof. Item readings: "You can't carry that.", "You are not holding that item.",
  "(invisible)".
- Room.Contents shapes as specified; the Character field with real StatusVars; blank lines and
  prompts as MMapper's parser sees them (no MumeXmlParser was ever fed real XML).

**Notables**

- Their `Room.Chars` names, and whether "(glowing)" comes in `flags` or at the end of `desc`.
- 17 entries are unverified: Gandalf, Saruman, Radagast, Goldberry, Beorn and his bear, the Balrog,
  the Nazgûl, the Mouth of Sauron, Treebeard, Leaflock, huorns, Shelob, great spiders, great eagles,
  Gwaihir, Landroval.

**Weather**

- Is `weather` `" "` outdoors and null indoors? Does `*` still appear at night? Do `Event.Sun`,
  `Moon` and `Darkness` reach players indoors, and how often?
- Dense fog in `Room.Info` and `Room.Chars`, and in XML mode.
- Is the snow line inside `<terrain>`? Where do the frost and ice lines sit? Does a snowstorm's
  prompt show `"` or `*`?
- The darkness spell's line; how the weather maps look, and how big a cell is.

## V. Screen checks

*screen*; ask first. These were seen only off-screen through llvmpipe, or not at all:

- **The world:**
  - the palette and the horizon (Fornost, Ered Luin, mist);
  - ceilings, lids and the rock backdrop;
  - doors and their leaves, including first person through a doorway;
  - ways up and down and the stairwells; the shared stairwells' "beside" and "turned" layouts and their rail (the
    walker may clip the first steps at a "turned" well);
  - variance and the road grain's shimmer while walking;
  - raised rooms and their rock faces;
  - local-space models, icons and miniatures.
  - the night of 2026-09-30 ("Bridge height and corner element"), each by the room the user named: the
    Hastily Built Bridge deck at its banks (7619), the Angmar barrow mound (7589), no stair head at 7642,
    the Small Hut's walls and rock plinth (7730), the Barracks' ways up and down (7872) and 8238, the Hidden
    Valley under Sharp Bend (8348 under 8299).
  - the 18 spaces entered by a way up or down whose display or scale changed when `seat_vertical()` was wired
    (TODO 0.3, 2026-09-30): the list with off-screen captures before and after is
    `docs/vertical-seat-review-18.md`.
- **Landed on 2026-09-30 and 2026-10-01, seen only off screen (xvfb) or not at all:** Forward+ itself, and Mobile's
  look; the start-up splash and the compact loading panel; how the 30 fps cap feels; the travel zoom within an
  instance and under rock; the bands (FIX.20); rooms up a tree (2.15); the maze's mist (3.2); the new props (3.10);
  the rocks' tones and the roofs with snow (4.3, 4.4); the ceilings' partitions, rib and haunch (5.6); the plinth
  (5.12); the bridges by their words, their abutments and the river in its trough; hills as ground, smooth shores
  and pools; the reload of the overlay without a blink (architecture 1.8b); the player's and the group's frames,
  the cast ring and the bottom band (8.1, 8.3, 11.7); the character sheet, the account screen and the shop, guild,
  inn and trophies windows (10.4, 11.9, 10.1, 10.2, 10.6, 10.10); weapons in hand, bows, two-handers and the
  combat looks (8.12); the demo studio (7.14).
- **Light:** underground light, lamps, the night lantern, shadows at a low sun.
- **The screen:**
  - the minimap's wall, door and one-way strokes at the 140 px minimum, over the world;
  - the room id label, the HUD layout, the player's frame and the spirit look;
  - the hook UI, sign emblems and banners;
  - the profile screen's "Kept as X." hint;
  - the camera's easing, bodies arriving over several frames, and the tooltip hiding while the
    camera moves.
- **Chests:** the ring over grass, stone and snow; the padlock's size and place; the tints; an open
  chest swapped onto a matched prop; the bag and backpack.
- **Inventory:** the race silhouettes and their slots, the tooltip card, the drag preview and
  highlight, the status line.
- **Bodies:**
  - women sitting and lying; the profile preview; the Wizard's hat; the chin tuck;
  - a dead body given a new body;
  - silhouettes and tints; the eagle's and cat's facing, and the eagle's hover; sizes against a
    man;
  - the Witch-king's near-black tint, and the Balrog's glow.
- **Combat (FIX.16, 75126d5, 2026-09-30; off-screen captures in
  `/home/aza/mume/handover-files/leftovers-2026-09-30/fix16/`):**
  - mounted fights: riders fight from the saddle (`saddle_lock.gd`), their hips moving with the horse;
  - the camera's jolt when a bash lands on the player, and on the player's death;
  - the new spells in the combat spell list, call lightning and black breath, as their casts and hits read in a
    real fight;
  - combat, animation, skin-binding and weapons smokes pass headless; not yet seen on screen or live against MUME.

## U. Decisions waiting for the user

- **The Redhorn Pass and the Great Gates** (MAPEDIT.8 to 11, 13; pictures captures-2026-10-08/mountains/mapedit*):
  (1) *The Great Gates seen from below.* It stands in the world over the Threshold now, but a storey over the body's
  is not drawn (FIX.114). Options: (a) draw the room over a way up from the rooms BESIDE that way's room (from the
  dale, 16292: the gate over the stair), not from under it; (b) draw it always, its floor cut open over the body;
  (c) a gate model on the cliff over the Threshold (a prop), the room itself drawn only when stood in.
  (2) *West of Mountain Trail (15279)* its words have "rock walls rising high to the west and north", and the cell
  west of it is the fall "Bottom of a Crevice" (15252), which 15251's fall rolls DOWN into. Raise the land there as
  a wall (the trail's words), or sink it as a crevice (the fall's)? It decides the bake's entry (MAPEDIT.8 b).
  (3) *The serpentine wants a bake* (MAPEDIT.8: five more drops, a new `walls` list, one order): bake the Redhorn
  alone now, or with the next bake when the layout is final?
- **Roofs and town edges, from the walls pass of 2026-10-08** (counts headless; pictures in
  /home/aza/mume/captures-2026-10-08/walls/):
  - *Roofed rooms with no roof drawn* [FIX.50, FIX.41]: 221 of the towns' 740 roofed rooms are walled and open on top
    by rule: 118 in buildings of more than eight rooms (the Last Homely House 43, the Black Square's fortress 46,
    Tharbad's guilds 20, Fornost's Long Hallway 9), 103 in houses with no door onto a street (rooms behind rooms, in
    instances). Options: (a) leave them, as a keep is walked through from inside; (b) roof every group whatever its
    size when seen from outside, the roof coming off when the character is in it; (c) roof only the 103 small ones.
  - *The piece on a town's outer edge* [FIX.57]: every side with no way out is closed with the town's own wall kit
    today, which reads as a town wall. You chose "by the town's words": should the towns that name no wall (Hobbiton,
    the villages, Rivendell) get a fence or a low wall there instead, and Bree its hedge? Say which towns to start
    with; nothing was built on a guess.
  - *Lids fading close in* [FIX.75]: below zoom 60 the roofs of the houses round the character fade out, so a cell
    shared by two small rooms shows one half roofed and one open. Keep, or fade only the house the character is in?

- **The chasm of Unqalome as it is drawn now** (FEAT.16; pictures: captures-2026-10-08/mountains/, `-before` and
  `-after` by view): (1) *Stone or rock overhead:* answered 2026-10-08 ("Sounds good, if descriptions back it up"), done:
  natural rock on the trail's 26 rooms.
  (2) *The void wider?* From the rim the floor is seen only as a strip, since the void is one cell wide and the
  faces lean into it. Options: (a) leave it (the turns below are seen, the floor is "far below"); (b) steeper faces
  over a fall in such a space (a rule: no talus and less reach where the lower side is a fall); (c) the layout's
  void two cells wide (rooms stretched: you refused stretched rooms in the first design).
  (3) *From the Top* (60190) the slot south of it has nothing under it, by the design: dark below the face. Should
  a turn of the trail lie under it (the layout), or is the dark right there?
- **The White Ship's decks (FIX.77, FIX.74; 2026-10-08, pictures /home/aza/mume/captures-2026-10-08/havens/FIX77-1708-wide-after.png,
  FIX77-1814-after.png):**
  - Both answered 2026-10-08 and done on branch havens (ship docked north-south at the Grey Havens, east-west at Avallone; nothing of Avallone shown from the deck, `outside: none`); history in docs/history/todo-done-2026-10.md.
- **The landings of 2026-10-07/08** (docs/handover-2026-10-08/desktop.md, "Waiting for the user"; nobody has seen
  any of it drawn):
  - *The looks:* the chasm of Unqalome (`mgoto 60190`, then down) [FEAT.16]; the redone mountain path (`mgoto
    mume:2903819`) [B.6]; the hobbit homes outside the Shire (117659 in Bree, 118124 in Archet) [A.15]; the temple
    east of the Last Bridge (5705, 5706), the climb 7649 - 7645, the Warm Cave at 7630 [MAPEDIT.16]; the way pieces
    at the orc mine (`mgoto mume:586765`) and the catacombs (`mgoto mume:5928717`) [FEAT.12]; the camera on the
    Redhorn (15259, 15261) and zoomed out in a town [MAPEDIT.12, FIX.80]; the deathtrap's post [FEAT.11].
  - *The map-editing block's seven questions* (docs/tasks/mapedit-block-2026-10-07/TASK.md, at its end, in full)
    [MAPEDIT.16]. Five on the Bruinen move (item 6): (1) which rooms are the block: every room of columns 400 to 406
    from row -62 north to -57 plus everything west of 7531 north of the river, or only the trail and river rooms
    named; (2) its north edge: do 7730, 7731, the woods 7732 / 7733 and the branch 7604 - 7606 move with it; (3)
    7516 and 7515 both in one cell, half a cell each; (4) is "the river to the east" the tributary 119470 / 7693 /
    7694, so that 7625 - 7627 stand in row -58 and the way north to 7628 is a made road three or four cells long;
    (5) now on the old land, or after a bake. And: (6) item 1's "Outside 2 entrances should be the same type":
    which two, and which type (today: the castle model at the temple, a cave's mouth at 5706, a small hut at
    103154's iron door and at the gate 5567); (7) item 2: one big dark tower for all four places drawn as a dark
    tower, or only for the two with a 3 x 3 footprint.
  - *Done unasked in the block, to confirm or undo:* 103154's iron-door hut moved into the cell 5704 left
    [MAPEDIT.16]; and whether the door-only rock caps that are huts, a cottage, a mill or a tree by name get a sky
    or a hand entry each [FIX.89].
  - *The way kit:* keep the cleft for a full storey, use it for half a storey, or drop it (a figure squeezes
    through; the adviser would drop it); redo the throne (a hole in its seat) and the scree slope, or take community
    models [FEAT.12].
  - *Meshy:* the bigger dark tower is made (21 of the 150 credits): look at the Barracks from 7727 and say whether
    the dark keep stays, and whether its 40 units of height are right [MAPEDIT.16 item 2]. The dwarven open archway
    was not generated, since `dwarven/gate` is already an open archway carved on both faces; **when should a dwarven
    way hang no leaf?** Options: (a) as now, every door a stone leaf that swings with the door's state; (b) a way
    with a nameless door hangs none and stands as the open archway; (c) only the ways MUME gives no door at all take
    the kit's archway instead of the dungeon kit's dark arch, which is MAPEDIT.15's proposed fix [A.15, MAPEDIT.15].
  - *Tests:* `reach_preload_smoke`'s threshold of 90 %: take the last 3-4 ms a room off the soil skirt, or lower it
    [T.18]; a nightly full run on the desktop, yes or no [T.17b].
  - *The camera and the click:* should a click read the land as drawn now rather than as of the last walk [FIX.92];
    after seeing the keep-out, is a fade of the land beside the line still wanted [FIX.80].
  - *The machine:* MMapper (../MMapper, db/frontend-protocol-impl) is one upstream commit behind (6a0ae0ec, a
    weather particle assertion), not merged: the user's call [docs/handover-2026-10-08/desktop.md]. (The tidy-up is done, on the user's word of
    2026-10-08: origin holds main, `frame-cost` and `tree-lite` only, every retired branch has an `archive/` tag,
    .git/claims is empty and .claude/worktrees is 4 GB.)

Answering these unblocks the items in brackets. Decided on 2026-09-30 and 2026-10-01, and so no longer here: the
modes from GMCP only, plain "Climb", the transcript and command line hidden offline, hit on F1 and flee on keypad
0, the accounts read from the old recordings, the footprint blend, FIX.20's low mark on steep sides, Mobile on
integrated GPUs, the travel zoom, the trapdoor (only the door state moves it), and D1 to D5 of the architecture
plan.

- **The outdoor doors**: decided 2026-10-03, "After all looks": they land together once the rock, fence and ground
  families are done. **Landed 2026-10-07** (branch outdoor-doors, brought up to main; docs/outdoor-doors.md): growth, rock,
  ground and built-in-the-country (a fence and a field gate), in the open country only; a town's door (CITY or INDOORS
  either side) keeps what its name gives it and its wall (FIX.65), and where a room wears a wall kit a built door and a
  nameless way are the kit's doorway (the user, 2026-10-07: stone-built, not a hedge; four ways on adra.xml). **No model is
  missing for the dwarven kits** (corrected 2026-10-08, when the archway was to be generated and was looked at first):
  `dwarven/gate` is itself an open archway carved on both faces, its clear opening 1.44 wide and 2.75 high, and a
  dwarven way stands shut only because the kit hangs its stone leaf in it (`leaf: "stone"`; `gate_open` is read only
  for a kit with no leaf, map_room_view.gd "standing_open"). What is open is a rule, when a dwarven way hangs no
  leaf: the question and its options are above, under "Meshy" (entry 15 of docs/meshy-generation-list.md). Left, from the doc's "Files and landings":
  - item 2: fill `view.door_families` from `door_look()` in room_sides.gd and map_room_view.gd, drop
    `RoomDoors.made_of()`'s reach into `view._catalogue`, and cache `door_look()` per edge on the layout;
  - item 5: hand entries (`door_looks`) and a readings layer, which is Y.6;
  - item 6: the leaves of the open-to-roofed and open-to-underground doors.
  Unverified: never seen in play or animated; the palisade never captured; the boulder's arc carries it about 2 into
  the room, where the character walks through it; a fence runs the whole side, corner to corner, and meets whatever
  stands at the corners.
- **The architecture and the machines:**
  - D6, `adopt_overlay` onto the pipeline or left as it is [R.1];
  - the Loading phase about 0.7 s longer since level 0's steps 6 and 7 (the ground stage and the level-0 table on
    the loader thread), the price of the shorter first frames [`docs/handover.md`] (check: whether it is still a
    choice after architecture 1.11 took 0.5 s of the load back);
  - iGPU round 3 on the laptop, and the Radeon run on the Arch box [P.8, P.10];
  - moving `docs/geometry-review.md` to `docs/history/` [1.19].
- **The screen and keys:** mood badges and fight keys [8.5, 8.7]; key habits and V [9.1]; the keypad's compass in
  first person [7.2]; hidden counters [9.4]; exit-jump lines on the minimap [9.5]; the HUD beyond "ugly first" and
  a proper design [11.7, 10.4, 8.10]; Ctrl held to look around in first person [9.11]; the menu bar as a whole
  [9.12].
- **Explorer mode and MMapper:**
  - explorer mode's Q8, Q9, Q12 and Q13 [11.1];
  - the relocation flag [6.2];
  - a `chown` of the four MMapper files owned by root [6.2];
  - examine replies moved into MMapper [6.4];
  - an `info`/`whois` parser, or the profile's choice [6.1];
  - `belt` or `waist` [6.3];
  - the collector: `look in` open containers in the room, and examine other players' visible gear [6.7];
  - the XP table: one for every character, or per race or class [FIX.14];
  - a current sample of the account menu, and whether "rented"/"quit" show the character select [11.9].
- **Profiles and bodies:** what to do when the session disagrees with the profile [9.3]; the race
  tint on the player [7.7]; the demo studio on screen and the smobs' proposed looks [7.14]; the combat looks in
  motion [8.12].
- **The map:**
  - rooms moved under rock, and the sealed pockets [2.9];
  - an example of the levitating wall [5.6];
  - how bright torches should be [3.9];
  - old hand-placed ways [3.4];
  - the rock run over hilltops [4.1];
  - `survey_curated.json` [3.10];
  - the bands, and how dense the hedges and boulders stand on hillsides [FIX.20];
  - the land's mask at quarter cells [1.15];
  - Emyn-nu-Fuin's caves, one instance or many, and Angmar [1.18];
  - the EmacEArt hut roofs [4.4].
- **The evening's list:** grim and dark against readable [5.10, 5.11]; Esc in the command line [9.11]; what the
  filtered tab leaves out [10.8]; where descriptions are cut out [9.10]; client against character
  profiles [9.8]; which map variety first [4.11].
- **Looks and speed:** dark sight [5.4]; the sun's shadow under rock when zoomed out [5.5]; the
  horizon's decisions [5.7]; the radius while running [P.7].
- **Assets:** packs to fetch or buy, Puglin, the Witch, Traveller_Female, Blender, the heightmap
  licences, out-of-owner edits [A.1-A.3]; the player character models' variants, Shaman and base bodies [A.14].
- **The weather session:** the seasons' material key, the weather line, the old `weather_line`
  stub [W].
- **The zones (FEAT.6):** where hover and click work, a zone with no painting, what counts as found, the descriptions
  all at once or zone by zone [FEAT.6].
- **Other:** decoding garbled spell words [10.3]; PK marks on the minimap [11.4]; the group
  spot [12.1].
- **Gameplay from the logs:** which map players are pointed to [G.1]; mume3d's own list of deadly
  places or map flags [G.5]; which helpers may send commands under MUME's rules [G.13].

## Other sessions

**Today (2026-10-08):** the work is on the user's Arch desktop, where the session "coordinator" lands and runs the
verifier and hands blocks to workers on their own branches; `docs/handover-2026-10-08/desktop.md` is the state
(`laptop-to-desktop.md` beside it is what the laptop handed over). The sessions `docs/handover.md` lists in its table
are those of early October and no longer run. On the laptop only, never pushed: a branch `warm-up` (P.14) and
previews-2026-10-05/elven-walls.patch (FEAT.3).

The sessions of early October, what each owned and what it waited on, are in `docs/handover.md`; the night of
2026-09-29/30 left one summary per session, now in `docs/history/2026-09-30/` (`summary-*.md`, with the user's
answers beside them; the map study's `summary-major-map-study-and-layout.md` and `answers-mapstudy.md` are still at
the root, for Z). Check the running ones before working in their area. Earlier sessions of the first machine (the weather session, "Porting Mume3D to Windows/Mac", the
geometry and MMapper sessions of 2026-09-25) are listed below.

### Sessions of the first machine (/home/db/mume, as of 2026-09-25)

Their own open items were not collected, to save tokens. Check them before working in their area,
and coordinate with the running ones.

- **Running on 2026-09-25:** "Room minimization and coordinate tools" and "MUME map elevation and
  Tolkien overlay". They overlap sections 1 and 2 and the raised rooms and local spaces already
  built. The geometry editor design (docs/geometry-editor.md, 2c2f7b0) and the untracked
  world-surface files (2.12) are probably theirs. Coordinate before editing `map_layout.gd`,
  `map_elevation.gd`, `space_rules.gd` or the room panel.
- **"Porting Mume3D to Windows/Mac":** assets in git, the town pack's installer, export presets
  (11.6, A.4).
- **"Weather system for mume3d":** see W and docs/weather.md.
- **Earlier sessions:**
  - in mume3d: "Mume3D code review and UI adjustments", "mume3d performance optimization study",
    "Combat implementation for mume3d", "Powwow PK configuration study", "Game UI layout redesign",
    "Overlay and coordinates editor", "Indoor/outdoor building rendering in cities", and "Key
    binding availability" (archived);
  - around MMapper: "Arda.xml room rendering definitions", "Godot hotkeys and text entry
    interference", "Prop placement automation from map data", "Mmapper frontend protocol design",
    "Mume3d renderer setup requirements", "mmapper live map reshaping setup" (see
    `docs/history/mmapper-live-map-reshaping-spec.md`; abandoned), and "Godot 3D renderer integration for
    mmapper".

## Z. Parked

Items the user has put aside; they wait here, unchanged, until the user takes them up again.

- **Turn on the land-aware elevation fixes** (F H · C S) *user, 2026-09-30; after the user's map rework*. The fix for the
  29 rooms raised more than 7 and the 5 contradicted up/down pairs is in main behind
  `MapElevation.land_aware_fixes` (`src/world/map_elevation.gd`), off: the user reworks that area's map after
  the refactorings. Turn it on after that rework, together with a land pass lifting the cells under MUME's
  summits (the heightmap draws them in hollows, the root cause). On adra.xml, off/on: raised 773/793, raised
  more than 7 over their land 29/49, contradicted 5/0, wrong-way ways in groups left flat 34/0, pillars 1/1
  (Lofty Peak 119342); on, the chain 8668-8670 stands as a block with a face about 10 high on its low side.
  Details in the CHANGELOG entry "TODO 0.4" (section 0, "finish first", is otherwise done and gone).

- **Major map study** (fluid map, no connection lines) *user asked, 2026-09-30 01:10*: study every
  instance, jump and connection line and every room not where its coordinates put it; miniaturize
  pieces properly, put up/down and shifted rooms back, use Z for big pieces and overlaps as bridges
  do; backup and before/after captures; leave the random links (Old Forest, Blue Mountain mines,
  "west of lord") alone. Not started. **To restart it:** `docs/tasks/map-study/RUNNER.md`, the work order v2
  (a resumable runner with `preflight.sh`, `SKILL.md` and `settings-allowlist.json` beside it; its "Starting it"
  lists what the user does once). It supersedes the one-off scheduled-task brief
  `/home/aza/.claude/scheduled-tasks/major-map-study-2026-09-30/SKILL.md` for how to run; the handover with the baseline, known problems and open questions 1-7 is
  `summary-major-map-study-and-layout.md`, the user's answers so far `answers-mapstudy.md`.
  Parked by the user, 2026-09-30: it waits until the refactoring after the code review is done;
  then retake the before baseline from main.
- **7.12 Bodies built in Blender** (F H · U H · I H · C L) *user asked, 2026-09-29*: the plan in
  docs/models-pipeline.md, ranked there. In short: `tools/blender/` (a proof exists) grows into
  `build_bodies.py` reading `data/bodies.json` and emitting one GLB per race, sex and outfit on the
  UAL rig from the CC0 Quaternius Universal Base Characters and Modular Outfits (both itch-only,
  to fetch by hand into `../assets/downloads/fetched-2026-09-29/`); a direct-rig path in
  `RetargetedBody` for bodies already on the library's rig; a stylising pass (decimate, flat,
  palette); proportion presets by bone scaling (hobbit, dwarf, troll, uruk, balrog); the MPFB rig
  entry (`["head", MPFB_BONES, true, [], true]`, see the doc); the free Standout 7 tiers fetched by
  hand; Meshy only as a last resort for a balrog or dragon, through the same pass.
  Parked by the user, 2026-09-29: the Blender work was a proof of concept; keep it for later, not now.
- **9.7 Aliases, variables and key bindings** (F M · U M · I H · C L) *user asked, 2026-09-29*.
  Prepared 2026-10-01: `KeyMap` is laid in layers (client, class, character; docs/menu-and-keys.md §6), each a
  JSON file edited by hand with bindings and own commands (`$target`, `$door`), seeded from the user's powwow
  files. Open: the editor itself (bind by pressing, swap or cancel on a conflict, export a seed to edit, import of
  `#bind` lines); aliases and variables (`$spellcasting`, remembered targets); a notice when a shipped seed changed
  under a player's copy; views as contexts.
  Client support as powwow has it: aliases, variables and user-editable key bindings, kept per
  profile. 9.1 is about the default keys; this is the player's own. docs/powwow-ideas.md has the
  models.
  Parked by the user, 2026-09-29: it waits (kept parked 2026-10-10).
  - Decided 2026-10-10: no powwow or Mudlet embedded. Triggers react to MMapper's events; a text-pattern trigger is
    only the fallback, and each one is a candidate for a new MMapper package. Keys, menu clicks (9.9) and slots
    name the same actions, which ActionModel checks before sending.
  - The command language is our own, in GDScript, no parser taken from elsewhere: aliases with `$1`/`$*`,
    variables, `;` between commands, a few `#` built-ins (`#print`, `#var`); a tokenizer and expander only.
  - Import, Mudlet first (the user, 2026-10-10: most players use Mudlet now): a profile's XML (`current/*.xml`, or
    the XML inside an `.mpackage`/`.zip`), its AliasPackage (regex pattern and command) and KeyPackage (Qt key code
    and modifiers, command). An alias or key whose body is a plain command or a simple `send("...")` with
    `matches[n]` converts; one with other Lua is listed as not imported, with its text. Triggers and scripts are
    listed only. powwow's `#alias`, `#bind`, `#var` second; `#action` lines listed for review.
- **9.7b An important-log filter** (F M · U M · I M · C L) *user asked, 2026-10-10*. A log view that keeps
  only the lines that matter, beside the full terminal. Built on MMapper's packages where they exist (tells, says,
  narrates, group, combat ends, deaths, levels, refusals), text-pattern rules only as the fallback.
  - **Decided, the user 2026-10-10:** "The filtering has to happen in mmapper and then there needs to be an extra
    channel with important messages." MMapper classifies every line it passes on and sends the important ones on
    their own package (one channel, each message with its category and priority); the client's "Log" shows only that
    channel. The user's first list, in order: communication (tells first; group tells straight on screen, centre-lower,
    the mockup's speech spot, "they are most important"; then emotes, narrates, yells, sings); sunrise and sunset
    ("crucial for fights"); someone giving you something; someone blocking your movement; a door blocked, locked or
    destroyed. Candidates from the coordinator, to confirm from the logs: deaths, being attacked first, fleeing, bashed,
    disarmed, light going out, drowning, falling, poison/bleeding starting, blind, charm, group join/leave/follow,
    mount bolting, help yells and assists, reboot/quit/disconnect warnings, levels.
  - **The logs, the user's idea:** use the Claude API budget (USD 190) to classify the message templates of
    info/logs (940 MB) and mume-logs/elvenrunes (2,054 files): a local survey first reduces them to counted
    templates (tools/research/log_templates.py, storage/logs-survey/), then a Batch API run classifies them by
    category and priority, with its cost put to the user first. The result is a reviewed pattern table MMapper uses.
  - **Beyond a list (the user: "I do not remember all possible circumstances. We probably need some fancy logic. Like if
    there is a That REALLY HURT message"; and "Being hit by a boulder in moria"):** MMapper also marks lines important
    from the game's state, not only from known templates: (1) the lines before a sharp HP drop between two prompts;
    (2) the damage ladder's top words, whoever deals them; (3) lines about you or your group ranked above strangers;
    (4) a never-seen line during a fight, near an HP drop or in a dangerous place; (5) context (fighting, sun for
    trolls). The survey measures (1) and (2) from the logs' prompts (storage/logs-survey/hp_drops.tsv,
    damage_ladder.tsv).
  - **The classification run (2026-10-10, the user's API credit, hard stop USD 130):** the local survey reduced 2,007
    log files (7.9M lines) to 468,647 counted templates with real contexts (storage/logs-survey/). The user: "I want
    the reader to actually grasp what is happening and the context, to understand which messages are important and
    when." So pass 0 has Sonnet read ~2,000 whole stretches of play (250-400 lines, eventful and quiet), narrate them
    and name what a player must not miss and why; a synthesis writes the situation guide (situation types, what
    matters in each, run-time rules: state + message -> priority). Then Haiku classifies every template against that
    guide, and Sonnet re-reads the important and unsure ones. Output: classified.tsv, situation-guide.md, the rules.
  - **The sun by race (the user, 2026-10-10):** "sunrise is important for orcs but deadly for trolls - they just
    literally turn to stone and drop to level 1. For 'good' races this is then also important, while the dark races
    get stronger." The channel's priority for day and night messages (and the warnings before them) depends on the
    player's race; for a troll outdoors (no NO_SUNDEATH) sunrise is critical.
  - **The classification, done 2026-10-10** (USD 108.84 of the API credit, from the API's usage numbers: pass 0 1,800
    windows of play read by Sonnet 16.28, synthesis 0.18, Haiku on all 468,647 templates 47.27 + 3.90 retries, Sonnet
    re-reading 163,429 important or unsure 41.21). Outputs in storage/logs-survey/: situation-guide.md (14 situation
    types: fight, dangerous travel, PK ambush, group fight, travel, mount, grouping, resting, idle chat, sun change,
    trap room, drowning/swimming, quest NPC, shop), situation-rules.json (136 run-time rules: state + message ->
    priority, the sun by race among them), classified.tsv (per template: category, priority 0-4, about whom, when,
    confidence), classified-summary.md (the top 100 rare-but-critical lines: collapsing recesses, the boulder from
    above, the waterfall fall, "Your lungs burn...", rubble, "The sun burns you! You slowly turn into stone.", ==
    DYING ==, an exit blurred by a spell...). Priority 4: 7,715 templates; 3: 19,550. Scripts: tools/research/log_*.
    Quality (the agent's sample): about 15 % of priority-4 lines wrong, mostly prompt fragments and typed command
    echoes; about 5 % of priority-0 doubtful ("<N> has arrived from below" in a fight). So MMapper strips prompts and
    command echoes before it classifies. ~1,600 templates have no answer; 51,180 where Haiku and Sonnet disagree
    (Sonnet more conservative; conflicts.json).
  - **Next:** MMapper's important-messages channel built from situation-rules.json and classified.tsv (a reviewed table
    of the priority >= 3 templates as patterns, the run-time rules on MMapper's state), plus the client's Log on it.
    Not started; owner to be named (the "mmappers core library extraction" session works in MMapper).
  - Found on the way: tools/claude_batch.py prices dated model ids (claude-haiku-4-5-20251001) as Opus, so its printed
    dollars were wrong; the usage numbers are right.
  - **Held for the user's review (2026-10-10):** "let me review the messages before building the parser." The MMapper
    build (the "mmappers core library extraction" session, after its extraction work) waits for that review.
    The review page: https://claude.ai/artifact/CndxkM1ZjhmhzSEdt438SY (private; the 27,265 priority 3-4 templates by
    category, the situation guide; the user's marks keep/raise/lower/noise and notes are saved in its `marks` collection,
    which the coordinator reads back for MMapper's table). Superseded by the folded list below: the page holds
    the earlier 27,265 templates.
  - **Decided, the user 2026-10-10:** one Log place, where the transcript was, showing only the important stream;
    Ctrl+T opens a big transcript window with every line from the game. MMapper keeps sending all lines and sends the
    important ones in parallel on their own package. The rules are a JSON data file in MMapper with default settings;
    an editor maybe later.
  - **The review list, 2026-10-10:** the user found the first templates were all communication, so the 27,265
    priority 3-4 templates were folded into 11 rules MMapper applies from its own parsing (communication by MMapper's
    XML, blows at you and at others by CombatLines, deaths, dying, casts, arrivals, orders, fleeing; prompt fragments
    and powwow highlight markup dropped). Left: 5,422 patterns merged over names (1,770 at priority 4) in
    storage/logs-survey/review/remaining-merged.tsv (README.md there, fam.py made it). The user reviews that list
    before MMapper's channel is built; branches important-log (mume3d) and db/important-log (MMapper) are cut.
  - **The user's first pass over that list, 2026-10-10** (verdicts kept as the guide in
    storage/logs-survey/review/classify/guide.md): every line gets a class (must have, may be, do not show, duplicate,
    specific line, client specific) and a route (Log only, also on screen centre-lower with the group tells, combat
    animations or messages, the effects panel, room info, an animation). Buffs wearing off go to an effects panel;
    most "attacked" lines and spells to combat; movement blocks, failed escapes, "That really HURT!", blindness and
    numbness also on screen (3-4 lines there); "is lying here" is room info; place, door and teammate variants are
    specific lines; many logged lines are players' client substitutions (`== PANIC ==`, `=B=A=S=H=E=S=`), not MUME.
    Merged again to 4,448 groups and classed by four agents on that guide (must 254, may be 383, do not show 425,
    duplicate 2,045, specific 232, client 1,109); the user fine-tunes them on the "MUME Message Triage" artifact
    (https://claude.ai/artifact/FpY5apGWGesDZZ3vKa9Szd, choices saved in its `verdicts` store). The build waits for it.
  - **Replaced by a smart filter (the user, 2026-10-10):** the per-line triage "feels rather useless": a list will
    always miss messages. Instead every line gets a priority 0-10, and unknown lines are never lost:
    - 0 blocked: what we know goes elsewhere: room info, the prompt, basic combat (hit, dodge, parry, miss), shop,
      guild, info, stat and score output, plain replies to own commands ("Ok." and the like), other dialogs'
      lines, the triage's "do not show" list;
    - 10 group tells; 8 narrates, yells; 6 sings, says; 4 damage, doors, group, important things happening to you or
      groupies; 3 other known important lines;
    - 2 every line we do not know (lands in the Log); 1 known lines that are not useful.
    Some known lines go only to the main screen area. The user sets a line's priority with a click: on a message, add
    wildcards, pick the priority.
  - **Decided, the user 2026-10-10: MMapper applies, the client edits.** MMapper tags each line with what it knows
    (prompt, room info, combat blow, dialog capture, comms kind, about you or the group) and applies the rules from a
    JSON file in its config folder: shipped defaults plus the user's overrides. The client's editor sends a new rule
    to MMapper, which saves and applies it at once.

- **FEAT (readings): a tool-marked wall piece for rock cut by hand.** `masonry: hewn` (486 rooms since 2026-10-09) is drawn
  in the cave kit's natural wall piece set straight and a fifth flatter, so its moulded hollows repeat along a wall as a
  row of bottle shapes (captures-2026-10-08/readings/sheet-push1.jpg, the hewn row). Wanted: a flat face with pick
  marks in the place's rock, and a squarer one for dwarven galleries. No new lines are needed when it comes:
  MapRoomView reads `hewn` (MapOverlay.resolve()).
