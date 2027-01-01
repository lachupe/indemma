---
id: "FIX.800"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Tickets Verification"]
review: {"reviewer": "indemma-reviewer-1225", "model": "claude-sonnet-5-6", "day": "2026-12-25", "sha": "055d76d41f", "verdict": "land", "check": ["test_fact_owners.py", "test_world_bake.py"], "remaining": "branch covers part of steps 4 and 5 only; the umbrella ticket's other steps stay open; checks not run", "source": "storage/verify-queue/review-repaired-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
track: "Bugfixing"
---

# FIX.800 — One fact, one writer: a registry of what the player sees and who decides it, the architecture map, and the copies deleted

- size: steps A1-A4 and 1-3 about one to one and a half worker days, no bake; steps 4-10 2-3 worker days, small branches.
- owner: UI Fixes, after its current FIX.791 work (coordinator, 2026-12-02).
- analyst: Fable architecture audit, 2026-12-02: `<storage>/one-writer-1202/AUDIT.md` (F1-F14), the ticket text below is
  its TICKET.md, plus the architecture steps A1-A4 the user asked for.

The user (2026-12-02, verbatim): "I esp. did not like the conclusion, that we do the same things at multiple plaes and only
fix one when something breaks."
And on this ticket: "Do that, plus we need to align on architecture, i guess. The way things are built and where and what is
decided. Secured by instructions, ADRs and reviews."

## Architecture alignment (steps A1-A4, before step 1; the user reads A1 and A2)

A1. **The architecture map** (`docs/architecture/where-things-are-decided.md`, one page, plain words): the stages a room
    passes through (map and hand layer -> found/readings -> bake Python -> bake GDScript steps -> world files in the store ->
    the game), what each stage may decide and what it may only read, and for each visible thing (the registry's rows from
    step 2) the stage and file:function that decides it. Generated from facts.json where possible so it cannot drift.
A2. **One ADR "where a fact is decided"**: one writer per fact; the bake decides and ships a record, the game reads it (no
    re-seat, no runtime recompute, no "a bake before it" fallback once a record ships); Python never copies a GDScript rule
    without a declared mirror and a parity test; numbers have one home per language; a check reads the drawn result, never
    the writer's own number. It names how a new fact gets an owner (a registry row in the same branch).
A3. **Instructions**: AGENTS.md rule 1 points to the ADR and the registry and says it applies to NEW layers and features,
    not only fixes; the ticket template gains "Fact and owner"; the gate-and-hand-over skill makes the "Owner:" block
    (the fact, its owner, every other writer found and what happened to it) part of every PLEASE LAND (in use since
    2026-12-02); map-edits/place-assets/found-and-bake skills name the owners they touch.
A4. **Reviews**: handover_check (step 3) refuses mechanically; in addition the coordinator reads the Owner block of every
    branch that touches a registry row or adds one, and a branch that adds a new fact, a new bake stage or a new mirror
    gets one architecture review (Opus, Fable for long-reaching ones) against A1/A2 before it lands. The user asked for
    these reviews (2026-12-02), so they are not "review passes" in the AGENTS.md sense.

## Problem

One thing the player sees is decided or drawn by several code paths, and a fix reaches one. The root-cause run named it
for ways, walls, doors, models, heights (FIX.792-798). The audit finds the same shape in more places and, worse, in the
repairs themselves:

1. **Python copies of the game's rules, linked by a comment.** 15 pairs counted (AUDIT F2). Where a parity test exists
   (room keys, word lists) the sides move together. Where it does not, one side moved alone: entrance pieces 116 commits,
   envelopes 177, vertical ways 68, the city ring 33 against 67.
2. **Numbers copied.** A storey's 4.6 in 12 files, a cell's 16 in 31; a way's hole margin 0.5 / 0.3 / 0.1 on three surfaces.
3. **"Roofed or under rock" asked of the terrain name in 12 places** with different lists (one counts CITY, one UNDERWATER,
   one leaves out INDOORS), beside the owner SkyRule; "under rock" means three things in the game.
4. **Hand and reading files opened by path in 100 Python files**, each its own reader of the hand's word.
5. **81 census tools**, several with their own copy of the rule or number they measure (eye height 1.2 against 1.55).
6. **Old-world fallbacks**: the game keeps its old rule "for a bake before it", so a missing record draws something plausible.
7. **The repairs repeat it.** FIX.794 and FIX.795 both create `data/world/ways.json.gz` with different writers; FIX.792,
   795 and 796 each define "the surface under a point"; FIX.793 and FIX.794 each define a way's window on its side;
   FIX.795's branch in flight deletes the Python mirror and adds a smaller one (`bake/way_records.py` opening_on(),
   radius_toward(), HOLE_MARGIN).

## Why it was possible

- Rule 1 has been in AGENTS.md since 2026-10-30. Every mirror in the audit was created after it (2026-11-04 to 11-30), as
  a feature or a bake stage, six of them under a title saying "one owner" or "one rule". The rule was read as a rule for
  fixes; a new layer for a new case did not look like a second writer.
- The bake needs answers before the game runs and Python cannot call GDScript. The right way (a GDScript bake step ships a
  record) costs a Godot step and workers do not bake; a copy passes the gate the same day.
- There is no list of facts and owners. 53 files claim an owner in a comment; 24 tests guard one fact each, written after
  one incident each; the architecture test checks who may call whom, not who may decide what.
- A mirror's only link is a comment, in the other file.
- Ownership moves keep the old path as a fallback with no end date.
- Checks and censuses are written from the writer's own numbers.

## Why it was hard to fix

- A fixer starts from a room and a symptom, lands in the file where it shows, and nothing there names the other writers.
- A fix on one writer passes every check, because the checks belong to that writer; the other writer shows as a new bug
  in another room weeks later, to another worker.
- The ticket template, quick_gate.sh and handover_check.sh have no question about a fact's owner; jobs are kept short, so a
  worker sees one layer.
- Deleting the old path needs a bake to prove nothing moved; workers do not bake, so "delete later" became never.

## Solution

Steps 1-3 are the mechanism and go first. Steps 4-10 delete the copies no open ticket owns. The copies that an open ticket
already deletes are only LISTED here (step 2 registers them); they are deleted there, once.

1. **Registry.** `docs/contracts/facts.json` + `tools/facts.py` (`table`, `who FILE|WORD`, `left`). Row: id, sees, owner,
   record, readers, mirrors (file, of, parity test), forbid (pattern, allow, known, removed_by), drawn_check, ticket.
   Format and an example: AUDIT Part 3 A. The human table is generated into docs/contracts/README.md.
2. **Fill it: about 25 rows**, with every duplicate known today as `known` + `removed_by`:
   ground under a point; a room's floor level; a storey's height and a cell's size; a room's rectangle and cell; a side's
   letter; a side's stretch owner and hold; a wall's kit; a way's window, leaf and state (side ways); a vertical way's spot,
   opening, arrow, arrival; the hole margin; a way-in model's piece, size and seat; a building's size; a place's kind and
   icon; a hand model row; the sky over a room; under rock (cap or lid); backdrop and fog under rock; view regime; a walked
   surface's rank; a water body; growth (trees, undergrowth); a street's look; roof eave and ring clearance; a hand row's
   validity (gems, envelopes); a miniature's storeys and cells; a room's play key; props (kind, slot, exact line).
   **Before any more code on FIX.792-798:** their new owners are entered and the three collisions settled in this file:
   (a) `ways.json.gz` has ONE writer, `bake/steps/bake_ways.gd` (FIX.795, already built); FIX.794's side-way rows are
   written by the same step into the same file (section `sides`), or FIX.794 names another file: decide, write it in both
   tickets; (b) "surface under a point" in the bake is FIX.792's `Support.at()`; FIX.795's arrow/arrive heights and FIX.796's
   surface.json read it, they do not rebuild it; (c) a way's window on a side is written by the way record (FIX.794 step 4)
   and READ by FIX.793's stretch table as its `way` stretch.
3. **The refusing checks.**
   - `tests/test_fact_owners.py` in every quick gate: one writer per record; forbid patterns match only in allow + known;
     `known` only shrinks and may hold no stale line; every mirror has a parity test on shared rows
     (tests/fixtures/parity/<fact>.json); rows without a drawn-result check are counted, ceiling only falls; a new file
     that says "mirror of / same rule as X. / as the game does" and is not registered is red.
   - `tools/handover_check.sh`: pair check (one side of a mirror changed alone needs `Mirror-checked: <fact>: <why>`);
     duplicate check (a `known` copy changed and not deleted is refused: "the owner is <owner>"; override trailer
     `Duplicate-touched: <fact>: <reason>`, shown in the landing log).
   - docs/tasks/TEMPLATE.md and MAPEDIT-TEMPLATE.md: one line `Fact and owner:`. Skill indemma-gate-and-hand-over: the three
     checks. AGENTS.md rule 1: one sentence, "a new stage or layer is a writer too: look the fact up in
     docs/contracts/facts.json before writing code that decides it".
   - ADR: "one fact, one writer; the registry is the list", in the same landing.
4. **Numbers: one home a side.** Python: bake/grid.py gains LEVEL_HEIGHT and CELL (beside STEP_MAX, STEEP_MIN, already
   checked against grid.gd by tests/test_world_bake.py). Delete the 4.6 literals in bake/frame_land.py, mouth_land.py,
   side_miniature.py, miniature_levels.py, side_frames.py, cave_shell/mesh.py, tools/ways_census.py, reading_targets.py,
   side_closers_census.py, land_crest.py, place_readings_apply.py, and the `= 16` cell literals (24 files): import. Pure
   rename, no picture changes; proof: the bake's manifest sums of a trial equal the release's.
5. **Sky: one accessor.** `bake/sky.py sky_of(room)` reads found.json `skies` (SkyRule's answer); delete the terrain tuples
   in bake/side_bodies.py, readings_sides.py, cave_shell/rooms.py, mouth_deck.py roofed(), tools/props_bake.py,
   props_flag_sets.py, readings_materials.py, land_trench.py, separator_audit.py, entrance_census.py,
   readings_instances_group.py. Game: WallKitRule.roofed() and PropSlots.under_roof() take the room's sky, not its terrain
   (coordinate with FIX.793 S2a's "one indoor-wall rule", which is in flight: it does the kit half); the three
   under_rock() get three names for their three questions (words say rock; a group leads to no sky; a space earns a rock
   cap) or become one. This changes pictures where the lists disagreed: list the rooms that change before landing (a diff
   of the old tuple's answer against sky_of() per stage), ride a package bake.
6. **Hand validity: parity on shared rows.** tests/fixtures/parity/gems.json and envelopes.json (valid and invalid rows
   with the expected fault); GemSchema and bake/hand_layers.py, socket_fit.py, curtain_walls.py run them; OverlaySchema and
   tools/place_envelopes.py likewise. Seven functions, two fixtures. (Not deleted: both sides must validate. Declared mirrors.)
7. **Small mirrors become records or imports.** bake/side_miniature.py storeys_of() and bake/spaces.py ground cells read
   what bake_answer.gd ships (add `subs` and `ground_cells` to found.json `bake`), the re-derivation is deleted;
   bake/road_surfaces.py street_look() and its three word lists: the street's look ships in the edge/facts step, the copy is
   deleted; bake/city_ring.py EAVE/TUCK/SINK: the roof numbers move to the numbers home of step 4 with a parity check;
   bake/room_floors.py game_tables(): the table ships from a bake step, the regex over a .gd file is deleted;
   DoorState.key_of() calls RoomKey.of() (after checking the two agree on the 2,600 rooms without a server id).
8. **One rectangle and cell accessor in Python.** bake/rect_points.py rect_of() and FIX.798 step 4's `drawn_cell()` are
   the two functions; delete rect_of() in reach.py, city_ring.py, side_frames.py, spaces.py, place_walls_census.py and the
   four cell_of(). Do this in the same branch as FIX.798 step 4, not before it.
9. **Fallbacks expire.** Delete the "a bake before it" branches (room_ground.gd:71, world_surface.gd:79 and :226,
   land_paint.gd:22 and the rest of the 11 `known`); each file's schema check refuses an older world with a message. From
   now on a record that takes over a rule deletes the reader's old rule in the same landing (the package bakes anyway).
10. **Censuses and overlay readers (incremental, by ceiling).** A census reads records and made meshes and imports numbers
    (first: cave_shell_census EYE, place_walls_census TALLEST and rect_of, ways_census STOREY). An overlay or reading file
    has one reader module (bake/hand_layers.py or bake/readings.py); path literals elsewhere are `known` and fall with every
    ticket that touches the file. No big-bang: the test's ceiling does the work.

### Who deletes what (so nothing is done twice)

| Duplicate | Deleted by | This ticket does |
|---|---|---|
| Stood / stand() / lifted() / rooms_flat, door_floor(), miniature_floor(), T1 on the layer's own level | FIX.792 steps 3, 4, 7 | registers; row "ground under a point" lists the 21 game files to classify |
| hold per key, the three reach rules (model, mouth, icon/gem), stand-down lists, PACKS default, record()'s outside case | FIX.793 S2, S3 (feat/house-plots builds on the stretch table, adds no fourth reach rule) | registers |
| whole_of(), WALL_LEAVES, FaceCover/RoomDoors/EntranceModels leaf paths, `door_leaves` lever, loose_arch | FIX.794 steps 2, 3, 5, 6 | settles the ways.json writer and the window's writer (step 2) |
| bake/vertical_ways.py rules, spot_ways(), shell header `ways`, plate `openings`, placed_own() in the runtime, census spot_of() | FIX.795 steps 1, 2, 7 (in flight) | adds to its delete list: HOLE_MARGIN x5 and way_records.py opening_on()/radius_toward() (parity test or data only) |
| ROCK_BACKDROP / UNSEEN / VOID_BACKDROP, the `inside` bool and ceilings_on(), per-pair height offsets, four of five water drawers | FIX.796 steps 1, 2, 4, 5 (1-2 in flight) | registers; step 5 here does the sky and under-rock deciders FIX.796 does not |
| six hand spellings of a model, TOWER/HOUSE/GATE_PICKS, pick_piece(), pieces_of() hash, two space-kind deciders, house_spaces.py SHARE size | FIX.797 steps 1-4 and the houses review's blocker 2 | registers; step 6 here is the validity half |
| the side letter written from words, the "cells" median, ForestStand.kind_of() tables, two positions of a room | FIX.798 steps 3, 4, 6, 8 | step 8 here rides FIX.798 step 4 |

Order: 1, 2, 3 at once (one branch, text and one Python test; land before the next FIX.79x package). Then 4, 6 (no bake).
Then 5, 7, 9 in one package with a bake. 8 with FIX.798 step 4. 10 never as a job of its own.

## Contract tests

- `tests/test_fact_owners.py` (the five checks of step 3). Rules any tree satisfies; no map state.
- Parity fixtures: `tests/fixtures/parity/*.json`, run by a Python test and a GDScript smoke each (the vocab pattern).
- Forbid patterns at ceiling 0 after their step: a module constant `= 4.6` or a cell `= 16` outside bake/grid.py; a tuple of
  INDOORS/CAVERN/TUNNEL outside the sky owner; `re.search` over a `.gd` file in bake/; "a bake before" reader branches;
  a second `open(...ways.json.gz, "w")`.
- `tools/facts.py left` = 0 is the ticket's end; until then it prints the remaining copies by ticket, and the number goes
  on the goals page.
- handover_check: a self-test with two made-up diffs (one side of a mirror; a known duplicate patched) must refuse both.

## Verification

No picture is expected to change in steps 1-4, 6, 8-10: proof is a trial bake whose manifest sums equal the release's
(steps 4, 8) and green gates. Steps 5 and 7 can change pictures: the branch lists every room whose answer changes
(old decider against the owner) before the bake, and those rooms go to the picture verifier as whole rooms.

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: none (filed)
Implemented: nothing yet; filed from the Fable audit with the user's architecture steps.
Validation: none
Next action: UI Fixes, after FIX.791's current slice: A1+A2 drafts for the user, then steps 1-3.
Blockers / unverified: decided 2026-12-02: bake/steps/bake_ways.gd is the one writer of data/world/ways.json.gz (FIX.795);
FIX.794's side ways are a section of it.
Sweep 2 (2026-12-02, one-writer sweep, storage/one-writer-1202/SWEEP2.md): S3 (is a room water: about 40 hand-written terrain tuples beside the vocab set, registry row room.water) is the water twin of step 5's sky tuples: widen step 5 to the water tuples (same files: cave_shell/rooms.py, readings_sides.py, props_bake.py, land_trench.py); a set that differs on purpose gets a named set in terrain_kinds.json. FIX.796 step 5 (one water body) needs room.water settled first.

### Slice 5a (2026-12-02, chore/sky-owner-800)

The 37 copies the `room.sky` forbid lists ask three questions, not one (triage: <storage>/sky-800/TRIAGE.md): A, tables keyed by
every terrain (colours, edge types, the MUME list), which decide nothing; B, the sky (under a roof, under rock, enclosed), which
asks sky_of; C, the terrain's class (walled, built or dug, a plate: CITY or UNDERWATER included), which is not the sky and gets
its own row `terrain.class`. D, the water question (about 38 tuples, sweep S3), gets its own row `room.water`.

Done here: bake/sky.py, the one Python accessor. It reads found.json `facts.sky`, the rule's answer wherever it differs from
terrain_sky(). Its terrain_sky() mirrors tools/found_gd/steps/found_tool.gd, with a parity fixture (tests/fixtures/parity/terrain_sky.json,
tests/test_sky_parity.py, tests/sky_parity_smoke.gd). Tools rewired, B: props_bake (ROOFED_TERRAIN, and OUTDOOR_NOT split into
sky + ON_WATER), props_contents, readings_instances_group, readings_cloud/find_candidates. Left for 5b, because each regenerates
a layer with a digest: readings_light, readings_materials. Also left for 5b: the bake's B copies (readings_sides, side_bodies,
cave_shell/rooms, land_trench). 5c: the game's.

### Slice 5c (2026-12-02, chore/sky-game-800)

SkyRule.terrain_sky() is the one answer by terrain: found_tool.gd calls it, bake/sky.py mirrors it, and the parity smoke holds the
two together. The game's sky copies, B: WallKitRule.roofed(), RoomProps.applies() and CaveMouth.stands_outdoors() know only a
terrain, so they ask terrain_sky(), with the same answer as before. KitWarmer asks roofed() with the room's patch. PathRules.under_cover()
asks the room's sky (RoomSky), plus UNDERWATER: the 147 INDOORS/TUNNEL/CAVERN rooms the rule opens are no longer under cover there.
SpaceRulesFinds asks terrain_sky() plus UNDERWATER. Still known: room_props BUILT, which is a C question (terrain.class).

### Step 8 (worker, 2026-12-04)

Switched (on wide5/ui-fixes, over FIX.798 step 4): bake/spaces.py's rect_of() is deleted (the same rule as rect_points.rect_of(): rects
are float tuples of four, the own cell otherwise); its importers (tools/world_bake.py, bake/fine.py, fine_stage.py, hand.py, set_in.py,
surface_io.py, rect_points.world_room_cells(), tests/test_bake_rules.py) import bake.rect_points. bake/spaces.py imports the name back
for its own reads and for bake/story.py and bake/settle.py, which another session writes tonight: move those two imports to
bake.rect_points, then drop the name from spaces.py. Three were other questions, renamed, not deleted: bake/reach.py rect_of(entry) is
a hand layer entry's cell box [x0, y0, x1, y1] from `at`/`radius` or `points`/`width` (entry_box()); bake/ctx.py cell_of(i, j) is a fine
point's place in cells, pt_of()'s inverse (point_cell(), seven bake importers and water_bake's S.cell_of); tools/river_ends.py
cell_of(grid, target, near) is the warp's inverse search, km to cells (cell_at_km()). Still `known` in room.rect_python: bake/city_ring.py
and bake/side_frames.py rect_of(), tools/place_walls_census.py cell_of() (another session's files tonight).

### Step 8 rest (2026-12-16, fix/stab-798-800-1216)

The two `known` entries of room.rect_python are gone. bake/side_pieces/city_ring.py rect_of() was plan_world.drawn_rect() under another
name (the lattice box west, south, east, north from the room's `rect` or its cell): deleted, its five calls read pw.drawn_rect().
bake/tools/place_walls_census.py cell_of(rect) was the unit cell of rect_points.drawn_at(): deleted, the one call reads drawn_at() and
rect_points.rect_of() (same answer on 20,000 random rects). Both forbid rules now list no known file. Step 8 is done.

## Validation

Named checks: a new test: test_one_writer_registry.py (to be written by the fix: every visible fact in the registry has one writer, and no second writer or copy of its rule is found).

### State and slice 5w-tools (2026-12-20, claude/fix-800-one-writer-9df855)

Done: A1 (docs/architecture/where-things-are-decided.md, its table generated by `tools/facts.py table`), A2 (ADR 0212), A3
(AGENTS.md rule 1 names the registry and new layers), steps 1-3 (facts.json, tools/facts.py, tests/test_fact_owners.py,
`facts.py handover` in handover_check), step 5 slices 5a and 5c, step 8.

This slice: the hand-written water tuples in the tools read the named sets of data/vocab/terrain_kinds.json (bake.shared.vocab
terrain(), Vocab.terrain()), same answers: arrow_census (open_water and ROAD), readings_stats and readings_dryrun_heights
(water_and_under), readings_land and rim_rocks_census.gd (water), proofreading_rules (open_water), bake/tools/walk_depth.py
(water_deep_and_under). room.water `known` 22 -> 15.

Copies left (`tools/facts.py left`, 2026-12-20), next slices, each one branch:
- 5w-bake: room.water in bake/ (plan_world, readings_sides, instance_rules, room_floors, city_ring, cover_stage): same sets
  where the answer is the same; a different set gets a named set in terrain_kinds.json. Needs the package bake.
- 5w-game: room.water in src/ and tools/found_gd (prop_land, prop_slots, place_cover, map_layout, space_schema, door_look,
  water_flow, side_water, path_rules); a const that cannot call Vocab joins the vocab parity list.
- 5b: room.sky, 23 known (bake, game, found_gd and three tools: mm2_xml, place_culture, room_notes). Tools first, then bake
  with the bake's room diff.
- 4: folk.sizes `4.15`, 7 known (the wall module's one home).
- 7b: street.look in room_facts/look.py.
- 9: door.size frame constants with FIX.793 S3 / FIX.794 step 2.
- 6, 10: not started (parity fixtures for gems and envelopes; census readers by ceiling).
The rest of `left` belongs to other tickets (FIX.793-797, 810, 872, 914, 934, 947, 1001, 1200, 1207, FEAT.478, FEAT.599, O1).
No building or wall-kit copy in this slice.

## Landed water authority slice

Water tuple slice 95bfb054ec landed in f2aef37242. Umbrella stays open.

## Note 2026-12-24

Code slice of steps 4 (folk.sizes) and 5 (water tuples) on branch fix/800-copies-1224 @ 0dce709557, pushed, NOT landed, no PLEASE LAND sent. All 6 folk.sizes and 15 water-tuple copies deleted: WallPieces.HEIGHT / bake grid.WALL_HEIGHT (parity line added in tests/test_world_bake.py), water sets read from terrain_kinds.json (no new set, no value changed); known lists emptied in facts.json; facts.py check: no problem. Unrun (user limits): all tests (test_fact_owners, test_vocab_parity, test_world_bake, side and cover tests), GDScript parse and smokes (cave_mouths, props_placed, portal_icons, doors), gate, bake or manifest comparison; Python only ast-parsed. The bake code changes will wake steps. Step 5 room.water entries under FIX.1347 untouched.

## Independent review 2026-12-25 · 055d76d41f · indemma-reviewer-1225

- reviewer: indemma-reviewer-1225
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: 055d76d41f
- verdict: land
- check: test_fact_owners.py, test_world_bake.py
- remaining: branch covers part of steps 4 and 5 only; the umbrella ticket's other steps stay open; checks not run
- source: storage/verify-queue/review-repaired-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Note 2027-01-01

Audit of 2027-01-01, copies the forbid patterns do not see, all equal to their owner today, so nothing looks wrong: terrain sets written out inline (about 35 places), water sets in braces (bake/props/looks.py, tools/house_census.py, tools/house_spaces.py), the storey 4.6 and the cell 16.0 under other names (room_planes WALK_CAP, land_heights STOREY_FALLBACK_M, terrain_facts STOREY_UNIT, side_facts STEEP_RISE, GRID_SIZE three times), RECT_EPSILON declared again in six modules. No single set exists for tunnel and cavern, declared about 20 times. Not a copy but a doubt: side_records/boundary.py palisade_gate() takes an exit's first target. The one real disagreement is FIX.2514.
