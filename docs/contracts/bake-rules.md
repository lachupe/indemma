---
status: current
checked: 2026-12-22
---
# The rules of the bake

Read this page before you change code under `bake/`, a step's row in `bake/recipe.py`, or a file the bake writes. The rules
are exact, and this page owns them. Where another page says something else, this one holds.

- **Held by** says what stops a breach. A name like `test_step_folders.Declared` is a test: `python3 -m unittest
  tests.test_step_folders.Declared`. "The runner" is `bake/step_folders.py`: it stops the bake and names the file. "Review"
  means that no program sees it, so the reviewer asks for it by its number. **Held in part by** means that the test sees only a
  part, and the reviewer asks for the rest.
- **From** is the decision (ADR) behind the rule.
- A rule that stands in your way is a question for the session that leads the bake (status board), never something to go around.
- Old code that still breaks a rule stands in [Not true yet](#10-not-true-yet). It is no pattern to copy.

What one step may read and must write today: `python3 -m bake.tools.step_contract 7s`. Without a tag it lists all steps. It is
printed from the recipe, so it is never out of date.

Words: a **step** is one row of `RELEASE_STEPS`, known by its tag (`7s`). A **piece** is one value in the bake's store: a kind
(`way_wall`), a key (one room, side or tile) and its bytes. A **unit** is the smallest thing a step can calculate alone. A **kept
result** comes from an earlier bake and is used again. To **wake** a step is to make it run again.

## 1. What a step is

**1.1 One step, one job, one row.** Its row in `RELEASE_STEPS` names its entry, everything it reads and everything it writes. Its
one job stands in [the table of the steps](#9-the-steps). It does nothing else. Steps `11` and `12` only place and send the finished
release, so parts 2 to 4 do not hold for them.
*Held in part by* `test_step_folders.Declared.test_every_checked_step_declares_its_reads_and_writes`,
`test_bake_recipe.ReleaseDryRun.test_every_steps_code_is_there`, `test_bake_rules_page.Steps`. *From* 0458.

**1.2 Data goes forward only.** A step reads what earlier steps of the same bake wrote. It never reads a later step, and never the
last release in `data/world/`. Of the bake before it may read only its own pieces, to use them again (part 4).
*Held by* `test_step_folders.Declared.test_every_kind_and_file_a_step_reads_from_a_step_is_written_by_an_earlier_one`,
`test_step_folders.NoGuessedReleasePaths`, the runner. *From* 0458, 0461.

**1.3 One writer.** Exactly one step writes a file or a kind of piece. A wrong result is corrected in the step that writes it, never
by a later one. When the writing of a kind moves to another step, the kind gets a new name
and the old one is retired (4.8).
*Held by* `test_step_folders.Declared.test_every_file_has_one_writing_step` for files,
`test_step_folders.Declared.test_every_store_kind_has_one_writing_step`, `test_piece_store.Store.test_one_owner_a_kind` and the store for
pieces. *From* 0472, 0523.

**1.4 Each job once.** No second pass over the same work, no second layout of the same state, no copy of a result under another name.
If two steps need the same answer, the earlier one writes it and the later one reads it.
*Held by* review. *From* 0526.

**1.5 No result without a reader.** A step writes only what a later step, its own next run, the game or the release check reads. When the
last reader goes, the result goes in the same branch. This is about what the bake calculates. What was read from the map and the texts is
data, and it is kept even when nothing draws it yet.
*Held by* review. *From* 0055, 0526.

**1.6 Steps are Python.** Godot makes a result only in `8f`, because the land painter is a shader, and it draws the land there once so that no
player's computer has to; and in `8g`, because the game's own `GroundRaster` is to have no twin in Python (0350). `8t` still builds the rooms in Godot; it is to become Python. One more
step with Godot needs the user's word. Godot hands its result to its Python driver and never writes the store.
*Held by* `test_bake_rules_page.Steps.test_godot_starts_only_where_the_page_says`. *From* 0350, 0458, 0526.

**1.7 A stopped bake goes on where it was.** A step that is stopped leaves the store as it was, or with finished units that stay
finished, never with half a unit. A step that can run longer than five minutes saves finished units on the way. Every step can be run
alone when the results of the steps before it are kept.
*Held in part by* `test_dirty.StoppedRun`, `test_dirty.DirtySet.test_a_stopped_run_keeps_its_checkpoint_and_the_next_extends_it`,
`test_step_folders.TryAll`. *From* 0458, 0472, 0526.

**1.8 A step fails loudly.** A missing or broken input stops the bake and names the file or room. Never an empty result, a default or
a guess in its place.
A real bake ends at its first red step and is resumed there. The faults behind it are found by the look-ahead (`bake/look_ahead.py`): the
later steps in a throwaway copy of the store and the run folder. Only its list comes back, never a file, a piece or a verdict. A step that
judges its own whole result says so through `fault.tell()` (`bake/shared/fault.py`), and only such a step: a real bake stops there with the
step's own words, a look-ahead writes them down and goes on. Everything else stays an exception.
*Held in part by* `test_found_layer_sum.NoFallback`, `test_look_ahead.Places`, `test_look_ahead.InItsSandbox` and the runner, for declared
files. *From* 0462, 0464.

## 2. What a step may read and write

**2.1 It reads three things.** The files linked into its `in/` folder, the kinds of pieces its row names, and committed files. The
bytes of every committed file it opens are noted, and a change of one wakes the step.
*Held by* the runner, `test_step_folders.Runner`, `test_step_ran_keys.RanKeys`. *From* 0458, 0460.

**2.2 The map and the per-room layers are declared.** The per-room layers are the files `DEFAULTS` of `bake/shared/overlay_defaults.py`
lists (`layout_hand.json`, `found.json`, the readings). They are big and change every day, so they do not count as whole files. The step
reads them as pieces of the bake's begin (`room`, `exit`, `entry`), or its row names the file. A step that uses few fields of one takes them
through `bake/shared/keyed_table.py`: its record then holds these fields, and its row names nothing. The step that opens the file declares
it, not a step that profits from it. Every other file under `data/overlays/`
(`gems_hand.json`, `sides_hand.json`) counts whole by rule 2.1, and a row need not name it.
*Held in part by* the runner: it stops a step that opened the map or a layer it does not declare, and names the file. That a changed field
wakes the readers that take it, by `test_keyed_table.LayerReaders`; what a script in Godot opens, by review. *From* 0460.

**2.3 It writes three things.** `out/` with exactly the files its row names, `tmp/` for scratch, and the kinds its row names. Nothing under
`data/`, nothing in another step's folder. Only step 11 writes into `data/world/`.
*Held by* the runner, `test_step_folders.Runner`. *From* 0458.

**2.4 Switches have one door.** A switch is an environment variable that makes the bake code do something else. Its name begins with
`PF_`, `BAKE_` or `MUME_BAKE_`, it is read only through `bake.shared.common.env()`, and it stands in `manifest.KNOBS`. If it can change a
result, a change of it wakes every step. If it stands in `RUN_KNOBS` (workers, traces), it must not change one byte. A folder, a file or a
limit of the machine is no switch: it comes from `bake/shared/paths.py` or `machine.conf`.
*Held in part by* `test_bake_knobs.OneReader`, which sees only a read that spells such a name out. *From* 0458.

**2.5 A result holds no trace of its run and no stamp of its inputs.** No time, folder, machine, process or number of workers. No hash of the
map, no sum of an input file, no change number. Only `manifest.json` of step `9` says what the release was made from, and only
`verified.json` of step `10` says when it was checked.
*Held in part by* the rehearsal bake, which runs in the preflight of every package that bakes (`python3 tools/rehearsal.py`: a second run with
nothing changed moves no piece, and two workers give what one gives; a difference is a warning, and its list `KNOWN` lets the pieces of the
breaches in part 10 through), `test_bake_rules_page.Days`, `test_bake_manifest.RecipeInputOnly.test_world_json_has_no_clock`,
`test_stored_input_stamps.StoredInputStamps`, `test_land_hand_over.HandOver.test_equal_inputs_are_one_piece_whichever_objects_they_share`,
`test_planes_keep.Outcomes.test_equal_values_are_equal_bytes_whichever_objects_they_share`.
*From* 0472.

**2.6 Between steps, results are pieces.** Files are made for the game, in a binary form it can load whole or in parts, and an exporter whose
pieces did not change writes nothing. A step that reads another step's file today may not add one more. The steps that check, list, place
or send the finished files are free of this.
*Held in part by* `test_bake_rules_page.FilesBetweenSteps` (the numbers only fall). *From* 0458, 0464, 0526.

## 3. How a step calculates

**3.1 It is told what changed.** The step asks the store what changed since its own last run (`bake/shared/dirty.py`,
`bake/inputs/transform.py`) and starts there. It never walks the whole map to find out that nothing changed.
*Held in part by* `test_dirty.TransformerSkip`. *From* 0458.

**3.2 It calculates only what the change reaches.** A unit knows what it read, neighbours and missing things included, and the next run takes
only units whose reads changed. Work on the whole map needs a reason: the answer truly depends on the whole map. The reason and its seconds
stand in the step's section of [the step page](../current/bake-steps.md).
*Held in part by* `test_transform_rules.Rules`, for the steps it runs, and `test_planes_tile_keys.Runs`, for the plane tiles. *From* 0458.

**3.3 An equal result moves nothing.** A result with the same bytes leaves the kept one alone, and no later step wakes. So one unit is one
piece: one room, side, way, tile or cave. No piece holds a document about the whole map, because every change would change it.
*Held in part by* `test_piece_store.Store.test_an_equal_put_moves_no_seq`; the size of a piece by review. *From* 0472, 0526.

**3.4 Same input, same bytes.** With the store empty, full or off, with one worker or eight, in any order. Only solved heights after an edit
have a margin (3.7). A calculation takes no first guess from the last bake, and heights are rounded only by `solver.on_grid()`.
*Held in part by* `test_transform_rules.Rules.test_cold_equals_the_whole_map_run`, `test_piece_runner.Runner.test_values_in_order_any_workers`,
`test_bake_speedups.SurfaceWorkers`, `test_height_grid.OneOwner`. *From* 0466, 0472.

**3.5 Many equal units go to the one pool,** `bake/shared/piece_runner.py`, in small blocks. No process, pool or thread of its own. Where
units wait for each other, the step sets their order itself, on the pool of `piece_runner.pool()`. One exception is decided: a plane tile
of the land waits for the land of its neighbours, so `planes_faces_stage.py` starts the processes of these tiles and of their windows
itself (0467). The parent only hands out and collects: what it does itself for every unit is time in which the workers wait.
One long part that is not made of units may run beside the rest of its step, in one process of its own: `beside.Beside`
(`bake/shared/beside.py`). That module starts the process itself: a pool's executor keeps threads in the step while the step forks its other
pools, and a process forked while a thread holds a lock keeps the lock. It is started only where nothing the step does until it takes the part writes what the part reads or reads what the part writes.
*Held in part by* `test_bake_rules_page.OwnProcesses`, `test_beside.Recorded`,
`test_piece_runner.Runner.test_no_bake_module_makes_a_process_pool_of_its_own`,
`test_code_ran.Pools.test_no_fork_pool_outside_the_piece_runner`; the parent's work by review. *From* 0467, 0526.

**3.6 The log tells the truth.** Every part longer than five seconds has its own line: its own seconds, the work it really did, and how many
units it calculated and kept. Time of one part never stands under the name of another.
*Held by* review. *From* 0526.

**3.7 An edit gives what a cold run gives.** Every step that calculates by unit has a test on a small made-up map: one edit on a kept store
leaves the same pieces, byte for byte, as a run of the edited map from nothing. Only solved heights have a margin, allowed by the user:
the same rooms, and no height off by more than `solver.DEVIATION_MARGIN` (0466). To count what was made again is not enough.
*Held in part by* the rehearsal bake (`python3 tools/rehearsal.py`: an edited map on the kept store against the edited map from nothing, for
every step before `9` that starts no Godot; it names the steps its edit does not reach, and a difference is a warning) and the step's own
test, for instance `test_way_seat.OnlyEqualsWhole`, `test_room_facts.Step.test_an_edit_on_the_base_store_is_the_cold_run`; that a new step
has one, by review. *From* 0466, 0472, 0526.

## 4. When a kept result counts

**4.1 As long as everything that made it is the same:** the code that ran, the values and files it read, its arguments, its switches, its row in
the recipe, the versions of Python and numpy, and for a step with Godot the engine. A key or a stamp reads values, never places in memory: an
array of objects is refused.
*Held by* `test_bake_speedups.SurfaceResume.test_an_array_of_objects_is_refused_and_its_part_is_named`, `test_step_ran_keys.RanKeys`, `test_step_folders.Runner`, `test_step_folders.TryAll`. *From* 0459, 0472.

**4.2 Nothing else wakes it.** Not a comment, not a file that was only imported, not a row of a table that the unit does not use. Code counts by
file: a file counts as soon as one of its functions ran. So a file holds one subject, and a helper for many steps stays small. A step's row
names no file and no kind that the step does not use, and no file of `keyed_table.TABLES`, which counts by the parts read: `python3 -m bake.tools.step_contract TAG --run=FOLDER` prints what a finished bake
did not use. A row is cut only by a run that worked everything out: one that took kept results opens less. A step that takes one small answer from
much code asks for it in a process of its own (`step_record.asked()`): a change of that code asks again, and only another answer wakes the step.
*Held in part by* `test_step_ran_keys.RanKeys.test_an_edit_of_a_file_the_step_imported_and_never_ran_keeps_it_done`,
`test_code_ran.Sums`, for the table files `test_keyed_table`; the size of a file and what else a row names, by review. *From* 0459, 0525.

**4.3 No judgement by hand keeps a result.** No version number that somebody must raise, no sample of a few tiles, no tolerance, no "this cannot
have changed". The format number of a file is no such number: it names the layout of the bytes, and its reader refuses another one.
*Held in part by* `test_bake_rules_page.HandKeptNumbers`: a new number called version, epoch, revision or generation is entered there as
the format of a named file, or it goes. *From* 0525.

**4.4 What ran is recorded, not typed.** For Python the run itself notes its code. No run can do that for Godot, so there everything counts that
the step's scripts can reach: the scripts, the data files they name, `run.sh`, the engine, and for `8f` the shader with all its includes. For
`8f` a test names the 18 scripts that draw a far tile; one more, or a data table, makes it fail. A tool that says what a change wakes asks
the same keys and has no list of its own.
*Held in part by* `test_code_ran.Record`, `test_step_folders.FarTilesReach`,
`test_godot_reach.Reach.test_every_script_shader_and_include_of_a_step_wakes_the_bake`,
`test_landing_kind.Triggers.test_every_table_of_every_row_of_a_step_is_a_trigger`; that no tool has a list of its own, by review.
*From* 0350, 0459, 0526.

**4.5 Data is never code.** A table, a word list or a row about a room is data and stands beside the code in the key. A changed table wakes the step
as data; it never makes the code look new.
*Held by* `test_data_not_code.Ratchets`. *From* 0460.

**4.6 One memory.** What is still good is known by the step's `done.json`, by the store's change numbers and by the key of a piece. No new cache with
rules of its own. A pure calculation with a big result goes through `TaskStore` (`bake/shared/call_cache.py`).
*Held by* review. *From* 0458, 0472.

**4.7 The code that runs the steps decides nothing about a result.** The modules listed under `runner` in `bake/folders.json` start, record and
store steps. No step counts them as its code, with two exceptions: `bake_inputs.py` is step `9` itself, and `9` and `10` name `manifest.py`,
because they use its list of files. A line in these modules that changes a result would wake nothing, so such a line is a fault.
*Held in part by* `test_code_sets.Declared.test_the_runner_is_declared_by_no_step`. *From* 0459.

**4.8 A kind that a step no longer writes leaves the store,** by the branch that ends it.
*Held by* review. *From* 0472.

**4.9 A result kept inside a step names every file its making used.** Not only the files it opened: also one that was read when a module was
imported, one that came from memory, and those of another kept result it took. What the making is handed as a value is not named as a file:
the value stands in the key (4.1). A result that is read back hands the same files on, as if it had been made here. A result whose list of
files is missing is not read back. So a making is recorded with `making()` in `bake/shared/surface_resume.py`, and where `reads.unchanged()`
said yes `reads.hand_on()` follows (`bake/shared/reads.py`). Two callers do all this by themselves: `TaskStore` and `call_cache.kept()`.
A record that takes code alone (`code_ran.span()` without its data) keeps no result; the test names the three that are the record of a step or of kept pieces.
The runner compares the files of a whole step (`bake/step_folders.py`) and the verdicts those of a check by their own digest
(`bake/verification/checks.py`); no kept result lies around either, so they hand nothing on.
*Held by* `test_bake_rules_page.KeptResults`, `test_bake_replay_keeps.KeyHoldsEveryInput`,
`test_window_pieces.FilesAndCode`, `test_story_cache`. *From* 0459, 0525.

## 5. Bake code

**5.1 One folder a step.** `bake/folders.json` puts every module into exactly one folder. Code that one step needs lives in that step's folder. Code
that several need lives in a library, and a library imports only libraries before it in the list.
*Held by* `test_bake_folders.BakeFolders`. *From* 0459.

**5.2 A step uses another step's results, not its code.** It reads the other step's pieces from the store, never through that step's modules.
The exception is a rule that two steps truly share, or the one file that packs and reads a kind of piece: that file stays in the folder of
the step that owns the fact, and the step that imports it names the file and the reason under `imports` in its row of
`bake/folders.json`. That list grows only with a review that says so. Any other import across folders is a fault.
*Held by* `test_bake_folders.BakeFolders.test_no_import_crosses_a_folder_without_an_allowlist_entry`,
`test_bake_folders.BakeFolders.test_a_step_declares_each_file_of_another_step_it_imports_with_a_reason`. *From* 0459, 0526.

**5.3 Bake code imports no tool.** `tools/` may use `bake/`, never the other way round.
*Held by* `test_bake_layering.BakeLayering`. *From* 0458.

**5.4 Importing a module changes nothing.** It changes no other module and no search path (`sys.path`). It may read a small table, but only after
`bake.shared.code_ran` is imported, which notes the read. No star import and no module name put together at run time. A module has one name, the
one it was imported by: it stands in no other variable, list or attribute, and no function returns it. The run could not note what such a
line used.
*Held by* `test_bake_import_contracts`, `test_bake_folders.BakeFolders.test_no_star_import_in_bake_code`,
`test_bake_layering.BakeLayering.test_bake_code_leaves_the_search_path_alone`. *From* 0459, 0460.

**5.5 A value kept in memory goes through `code_ran.memo`.** No `lru_cache`, no module global set at its first use, no table of a module that fills while it runs. What is the state of a
run and no kept value stands in the test by name, with its reason. A memo that is hit hands on what its filling used: its code, its data, and the files
it looked for and did not find and the folders it listed (4.9).
*Held by* `test_code_ran.Memos` and `test_code_ran.Record.test_a_memo_hit_hands_on_what_its_fill_did_not_find_and_the_folders_it_listed`. *From* 0459.

**5.6 Python that a step starts goes through `bake/shared/step_record.py`,** so that its reads and its code count for the step.
*Held by* `test_step_record_contract.Contract`, `test_bake_import_contracts.PythonStarts`. *From* 0459.

**5.7 One door to the store:** `bake/shared/store.py`.
*Held by* `test_store_reads.OneDoor`. *From* 0472.

**5.8 C++ stands beside a Python twin.** First measure that the loop is the slow part and that a better method does not help. The kernel gives the same
bytes as the Python loop at any number of threads, and a test compares both.
*Held in part by* `test_surface_native.Native`, `test_mountain_native.Native`; the measurement by review. *From* 0464, 0526.

**5.9 One fact, one owner.** Before you write code that decides something the player sees, ask `python3 tools/facts.py who WORD`. If the fact has an
owner, call it or read its record. If it has none, add the row in the same branch.
*Held in part by* `test_fact_owners.TheTree`. *From* 0212.

**5.10 No pass repairs an earlier pass.** If the first pass makes a wrong result, change the first pass.
*Held by* review. *From* 0526.

**5.11 The old way goes in the same branch.** No switch between old and new, no fallback, no module that waits to be deleted. Write no
comments, and delete the ones in the code you change.
*Held by* review. *From* 0019, and `AGENTS.md` for the comments.

**5.12 A wall kit's inside partner is the edge step's choice of face; the side step lays the pair.** A kit in `data/props/wall_kits.json`
may name an inside partner (`inside`) of its own base, and the two rows list the same pieces, windows, halves, shares and variants; the side step stops naming the kit otherwise. A face without a roof is always an outer face and keeps no partner, and a face of rock
keeps its rock. A hand's kit comes first, even on a street; otherwise a room's own kit comes only from the hand and its own words give only a look or the outer kit. Against the open air, a court or street, or a room of another building the edge step writes the kit on the outer face and
the partner on the room's own face; between two roofed rooms each face shows its own partner, whatever the house; a split way shows the outer kit on its far side. A room whose own words or hand state another wall keeps it on its inner face, as does a face that keeps its own wear on a wall another owns (a cave, a roofed room of another house or another pair); a face that is not walled keeps none unless its hand gives one, and own words naming marble, dressed stone, hewn rock or brick keep the outer kit. The side step lays the outer face as the standing wall and the partner as its `kit_lining` veneer from
the wall's own module in each bay with the owner's face and index, a blind or bare face closing both, and treats a kit and its inside partner as one wall only as that pair's own pieces.
Between a room the cave shell draws and a built room of the same frame no kit of hewn stone stands on the cave's face (fact side.rock_side): step `7` names that face in the edge table, the cave's rock draws it and closes round the way's arch,
and the built room keeps its own wall, gate and corner posts. At a door the built gate stands only where its kit's own leaf fits it.
The cave's rock also draws the face of a cave room whose words tell of worked walls; only in a frame that `hewn_kept` of `data/cave_shell_pilot.json` names does such a room keep its hewn stone. Words tell of worked walls where they make the walls smooth, or where, not calling them rough, dwarves built the room and its words state what the walls are of or put ornament on them.
A way only one cave room has, into the cave room right across that side, opens into it, unless that cave has an exit of its own on the same side to another room or to one the map does not know; then it stays shut. A shut way, a hidden way only one of the two caves has, and a way that leads elsewhere while another cave lies right across its side end in the dark 1.2 units before the side, rock standing between the two caves (fact shell.side_end).
*Held by* `tests/test_wall_inside_partner.py`, `tests/test_edges_kits.py`, `tests/test_side_kits.py`, `tests/test_one_wall_a_side.py`,
`tests/test_wall_kits.py`, `tests/test_rock_sides.py`, `tests/test_cave_shell_ways.py`, `tests/test_cave_shell.py`.
*From* 0174, FIX.2246, FEAT.932.

**5.13 A roofed house wears as much of its roof as its own words leave.** The state is one of whole, holed, half and gone (fact house.roof_state; data/vocab/room_words.json kit_house.ROOF_HOLED, ROOF_HALF, ROOF_GONE), read from the room's own description: never a smoke hole, a roof that could
collapse, a negation, or another building seen from the room. A hand row `roof_state` stands first; the hand word `unknown` says the roof cannot be read from the words (a skylight, a hole in the ceiling, an open side): the room's baked roof is then empty and no drawn house changes. A house takes the worst state of its rooms. Holed and half are cut into the roof of its plot house or its town's crown. A house whose roof is gone is a named ruin (fact house.ruin):
its building cluster and lid are dropped and its walls stay, as for a name that says ruin. A house half open that no plan can show yet keeps its lid, and a ruin whose words still see its roof or ceiling keeps the roofed design. The room's sky, indoors, rain, light and sound facts keep their owners.
*Held by* `tests/test_kit_house.py`, `tests/test_broken_roofs.py`.
*From* FIX.1526, FEAT.633.

**5.14 A place's own house kit is a row of data.** `places` in `data/props/wall_kits.json` names, for a space, the kit that stands in for a roofed people's kit there and in every space inside it. The nearest space with a row decides, and an empty row keeps
the people's kit. It is applied last: a hand's kit, an open room (whose street walls only `streets` below dresses), hewn rock, another people's kit and a room whose own words name another material stay as they are; a material that was only derived gives way, and wood in the room's own words is the
lining of a kit with an inside partner. But a home (a room whose own terrain is INDOORS; the rooms of a larger building, terrain CITY, stay white) whose own words say that it or its walls are built of wood or of living branches stands in wood outside too: the room must name the material itself (stated or described, never derived) and its description must say it is built of it
(`data/vocab/room_words.json` material_rule.BUILT_OF_WOOD); panels, a growth over the wall, a colour or furniture do not count. The house decides as one, by the building or space whose wear is voted (fact wall.wears): the vote must be wood and more than half of its rooms must say so, so one wooden room never turns a white house.
The house of a legend's home seen from the street asks the same rules. No code names a place. What the people's kit decides by its name (ruins, gates, battlements) a place's kit takes from `wall_kits.people_kit()`; a kit with a battlement of its own (`PIECES` in `bake/side_pieces/battlements.py`) stands that one.
A row may be a name instead: it takes that set of `stand_ins`, so many forts share one set and each is one short line. A set with `open` also stands under the open sky, in yards and on wall walks, and a wall walk with no wall facts takes its kit (`battlements.placed_kits()`). A kit with `rough` takes rooms of rough stone too.
`streets` is the one row a town's own space has for its walls. It dresses a wall of a room of that space only, never one of a space inside it (a dungeon, a warehouse, a yard): the closed stone side of an open room that something built stands behind (`kit_face.room_face`, cause `building`: a roofed room across the side, or the town's own wall, `town`), and the walls of the roofed buildings themselves, the wall one owns in a paired edge and its lone wall (`kit_face.read_owner()`, `one_wall()`); never a door, gap or opening.
A row names `kits`: a people's kit to `{house, wall}`; `houses`: the rooms of the town's houses whose street walls may carry windows; `keeps`: rooms whose walls stay as they are (the river gates). A side with one of the `houses` rooms across it (or itself one) wears `house`, the kit whose detail piece is a window; every other such side, the town's own wall, a stable, a gate, rock
or a building the row does not name, wears `wall`, whose pieces carry no window, in the stone of the town's wall where the two meet. Both kits lay the square street gate. A town with no row keeps the people's kit.
The same guards as `places` apply (a hand's kit, hewn rock, another people's kit, a room whose own words name another material). Nothing else reads the row: the found tool's twin (`tools/found_gd/edges/kit_face.gd`) takes a room's kit from its own words alone and reads neither `places` nor `streets`.
`returns` is how a town closes the rest of a street's side beside its way (the stretch past the ways of a side, `side_frames.rests()`), where no room's own kit dresses it: the plain wall of the row's `kit`, in the colours most of that kit's own walls on the storey wear (`side_frames.town_face()`). A face with a kit keeps the stretch to itself, and a stretch the edge table states open (its own `open_by` in `runs_a` / `runs_b`, by the room across, else its face's own closure: the waterfront, the sea) stays open, `side_frames.stated_open()`. So does the stretch two rooms of one open place share, two parts of one named square or a quay and the street that sees it (`side_frames.one_open_place()`, in any town), and a park keeps its hedge and a palisade its logs there. `low` names, by side key, the stretches that stay a parapet (a park's edge) and their height; `open` the ways nothing stands beside (a pier's end where a ship lies, the way into a village off a street). A ship's row names only the ways off its decks: the client's own bulwark closes that side beside the gangway (`MapRoomView.build_vessel_rails()`). A town with no row keeps the terrain's own courses there. A side is drawn as a building's back only where something built stands behind it (`side_compose.building_behind()`); any other bare street side takes what its room's name puts there, else its town's stated low edge, else a fence on a stretch two rooms share and a low field wall elsewhere (`side_compose.unbuilt_front()`). A seam between two frames, an INDOORS yard under the open sky and a kit wall of an unroofed room are no building, and a building's back does not run on round a corner onto its neighbour's side. A roofed room's way past its frame's border is cut in the wall its other open way is cut in (`side_frames.roofed_way()`). The wall beside an arch is of the material its words name, else the low field wall (`side_compose.ARCH_WALLS`).
A room's hand line may state its kit itself (the room field `wall_kit`): the hand's kit wins over every reading, and the room is a walled building whatever its sky (`presentation.walled_building()`): its closed sides stand in the kit, never in field stone or a fence. A kit whose row names the looks it is itself made of (`made_of`: the orc camp's logs are timber, its hides canvas and leather) shows its own pieces where the room says that look, not the plain wall of the look; for any other look the room's material still decides.
A thing the hand stands by `at` lies within 8 of its room's middle; in a room of a great hall (`isles` in `data/cave_shell_pilot.json`) it lies on the hall's own floor instead, inside the `outline` its rock is dug by and out of its isles (`bake/inputs/hall_outline.py`, `tests/test_overlay_check.py`). The layout stops on a line that does not; the game takes the shipped layers as measured there and holds every other layer to the 8.
An old people's set is renewed after these rows are asked (`retired` in the same file, `wall_kits.renewed()`): the room's walls, look and state map it to a modelled kit, and the rules of the section, first match first, name the kit a place or the room's own words call for: Tharbad's town stone for Numenorean work whose room stands in the town's own frame, black, polished and cut rock, plank and post walls.
A room outside that frame but inside the town's spaces keeps its own wear rather than the town stone of its building (`wall_kits.town_stone_beyond()`). Walls of hewn or living rock borrowed from another room of the building answer to that room's words (`wear.lender()`). Dwarven work is left as it is.
A worn, neglected, abandoned, forgotten, defiled or ruined room then draws the same kit's own form (`forms`, `wall_kits.state_form()`), by its own state only and never over a hand's kit.
A cave's great hall stands as high and as wide as its words make it (`data/world/readings/cave_sizes.json`): `roof` raises the hall's `ceiling_rise` where it is the higher (`tools/readings_ceilings.py`) and never lowers one, every room of the hall at the hall's highest and from one base, passage or chamber, whatever its folk (`mesh.own_height()`); `wide` fills the hall's cells (`field.hall_box()`), with 1.5 of rock kept toward a room of another hall and 0.5 elsewhere, and two rooms of one wide hall share a wide way (`field.hall_way()`). A tunnel beside a hall keeps its own width. Beside a built room, a face closes its side above the built ceiling up to the cave's roof, over the ways and wherever the cave's own wall is left out, and a lip of rock goes back from it over the edge of the cave's ceiling (`headed()` and `rock_lid()` in `mesh.py`), so that no gap shows beside or above it.
A lone wall (its record names one room) whose kit has an outside of its own is backed by the kit of the roofed room behind it where one stands there, and by the kit's own outside only where none does (`kit_face.kit_behind()`).
In the cave shell walls the words make of rusted metal are drawn as rust, spread like a named rock to the rooms joined to them (`tone.hollow_of_text()`); rock the words call stained by rust stays rock.
A hall of the pilot's `isles` whose ceiling is told and seen may name a `roof` {`rise`}: its ceiling climbs up to that far over the told height, from its walls to a crown off its middle, in broad planes (`isles.crowned()`), inside its own outline only and in place of any other roof, never on top of one; no rock is raised over its sides into a dark it does not have (`isles.crest()`).
In the cave shell the floor the reading lays is drawn where the shell has its surface (`tone.read_floor_of()`): dust alone lays no earth, and boards the words call rotted away in mud leave mud.
Rock cut by tools is broken into flat, squarish faces, large and small, set back into the rock (`blocks.cut()`, as deep as `Finish.block` of the room's form): nothing comes out into the hollow, so no way narrows. Natural rock, walls of any other material and rooms whose words make their walls smooth (`tone.mark_of_text()`) keep none, also beside a room that has them, and the faces die out by an opening, a way's end, a shaft, a pit and the floor. A frame named in `plain_walls` of `data/cave_shell_pilot.json` (Moria) keeps plain walls.
Natural rock is carved by water and broken by falls (`carved.carve()`, form in `carved_form()` of `bake/shared/carved_rock.c`): bays, hollows, cracks, slabs with edges and dripstones, on its walls and its roof, in every natural cave it fits (fact `shell.worn`, `worn.share()`). Rock whose words call it round or smooth and nowhere rough, basalt's columns, earth, ice, wood and web keep their form, as do the rooms `uncarved` of `data/cave_shell_pilot.json` names. Toward such a room the form runs out over `ROOM_OVER`, but the rock over its roof is carved whole. Doorways, ways' ends, mouths, the openings up and down, the faces of the rock round a bridge and those dressed flat for wall art stay as they are. A wall goes back into the rock by at most half of what stands between it and the next hollow (`carved_volume.solid()`); where that is too thin for the form, the rock stands forward into the hollow instead. Lower than `HEAD` over the ground rock comes in at most `LOW_OUT` before the plain wall, so that a room keeps its floor, and not at all over a way or a room's middle; over that it may hang further out. Plain rock is kept or put back where an eye in the cave would see out between it and the carved rock (`carved_mesh.mended()`); the step stops where a room still shows more than its limit of such looks (`step.unbroken()`), or carved rock bars a way (`step.unblocked()`). What hangs from the roof hangs from the carved one, and what stands at, runs down or hangs on a wall goes back to the carved wall (`carved_volume.Around`, in the game `CaveRoomField.stand_off()`). A hidden way changes nothing that shows before it is found. The carving has no Python twin: without a C compiler the step stops and says so. A dripstone on the floor is drawn and is rock to whoever stands, walks or grows there: one shape (`off_drip()`) tells both (`test_nobody_stands_in_a_dripstone_that_is_drawn`).
A room given the form `worked` (the pilot's `finish`; none has it unless it is named there) keeps its whole rectangle less half a unit on each side: straight upright walls, true corners, a level floor, and one unit of rock between two such rooms, whatever its neighbours' rock does (`worked.py`). A way with nothing in it keeps its width and the room's height. A frame or a leaf stands in an opening as wide and as high as its window all through the wall, square where the leaf is; the wall stands 0.3 deeper into the room from the jamb to 0.6 past it, and two such returns closer than 0.35, or one that close to a corner, are one. A round room keeps its ring and a room its words call narrow its told width. Two reveals are cut round the opening, along its recorded outline (square, round or stepped); under a low roof only up its jambs, and none where 0.10 of stone or less is left over the head (`Doorway.thin`): the jambs are then plain square rock to the roof. The outline is the measured one of its frame's model (`worked_doors.OUTLINES`), scaled to the opening; a round head nothing tells the outline of is a guess, and the step's summary names it. Before the one face a moving slab is hinged on the wall lies flat 0.14 round the opening, and the reveals begin past that. An opening with such a slab that no frame or head of its own shapes is cut as a square throat, 2.80 by 3.45 at the most (`worked_slabs.py`). The slab laps the opening by 0.06, and under walls too low for that by 0.03 over the head, always with 0.02 of air over it; it is 0.48 thick, its back 0.01 off the seat, and a stop on the stone 0.01 to 0.02 outside the throat stands 0.02 deep in a groove of that back, so that no straight look passes the joint; it turns a quarter into the room it stands in about one hinge, whichever room opens it. The floor it sweeps there is kept clear of props once the player knows the way (`kept_clear.gd`). Its turn is looked at every degree, against the rock, the roof, its ribs and the floor; where it does not fit, a built room's own walls close the side, or the floors of the two rooms lie more than 0.30 apart, it gets no seat and the step's summary names the side; where a built room's walls or the floors refuse it, the opening keeps its own width too. Past its wall a room of this form changes no other room's rock (`worked.walled()`). An arched leaf hinged on a worked wall hangs at that wall's face and turns only into its room (`worked_leaves.py`). The game's own arched leaf fits the 2.75 hewn frame alone. For the 2.70 dwarven frame the game draws a leaf of stone cut to the frame's measured outline, 0.25 thick, its back narrower so that it clears the far jamb and the head as it turns (`worked_leaves.profile()`); a leaf of another material there, and the 2.80 old stone frame, each still need one of their own, and a room with such a door is named in the summary. Its walls, roof and bays follow only the ways the tiles draw; a patch has the room as the tiles do, its own opening in it, without a bay that stands in that, and reaches round the whole of such a bay. Its roof (`worked_vaults.py`) springs at 4.30 and stands 5.60 high in a chamber, two crossing barrels, and 3.50 and 4.20 in a passage, one barrel along the way through it; a told height is the crown, and a room above or a low roof brings the spring down first, never under the head of an opening. A foot runs along its walls and a shadow under the spring. Told to have bays (the pilot's `work`: `bays` or `decorated`), it has piers in pairs 8 apart with a rib from one to the other, where both stand on whole wall and clear of every way; `worked_walls.py` leaves out what does not fit, and the shell step's summary names it (`unfit()`), with each floor that has no surface. Told to have `brick`, its walls keep their stone and get the joints of a brick wall cut into them (`brickwork.py`), grooves 0.06 wide and 0.05 deep: whole courses about 0.62 high from over the foot to under the shadow, bricks about 1.6 long, every second course half a brick on, along every stretch of wall at least two bricks long that stands whole; nothing is added to the wall. Across such a stretch the wall parts level for the map. It stands in its named stone, else in hewn rock, without a tint; a floor its words tell lies in the game's own floor material, as in a built room (`laid_floors.py`): the part of the shell's floor inside the room's sides, its openings and height as they are, in a batch of its own. Paved floors follow the people's tiles or the floor picture their place names (`data/culture_floors.json`), at that picture's own scale; a floor no material shows keeps the walls' stone and the summary names it; a room no words tell a floor of keeps the stone too.

A wear state (worn, neglected, abandoned, forgotten, defiled, ruined) changes a room's walls only when its own name or description names damage or decay of its walls, stones, boards or building (`room_words` `STATE_*`, `words.damage_said()`). A sentence about another building, about what stands off to one side, or about a floor, paving or a pit wears no wall (`STATE_APART`). The roofed rooms of one building wear one kit family, voted by the walls their own words state (`wear.renewal()`, `building_vote()`); hand kits, rows of a town, linings, rooms cut in rock and a room whose words state another material stay. A side with no exit that faces outdoors, where the words state a window, takes the kit's window panel (`words.windows_said()`, `kit_face.window_stated()`; a row's `glazed` names the panel of a kit whose own details are blind): the sides the sentence names, and none elsewhere when they cannot take one; with no side named, one window lays on the first such side (west, north, east, south), windows on all of them but one, and only words of a window in every wall on all, so no plain wall tells where a hidden way is. A built place whose rooms name one stone gives it to the rooms that name none (`wear.place_words()`, a row marked `place`).

*Held by* `tests/test_wall_wear.py`, `tests/test_layout_facts.py`, `tests/test_edges_kits.py`, `tests/test_battlements.py`, `tests/test_retired_kits.py`, `tests/test_state_forms.py`, `tests/test_shell_read_floors.py`, and for `streets` `test_wall_wear.AStreetsWallWearsTheTownsKit`, `test_edges_kits.AStreetsWallByWhatStandsBehindIt`, `tests/test_tharbad_street_edges.py` (the emitted edges of the real town and of the spaces inside it), and for a hand line `tests/test_hand_wall_kits_baked.py`, and for `returns` `tests/test_town_returns.py`.
*From* 0174, FEAT.407, FEAT.753, MAPEDIT.1809, MAPEDIT.1810.

**5.15 A window stands only where there is open air before it.** What stands before a stretch of wall is one fact
(wall.stands_before, `bake/inputs/open_air.py`): another closed room, rock, raised earth, the town's wall or a lane's house within three units,
judged at the window's own height over the whole three units. A wall between a closed room and an open one is asked from the closed room; a yard's own wall from the yard. The side step lays the same kit's plain wall there and the edge step names the plot house whose wall is blank there;
neither has a rule of its own. Three units, because everything that blocks a window stands within 2.2 (touching, or the town's wall outside its
rooms) and the next thing out is an alley of 3.3 a player walks. A gallery, a balcony or a window the rooms' own words give is air. The rule never
reads ways or secrets, so no window tells of a hidden one. The one window that looks at exits is the stated window of rule 5.14, which leaves a plain wall among a room's sides without exit unless its words put a window in every wall.
*Held by* `tests/test_open_air.py`; `tools/windows_census.py` measures the baked windows.
*From* FIX.1638.

**5.16 The ground inside a town slopes only where its space states a hillside.** The `hillside` of a space in `data/overlays/layout_hand.json` gives the height of the town's ground at every point: lines from south to north with a height at each point, straight between the points
and from line to line, in metres over the floor of the storey it names. `bake/inputs/hillside_spec.py` is its one reader. The rooms it names stand on it and their floors slope with it; a room in `ramps` has a sloping floor of its own, a `[y, height]` profile or, for a floor that also turns across, two or more lines as `lines` states them; under a room in `over` the ground runs on. Open ground takes the higher of the slope and the town's own land; where the slope lies below its storey's floor, a ledge under the town, it takes the slope. A wall over a room of a lower storey stands level where the slope beside it lies a storey or more down: that ground is the lower room's. Ground nearer to a floor of the wall's storey with no room under it keeps the slope. A named room states no height of its
own (`elevation`, `instance_grade`): the layout stops on both. The town's land, the floors, the homes' doors, the walls' feet and the storey shown to a walker all follow from the one statement: on a ledge below the storey the slope is measured from, that storey is shown, for the ground is its land. Where one of two rooms stands on the hillside they meet across a side where their
floors do, within `FLOORS_MEET`, whatever their storeys and the word of their exit, and the way between them is the ground itself, no stair; a way up or down over a greater rise, a storey at most, is a stair between them (`bake/layout_py/town_hill.py` `beside`, the ground record's `hb`, which the game reads). A town that states none keeps every byte of its land. No code names a town, a room or a height of one.
Ordinary hillside lanes keep a maximum grade of 17.5%. On a paired up/down climb where both ramp rooms touch one cell north and one storey down, the trail may descend 8 m per 16 m cell. The floor edges must meet along that trail. Terrain profiles can rise to 184 m while room ramps retain their 46 m height limit.
*Held by* `tests/test_hillside.py`, `tests/test_way_placement.py`, `tests/test_hand_exits_meet.py`, `tests/test_overlay_check.py`, `tests/town_hillside_smoke.gd`.
*From* FEAT.763, MAPEDIT.1527, MAPEDIT.1808.

**5.17 The words name the way, never the view.** The kind of a way up or down is read from the rooms' sentences. A shape the land has as well (a slope, a climb) does not count in a clause about the distance or the horizon. A walked way with a door in the floor opens
the floor only as wide as its lid (`under_door` in `data/props/way_shapes.json`), in the bake and in the game alike. A hidden lid of planks stays planks when it is found; it is a face of rock only where the room above it is natural rock underground.
*Held by* `tests/test_way_kinds.py`, `tests/test_way_shapes.py`, `tests/test_edges_door_look.py`, `tests/way_openings_smoke.gd`.
*From* FIX.1655, 0504.
*Hand-over.* Steps woken: 3 (door look and doors), 3l and 3r, 5 and 5h, 6c, 6e, 6w, 7k, 7p, 7v, 8 and 8s, 8w (by `bake/edges/door_look.py`, `bake/edges/doors.py`, `bake/shared/way_shape.py`, `bake/ways/kinds.py`, `data/props/way_shapes.json`). Outputs that must stay equal: every room, edge and way whose way has no door in the floor, and every hidden lid that already reads as planks. Outputs that change: the baked door of a walked way under a door (the lid in 1880 above 3306 becomes planks, not a found face of rock) and the opening of that way, now as wide as its lid.

**5.18 A long wall module the ground does not carry is laid again in short pieces where it is stood.** `side_pieces.stand()` does it for every course given its side; no other pass lays it again, and the short piece is of the same model as the long one (`short` and `pairs` in `data/props/side_families.json`).
*Held by* `tests/test_wall_slopes.py`, `tests/test_side_families.py`, `tests/test_side_stones.py`. *From* FIX.1632.

**5.19 A house under a walked roof is a plot house only by name.** A house with an open room over it gets no plot house (`plot_house.walked_over`), unless `walked` in `data/house_kit/plot_houses.json` names one of its rooms.
The row gives the roof (`walkhip` or `walkplanks`), the design's name carries it, and it stands before the roof the room's words ask for. The game draws the walked surface over it from `data/house_kit/roof_walks.json`.
A side whose every room of its storey is in that file gets no wall, gate or parapet: the header says `drop`. The street's own wall below keeps its pieces,
but a one-way way that arrives on it from such a roof (a climb or a fall down) draws no opening there: the face is plain closed wall (`split_way.from_walked_roof`).
*Held by* `test_roof_walk.RoofWalkTest.test_the_kit_roof_lies_under_the_walk`, `test_roof_walk.RoofWalkTest.test_a_one_way_arriving_from_a_roof_is_closed_wall_at_street_level` and `test_side_frames.Frames.test_a_walked_roof_has_no_wall_and_its_neighbour_keeps_its_own`.
*From* FEAT.692, the user's layout of 2026-12-21.

**5.20 A city in a wood stands on grass.** A space with three or more CITY rooms and more FOREST than CITY rooms is a city in a wood (`bake/shared/wood_city.py`). Its CITY rooms are laid as FIELD: no cobbles, no town sides, no ring.
A room whose name says gate, bridge, tower, platform, hall, talan or flet stays built; the top of a wall is grass. The room rules and the side step both ask this one module, `found` its mirror in `place_floor.gd`. No code names a place.
*Held by* `tests/test_laid_floors.py`, `tests/test_city_ring.py`.
*From* 0505, FEAT.751.

**5.21 A flet of the city's kit gets no canopy.** The side step lays no leaves and no limb at the sides of a room listed under `flets` in `data/house_kit/mallorn_frames.json`: the game draws its deck, arms and rail.
The side files name such a side as held, reason `flet`; a room up a tree that is not listed and has no canopy still stops the bake.
Where the flet's `rail` is `screen`, the city's screen is the wall of its sides, and a way's door hangs in it (`aloft_tree.screened_flets()`).
*Held by* `tests/test_aloft_tree.py`, `tests/test_side_frames.py`, `tests/test_side_holds.py`, `tests/test_leaf_seat.py`.
*From* 0505, FEAT.751.

**5.22 A room that a dressed city draws itself gets no side pieces.** The side step lays nothing on the sides of a room listed under `laid` in `data/house_kit/mallorn_frames.json` (a gate's lane through the city's wall, the bridge before it): floor, walls, gate and rails are parts of the city.
The ground listed under `clear` there (the strip of the room behind the gate that the lane's inner end takes) carries no tree, bush or prop: the room's dressing and its props keep off it as off a stairwell (`KeptClear.of`).
*Held by* `tests/test_aloft_tree.py`, `tests/test_lorien_city.py`, `tests/mallorn_city_smoke.gd`.
*From* 0505, FEAT.751.

**5.23 A side that faces an outer crown's cell is the crown's.** A closed side of a room with nobody across, whose line lies along the cell a crown fills (`bake/side_pieces/crown_cells.py`), gets no pieces, on the open land and in a town's or city's frame alike: the crown walls its cell itself. The side files name it as held, reason `crown`.
*Held by* `tests/test_side_pieces.py`, `tests/test_side_frames.py`, `tests/test_side_holds.py`.
*From* FEAT.692, the Tharbad streets of 2026-12-24.

**5.24 A way's window stands where its two rooms meet, or in the middle of its own side.** The rooms meet where the neighbour reaches past the side's line by more than `TOUCHING` (`way_sides.py`): a room that lies inside its neighbour with the far edges level shares no stretch. A portal's `hand_front.along` moves the window of its face, except where a gate stands before the house (`gated`): there it places the house alone. In a built wall (`side_kit`) the hand's place holds only while the whole opening stays on the stretch the two rooms share; else the window stands in the middle of that stretch, where the wall is cut (`hand_holds()`).
*Held by* `tests/test_edges_sides.py`, `tests/test_way_window_gates.py`.
*From* FEAT.633, the bake of 2026-12-25.

**5.25 A rail stands on the floor that carries it.** A rail or a low wall on a side of a room's floor keeps that floor and its own height across a
drop; it never grows down to land read across the edge (`side_kits.rail_seats()`). The elven low wall also stands on open land and follows that
land down, so a room's floor carries it only where a room of a lower storey lies under that floor beside the module
(`piece_footing.over_lower()`).
*Held by* `tests/test_side_kits.py`.
*From* MAPEDIT.1567, MAPEDIT.1808.

**5.26 A stream in a place is a stream, and its bank is the ground beside it.** Water rooms of a town, a wood or another place get a winding
course with a bed, a level under the floors beside it and a drawn bank, never a full square of water (`frame_course.py`). A pond, a cove or a
swamp gets a wandering shore the same way and stays still water behind a bank of its own, which the sea does not cross; a flooded hall that
somebody built keeps its water from wall to wall. A dry room a hand states as a beach has no floor plate:
its sand is the place's own land, falls to the water in a curved line and runs out over the ground beside it. A bridge whose words
ask for a stream has one under its deck. The course ends rounded before dry ground; at a cliff it falls only where lower water lies in reach.
What stands on a stream's side has its foot on the drawn bank, and past the brink of a storey's drop on the ground below, never in the air.
Level ground that a wall or a house of a hillside needs wins over the bank, and the bank never falls onto the floor of a room below. A
bridge's own stream in the open land that lost every point under the deck is laid again in its closed bed (`bridges_under.py`).
*Held by* `tests/test_frame_course.py`, `tests/test_frame_land.py`, `tests/test_hillside.py`, `tests/test_frame_water_baked.py`, `tests/test_bridges_under.py`, and the
checks `frame_water` and `bridge_water` in the bake.
*From* MAPEDIT.1818, MAPEDIT.1819, MAPEDIT.1823, MAPEDIT.1841.

**5.27 A side a hand leaves open gets no guessed course.** A side set to "none" under `boundaries` in `data/overlays/layout_hand.json` is open
(`side_hand.hand_open()`): a way there gets no course that only the terrain or the neighbouring sides suggest. A covered way, a way with a
door, a side whose words name a course and a way through a kit wall keep theirs.
*Held by* `tests/test_side_compose.py`, `tests/test_side_kits.py`.
*From* MAPEDIT.1825, MAPEDIT.1827.

**5.28 A line of the hand on a town's edge is what stands there.** Where a line of `data/overlays/sides_hand.json` names a closed side of a
town's outer edge, that course is laid on the whole side, also on the part past the room across, where the town would else lay its own wall.
*Held by* `tests/test_side_compose.py`.
*From* FIX.2471.

**5.29 Water has one direction.** Every pass that sets a level of water takes the course from `water_course.map_course()`, over every room
of water of the map: the FLOW and FALL flags, then the words, then the single lines between them.
*Held by* `tests/test_water_direction.py`. *From* 0033.

**5.30 Water has one level, decided before the planes.** `room_reaches()` sets each reach's level: banks, falls, the sea, and the course run
down. A reach stands at most `BANK_UNDER` under the lowest bank room of its rooms, however far that takes it down: the rooms sharing a side,
a cell away, or diagonal with water between them. The course carries that level downstream. Where the water already stood higher downstream,
it is run down only where no walked way, way down or bank that holds would break; a floor the hand holds and the sea keep their levels.
The planes read it from water.json and move no water: land and rooms solve beside it.
*Held by* `tests/test_water_direction.py`, `tests/test_river_valley.py`. *From* 0033.

**5.31 The height solve lets water down last.** After the areas, the canyons and the story have moved the land, each water room of a window is
let down again under its banks, without taking a guarantee or a walked step that holds over its limit, and the channel is cut once more.
*Held by* `tests/test_water_direction.py`. *From* 0033.

**5.32 No land rises for a river.** A dry room or walked ground beside a river keeps its floor or comes down, never up: the area solve, the
planes and the mountains' river banks raise none of it for the water. The sea's shore still stands over the sea. A walk to the lowered water
brings the land down only as far as the walk's limit needs. A room that stood over its water is not let down under the level plus
`BANK_UNDER`. The bank, ground nobody walks, may rise.
*Held by* `tests/test_river_valley.py`, `tests/test_area_water.py`, `tests/test_mountain_banks.py`, `tests/test_shores.py`. *From* 0033.

## 6. Edits made by hand

**6.1 An edit counts everywhere right after it is made.** A place, a size, a frame or a space that a person gives stands in one file,
`data/overlays/layout_hand.json`. Every step, every check and the game read the same layers in the same order: `DEFAULTS` in
`bake/shared/overlay_defaults.py`, equal to `MapOverlay.DEFAULTS`. The file of the retired layout editor, `data/world_overlay.json`, is no
layer.
*Held in part by* `test_layout_layers.OneList`, `test_layout_layers.AMoveInTheHandLayer`; the readers of ground kinds and floors by review
until BAKE.147 is done. *From* 0526, 0529.

**6.2 An edit that cannot be applied is reported,** with its room and the reason. It never disappears without a word.
*Held in part by* the check `hand_receipts` of step `8y`, which stops the bake; `test_hand_receipts_baked.HandReceiptsBaked` tries its rule. *From* 0526,
FIX.832.

**6.3 A small edit has no way of its own.** One moved room or portal goes through the same code as every other change. It is fast because of part 3.
*Held by* review. *From* 0526.

**6.4 A hand row says only what something reads.** A key nothing reads stops the bake, with the row, the room and the key; it is not left out.
The same holds for a list at the top of the file whose name nothing reads.
*Held in part by* `tests/test_play_zones.py` and `tests/test_open_floors.py`, for the rows of `play_zones_hand.json`; other hand files by review.
*From* 0618.

**6.5 A floor the hand draws is checked where the room is drawn.** The outline an `open_floors` row gives is the line a body's centre may reach.
Clearance is judged in map units, never in room units, because 16 room units span every room whatever its size. A floor that the game
would pass over, or that does not meet the open floor of a room beside it, stops the bake. Rooms that lie apart are not compared. Without a row no file changes.
*Held by* `tests/test_open_floors.py`. *From* 0618.

## 7. Checks of the finished world

**7.1 A check reads the finished files,** opened as the game opens them, and measures there. The rule and its numbers come from their owner (5.9). A
check never keeps its own copy of a rule or a number.
*Held by* review. *From* 0212.

**7.2 A check stands right behind the last step that writes what it reads.** A fault then costs minutes and not the whole bake.
`STAGES` in `bake/verification/checks.py` names the step of every check. Step `10` reads the earlier verdicts back; a missing one, or one of other files, fails.
*Held by* `test_verify_pieces.Table`, `test_verify_pieces.Stages`, `test_bake_recipe.ReleaseDryRun`, and review for a new check's place. *From* 0526.

**7.3 A kept verdict follows part 4,** like every other result.
*Held by* `test_verify_pieces.Verdicts`, `test_verify_pieces.SheetRecord`, `test_verify_pieces.Stages`. *From* 0472.

**7.4 No exception for a whole kind** of room, space or side. An exception is a row with a room and a reason, and the check counts and names what it
leaves out.
*Held by* review. *From* 0526.

**7.5 A check guards a rule, not today's numbers.** Counts are reported. Only a broken rule stops the bake.
*Held in part by* `test_count_bands.Declared`: every check says whether it is a rule or a count. That a count never stops, by review until
FIX.737 is done. *From* 0518.

## 8. How to change a step

1. Read its line in part 9 and its section in [the step page](../current/bake-steps.md), and print its contract with
   `python3 -m bake.tools.step_contract TAG`.
2. Write into the ticket which steps the change wakes and what that costs. `python3 -m bake.needs` names the steps, in a worktree that
   `tools/worktree_setup.sh` has prepared.
3. Prove it without a bake: run the changed part on the files of a kept bake, in a scratch folder, and compare old and new byte by byte. Workers never
   bake (0515).
4. Change everything that belongs together in one branch: code, the row in the recipe, `bake/folders.json`, the tests, the facts registry, the step's
   section, and here its line in part 9 and what is no longer true in part 10.
5. Hand over with three lists: the steps that run once, the outputs that must stay equal, and the outputs that change, with the reason.
6. After the bake that carries it, compare the seconds and the outputs with what you wrote.

A new step needs all of that, and a reason why no existing step can hold the job. A speed-up is not a reason.

## 9. The steps

In the order in which they run. The unit is what the step should calculate one by one. A step that part 10 names under 3.1 and 3.2 still
takes the whole map.

| Step | Its one job | Unit |
|---|---|---|
| `1m` | finds the rooms of every area on the map | area |
| `1r` | puts the committed relief reading into the store | area |
| `2` | turns the words about a room into facts about heights | room |
| `2p` | decides which people built a room | room |
| `props` | decides which props a room gets | room |
| `3l` | lays out where every room stands, without the land | room |
| `1t` | collects the height facts of every area | area |
| `3` | decides what stands on every side of a room: wall, opening, door or way | side |
| `3r` | decides the facts of a room that the game reads: sky, ground, ways | room |
| `3y` | judges the edges and the doors and stops the bake on a fault | check |
| `5h` | solves the height of every room and lays the coarse land | room |
| `5` | lays the land on those heights: water, cliffs, and the floors in the ground (the deck of a room up a tree is a fixed floor and lays no ground: the land under it is the land round it, and the deck stands 2.0 over the highest land under its whole rect and 1.2 over its ladder's lower room, raised once on the finished surface by `bake/land/aloft_deck.py`, joined decks together and from the bottom up, so a ladder that starts on another deck counts that deck's raised floor; the planes stage keeps the land of its cells as the raise measured it, a neighbour's wall in words is not laid in there (a stated non-walked rise beside a deck cell stands in the neighbour's own cell, capped at `blade_census.BLADE_DROP`, and a side only partly along a platform gets the capped form as a whole), and keeps the floors at its ladder's foot; `aloft_decks` checks both heights on the finished files; a building entered off that deck stands on that land, its way in at the deck: `bake/planes/aloft_fronts.py`; a bridge drawn as a model stands `settle.model_floor()` over the rooms below it, the model's hang `walk.under` of `data/props/imported_pieces.json` and the game's seat `MODEL_SEAT` counted, raised by `deck_floor.deck_floor()`, read back by the rule check `deck_headroom`, which counts and names the bridges of `settle.MODEL_KEPT`, each a room with its reason (7.4), left out of both) | tile |
| `6e` | answers the sides that step 3 left open because they depend on the land | side |
| `6c` | names the rooms and frames that belong to a cave shell | cave |
| `6w` | decides how every way climbs on the land and where it ends | room |
| `7` | puts the answers of `6e` into the edge table and the side plan | side |
| `7p` | paints the paths and the wet ground, each secret way apart | tile |
| `7v` | decides which ways have a gate | way |
| `7c` | decides ground cover and the bounds of planted rows in shared cells | tile |
| `7y` | judges the finished land and stops the bake on a fault | check |
| `7s` | places every wall, fence, front and cliff side | side |
| `7sy` | judges the sides and what stands on the land, and stops the bake on a fault; `bridge_water` stops it where a bridge in a place has lost the stream its words ask for, and only names a bridge over a dry ravine | check |
| `7k` | makes the cave shells and the play zones | cave |
| `7ky` | judges the cave shells and stops the bake on a fault | check |
| `8s` | seats every way on the finished land and fixes its heights | room |
| `8w` | writes the ways as one file for the game, and the hand receipts | file |
| `8` | finds the last place of every space and lays the layout out for the game | space |
| `8p` | finds the floor of each outdoor land room that people can stand on, out to its edges, from the final heights, over the room as the layout draws it (no earlier step can hold it: `8` decides where a room is drawn and how large) | room |
| `8o` | lists who draws the ground at every point | cell |
| `8i` | makes the small pictures that the land shader reads | tile |
| `8x` | writes the layout as one file for the game | file |
| `8y` | judges the ways, the hand edits and the layout, and stops the bake on a fault | check |
| `8g` | draws the ground and cover pictures for the far view, in Godot | picture |
| `8f` | draws the land in Godot, far and near, using 7c’s shared plot bounds; each near tile a hidden mouth touches once more with all of them found | tile |
| `8n` | writes the near land as place pictures, with the patches the game lays when something is found (a hidden mouth: what its found drawing differs in) | tile |
| `8t` | makes ground, trees and props of every room (a winding stair's opening is cut round in every floor, flat or shaped: the floor fills the corners of its square up to the rim), and the floor numbers of the drawn rooms that need a floor picture (a road, a border, a shore, or a water floor of terrain 4 to 6; a sea bottom needs none), taken from the ground record before any dressing, with the kind the floor is drawn with (a floor the room's words name is CITY on land: the names are the store pieces `room_floor`, put by step 5 from `room_floors.json`, and a changed name wakes that room alone), and without relief, with the open ground, the floor kind and the culture floor of the room (`FloorLook`, shared with the game; false or 0 left out), in Godot | room |
| `8tp` | packs the room tiles that changed | tile |
| `8te` | writes the room tiles as one file | file |
| `8u` | draws where the grounds, roads and shores of a room floor lie, as one small picture | picture |
| `8ue` | writes the floor pictures as one file | file |
| `8c` | packs the side pieces that changed into tiles | tile |
| `8ce` | writes the side tiles as one file | file |
| `8m` | writes the rooms of the map as one table for the game | file |
| `9` | lists every file with what it was made from | file |
| `10` | judges the far view and the list of files, reads every earlier verdict back, and stops the bake on a fault | check |
| `11` | puts the release into `data/world/` | file |
| `12` | sends the release to the store | file |

## 10. Not true yet

Where the code still breaks a rule, as far as the study of every step on 2026-12-21 found it, and the ticket that ends it. The branch that repairs
it deletes the line. Whoever finds another breach adds a line, with a ticket.

| Rule | What is wrong today | Ends with |
|---|---|---|
| 1.1 | `5` also decides houses and sides, `7p` the last heights of the walks and `7c` the ground field; `7s` also writes the rooms' own land | FEAT.586 |
| 1.4 | The layout is laid five times in one bake: once each in `3l`, `6e`, `6w`, `8s` and `8` | BAKE.119 |
| 1.4 | `5` reads the map and fits Arda to it once more after `5h`; the parts of `5` that ask for either become steps of their own | BAKE.153 |
| 1.4 | Steps from `5h` on take the rooms' places from a copy that a Godot tool lays out before the bake (`bake` in `found.json`) | BAKE.133 |
| 1.4 | `8f` makes the three small land pictures of `8i` once more | BAKE.104 |
| 1.5 | Only a test or a tool started by hand reads `8o`'s file, `corridors.bin` of `7p`, `cover.json` of `7c`, `side_ways.json.gz` of `7s`, `ground.bin` of `5h`, and `masses.json` and `unstacked_ups.json` of `5`; `paint_classes.bin` of `5` is opened only to compare its own sum | FEAT.586 |
| 1.6 | `8t` builds the rooms in Godot, although no shader draws there | FEAT.586 |
| 2.4 | Seven switches are read past the door: `MUME_CUTS`, `MUME_PLANES_IN_PROCESS`, `RING_DEBUG`, `SHAPE_LAND_ONLY`, `SIDE_CLOSURE_LIST`, `BAKE_PIECE_CHECK` and `BAKE_PIECE_WORKERS` | FEAT.586 |
| 2.5 | `world.json` and its piece `world_meta` hold the hash of the map and the sum of `found.json` | FEAT.586 |
| 2.5 | `mountain_block` of `5` holds two clocks; `edge_land.inputs` of `6e`, `baked_export` of `8x`, `room_tiles.export` of `8te` and `side_chunk.export` of `8ce` hold positions in the store; the kept verdict `layout_pieces` of `8y` holds the sum of the piece of `8x`, and every kept verdict holds full paths | FEAT.586 |
| 2.5 | `room_tiles.bin` of `8te` holds the sums of the scripts that made it | BAKE.104 |
| 2.5 | `room_tiles.bin` of `8te` holds the sum of `rooms.var`, by which the game knows that the baked prop list and appearances fit its rooms; the sum belongs in `manifest.json` of step `9` | BAKE.235 |
| 2.5 3.4 | The stored bytes of `frame_storeys` of `7s` depend on how many workers made them; the values and the output files do not | BAKE.243 |
| 2.6 | Ten steps from `7p` to `8t` read files of other steps | FEAT.586 |
| 3.1 3.2 | `1m`, `1r`, `1t`, `3l`, `5h`, `5`, `6e`, `6c`, `6w`, `7`, `7p`, `7c`, `7s`, `8s`, `8`, `8o`, `8g`, `8t` and `8m` work on the whole map, or gather all of it, after a small edit; `props` does after a change of the map | BAKE.109 |
| 3.3 | `world_edges`, `surface_doc`, `world_meta`, `surface_inputs` and the two of `heights_objects` are documents about the whole map, each in one piece | FEAT.586 |
| 3.5 | The passes of step 5 after its tiles run over the whole map, on one core | BAKE.164 |
| 3.7 | `6e`, `6c`, `7p`, `7c`, `7s`, `8i`, `8tp` and `8c` have no test of their own, only the rehearsal bake, whose differences warn; `8t` has neither | FEAT.586 |
| 4.1 | The list of model sizes a side piece of `7s` keeps depends on what its worker laid before it: `side_kits.bounds()` hands a read on only once | BAKE.242 |
| 4.2 | A change of one table row that any room read makes all rooms of `8t` again: which rows a room reads is not kept per room | BAKE.190 |
| 4.2 | Shaders and `run.sh` count by their bytes: a comment in a shader wakes `8f`, one in `run.sh` wakes `8g`, `8f` and `8t` | FEAT.586 |
| 4.2 | One sum over 14 tables, the box and the land's shape stands in every side of `7s`: a change of one makes all sides again | FEAT.586 |
| 4.2 | `8` is woken by 55 files and opens 24 of them; for the other steps the next bake tells | PERF.196 |
| 4.2 | `8g` is woken by 67 scripts and 23 tables, though it draws with a few of them | BAKE.104 |
| 4.2 | `8g` and `8t` are woken by `data/world_overlay.json`, the retired editor's file, which no step reads | PERF.196 |
| 4.3 | Five older keys still hold a number raised by hand beside the check of their code. It decides nothing; the test names them | FEAT.586 |
| 4.3 | One index of the store, of the rooms in a space and in a frame, is made again after a change of its code only when somebody raises its `index_version`; the test names it | FEAT.586 |
| 4.6 | The height data, the floor shifts, the bake calls and the surface state have caches with rules of their own | FEAT.586 |
| 4.8 | Kinds that nobody writes any more stay in the store | BAKE.139 |
| 5.1 | The library module `story_cache` imports `bake_inputs`, which belongs to the runner | FEAT.586 |
| 5.3 | Two modules still import a tool; the test names them | FEAT.586 |
| 5.4 | Five modules still edit the search path; the test names them | FEAT.586 |
| 6.2 | 59 of the 77 fields that a room's hand line may carry end the bake without an answer (`open` in `ROOM_FIELD_ANSWERS`) | FIX.832 |
| 7.2 | No check judges what `3l` and `3r` decide, and the game opens a release only after step `11` | FEAT.709 |
| 7.5 | 19 counts still stop `7y` when they pass a number, and one stops `props` | FIX.737 |

## Decisions behind the rules

[0019](../adr/0019-remove-bug-class-at-source.md) one way, the old one deleted ·
[0055](../adr/0055-never-drop-data.md) data is kept ·
[0212](../adr/0212-a-fact-the-player-sees-has-one-writer-the-registry-names-it.md) one owner of a fact ·
[0350](../adr/0350-the-far-tiles-redraw-only-where-the-bytes-their-shader-samples-changed.md) the far view ·
[0458](../adr/0458-the-bake-is-a-chain-of-single-python-steps-each-in-its-own-folder-told.md) steps and folders ·
[0459](../adr/0459-each-bake-step-owns-a-code-folder-and-a-kept-result-is-keyed-by-the-co.md) code that ran ·
[0460](../adr/0460-data-is-never-code-in-a-key-rooms-arrive-as-pieces-tables-stand-beside.md) data in a key ·
[0461](../adr/0461-the-edge-step-is-python-edges-are-pieces-of-the-store-with-one-writer.md) edges ·
[0462](../adr/0462-found-json-is-authored-before-the-bake-read-through-one-accessor-and-k.md) the found layer ·
[0464](../adr/0464-the-game-reads-the-bake-as-godot-binaries-twins-row-files-and-packed-c.md) files for the game ·
[0466](../adr/0466-heights-sit-on-a-1-1024-grid-every-solve-starts-clean-and-stops-by-con.md) heights ·
[0467](../adr/0467-land-tiles-are-8-cells-and-pure-planes-tiles-are-16-cells-chained-in-a.md) land tiles ·
[0472](../adr/0472-bake-results-live-in-one-local-piece-store-a-kept-result-is-keyed-by-e.md) the store ·
[0515](../adr/0515-sessions-code-one-coordinator-bakes-and-lands-in-batches-bakes-run-at.md) who bakes ·
[0518](../adr/0518-tests-guard-rules-counts-only-report-and-a-ratchet-rises-only-by-the-u.md) tests and checks ·
[0523](../adr/0523-step-7-lays-the-land-no-second-time-ledges-stand-on-the-cliff-not-in-t.md) the land is laid once ·
[0525](../adr/0525-a-kept-bake-result-is-renewed-by-the-code-and-data-that-make-it-never.md) kept results ·
[0526](../adr/0526-the-rules-for-bake-steps-and-bake-code-stand-on-one-page-each-with-its.md) this page ·
[0529](../adr/0529-a-place-given-by-hand-stands-in-one-file-the-hand-layer-the-retired-la.md) one file for a place given by hand
