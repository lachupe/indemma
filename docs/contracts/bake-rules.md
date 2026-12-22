---
status: current
checked: 2026-12-22
---
# The rules of the bake

Read this page before you change code under `bake/`, a step's row in `bake/recipe.py`, or a file the bake writes. The rules
are exact, and this page owns them. Where another page says something else, this one holds.

- **Held by** says what stops a breach. A name like `test_step_folders.Declared` is a test: `python3 -m unittest
  tests.test_step_folders.Declared`. "The runner" is `bake/step_folders.py`: it stops the bake and names the file. "Review"
  means that no program sees it, so the reviewer asks for it by its number.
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
one job stands in [the table of the steps](#9-the-steps). It does nothing else.
*Held by* `test_step_folders.Declared.test_every_checked_step_declares_its_reads_and_writes`,
`test_bake_recipe.ReleaseDryRun.test_every_steps_code_is_there`, `test_bake_rules_page.Steps`. *From* 0458.

**1.2 Data goes forward only.** A step reads what earlier steps of the same bake wrote. It never reads a later step, and never the
last release in `data/world/`. Of the bake before it may read only its own pieces, to use them again (part 4).
*Held by* `test_step_folders.Declared.test_every_kind_and_file_a_step_reads_from_a_step_is_written_by_an_earlier_one`,
`test_step_folders.NoGuessedReleasePaths`, the runner. *From* 0458, 0461.

**1.3 One writer.** Exactly one step writes a file or a kind of piece. A wrong result is corrected in the step that writes it, never
by a later one.
*Held by* `test_step_folders.Declared.test_every_store_kind_has_one_writing_step`, `test_piece_store.Store.test_one_owner_a_kind`,
the store; for files review. *From* 0472, 0523.

**1.4 Each job once.** No second pass over the same work, no second layout of the same state, no copy of a result under another name.
If two steps need the same answer, the earlier one writes it and the later one reads it.
*Held by* review. *From* 0526.

**1.5 No result without a reader.** A step writes only what a later step, its own next run, the game or the release check reads. When the
last reader goes, the result goes in the same branch. This is about what the bake calculates. What was read from the map and the texts is
data, and it is kept even when nothing draws it yet.
*Held by* review. *From* 0055, 0526.

**1.6 Steps are Python.** Godot makes a result only in `8g`, `8f` and `8t`, because the game's own shaders or scene code make it there.
One more needs the user's word. Godot hands its result to its Python driver and never writes the store.
*Held by* `test_bake_rules_page.Steps.test_godot_starts_only_where_the_page_says`. *From* 0458, 0526.

**1.7 A step can stop at any moment and go on.** Finished units are saved and stay saved. One step can be run alone, without the
steps before it, when their results are kept.
*Held by* `test_dirty.StoppedRun`, `test_dirty.DirtySet.test_a_stopped_run_keeps_its_checkpoint_and_the_next_extends_it`,
`test_step_folders.TryAll`. *From* 0458.

**1.8 A step fails loudly.** A missing or broken input stops the bake and names the file or room. Never an empty result, a default or
a guess in its place.
*Held by* `test_found_layer_sum.NoFallback`, the runner for declared files; else review. *From* 0462, 0464.

## 2. What a step may read and write

**2.1 It reads three things.** The files linked into its `in/` folder, the kinds of pieces its row names, and committed files. The
bytes of every committed file it opens are noted, and a change of one wakes the step.
*Held by* the runner, `test_step_folders.Runner`, `test_step_ran_keys.RanKeys`. *From* 0458, 0460.

**2.2 The map and the hand layers are declared.** They are big and change every day, so they do not count as whole files. The step reads
them as pieces of the bake's begin (`room`, `exit`, `entry`), or its row names the file, or `<file>#<part>` when it uses few fields
of it. The step that opens the file declares it, not a step that profits from it.
*Held by* the runner (FIX.1402). *From* 0460.

**2.3 It writes three things.** `out/` with exactly the files its row names, `tmp/` for scratch, and the kinds its row names. Nothing under
`data/`, nothing in another step's folder. Only step 11 writes into `data/world/`.
*Held by* the runner, `test_step_folders.Runner`. *From* 0458.

**2.4 Switches have one door.** An environment switch is read only through `bake.shared.common.env()` and stands in `manifest.KNOBS`. If it
can change a result, a change of it wakes every step. If it stands in `RUN_KNOBS` (workers, traces), it must not change one byte.
*Held by* `test_bake_knobs.OneReader`; for the bytes review. *From* 0458.

**2.5 A result holds no trace of its run.** No time, folder, machine, number of workers or process in a piece or a file.
*Held by* `test_bake_manifest.RecipeInputOnly.test_world_json_has_no_clock`, `test_stored_input_stamps.StoredInputStamps`; else review.
*From* 0472.

**2.6 Between steps, results are pieces.** Files are made for the game, in a binary form it can load whole or in parts, and an exporter whose
pieces did not change writes nothing. A step that reads another step's file today may not add one more. The steps that check, list, place
or send the finished files are free of this.
*Held by* `test_bake_rules_page.FilesBetweenSteps` (the numbers only fall). *From* 0458, 0464.

## 3. How a step calculates

**3.1 It is told what changed.** The step asks the store what changed since its own last run (`bake/shared/dirty.py`,
`bake/inputs/transform.py`) and starts there. It never walks the whole map to find out that nothing changed.
*Held by* `test_dirty.TransformerSkip`; else review. *From* 0458.

**3.2 It calculates only what the change reaches.** A unit knows what it read, neighbours and missing things included, and the next run takes
only units whose reads changed. Work on the whole map needs a reason: the answer truly depends on the whole map. The reason and its seconds
stand in the step's section of [the step page](../current/bake-steps.md).
*Held by* `test_transform_rules.Rules`; the reason by review. *From* 0458.

**3.3 An equal result moves nothing.** A result with the same bytes leaves the kept one alone, and no later step wakes. So one unit is one
piece: one room, side, way, tile or cave. No piece holds a document about the whole map, because every change would change it.
*Held by* `test_piece_store.Store.test_an_equal_put_moves_no_seq`; the size of a piece by review. *From* 0472, 0526.

**3.4 Same input, same bytes.** Cold or warm, one worker or eight, in any order. A calculation takes no first guess from the last bake, and
heights are rounded only by `solver.on_grid()`.
*Held by* `test_transform_rules.Rules.test_cold_equals_the_whole_map_run`, `test_piece_runner.Runner.test_values_in_order_any_workers`,
`test_bake_speedups.SurfaceWorkers`, `test_height_grid.OneOwner`. *From* 0466, 0472.

**3.5 Many equal units go to the one pool,** `bake/shared/piece_runner.py`, in small blocks. No pool or thread of its own. The parent only hands
out and collects: what it does itself for every unit is time in which the workers wait.
*Held by* `test_piece_runner.Runner.test_no_bake_module_makes_a_process_pool_of_its_own`,
`test_code_ran.Pools.test_no_fork_pool_outside_the_piece_runner`; else review. *From* 0526.

**3.6 The log tells the truth.** Every part longer than five seconds has its own line: its own seconds, the work it really did, and how many
units it calculated and kept. Time of one part never stands under the name of another.
*Held by* review. *From* 0526.

**3.7 An edit gives what a cold run gives.** Every step that calculates by unit has a test on a small made-up map: one edit on a kept store
leaves the same pieces, byte for byte, as a run of the edited map from nothing. To count what was made again is not enough.
*Held by* the step's own test, for instance `test_way_seat.OnlyEqualsWhole`,
`test_room_facts.Step.test_an_edit_on_the_base_store_is_the_cold_run`; that a new step has one, review. *From* 0472.

## 4. When a kept result counts

**4.1 As long as everything that made it is the same:** the code that ran, the values and files it read, its arguments, its switches, and its
row in the recipe.
*Held by* `test_step_ran_keys.RanKeys`, `test_step_folders.TryAll`. *From* 0459, 0472.

**4.2 Nothing else wakes it.** Not a comment, not a file that was only imported, not a row of a table that the unit does not use. Code counts by
file: a file counts as soon as one of its functions ran. So a file holds one subject, and a helper for many steps stays small.
*Held by* `test_step_ran_keys.RanKeys.test_an_edit_of_a_file_the_step_imported_and_never_ran_keeps_it_done`,
`test_code_ran.Sums`; the size of a file by review. *From* 0459, 0525.

**4.3 No judgement by hand keeps a result.** No version number that somebody must raise, no sample of a few tiles, no tolerance, no "this cannot
have changed". The format number of a file the game reads is no such number: it names the layout of the bytes.
*Held by* `test_bake_rules_page.HandKeptNumbers`; else review. *From* 0525.

**4.4 What ran is recorded, not typed.** For Python the run itself notes its code. No run can do that for Godot, so there everything counts that
the step's scripts can reach: the scripts, the data files they name, and for `8f` the shader with all its includes. For `8f` a test names the
scripts that may be among them. A tool that says what a change wakes asks the same keys and has no list of its own.
*Held by* `test_code_ran.Record`, `test_step_folders.FarTilesReach`. *From* 0350, 0459.

**4.5 Data is never code.** A table, a word list or a row about a room is data and stands beside the code in the key. A changed table wakes the step
as data; it never makes the code look new.
*Held by* `test_data_not_code.Ratchets`. *From* 0460.

**4.6 One memory.** What is still good is known by the step's `done.json`, by the store's change numbers and by the key of a piece. No new cache with
rules of its own. A pure calculation with a big result goes through `TaskStore` (`bake/shared/call_cache.py`).
*Held by* review. *From* 0458, 0472.

**4.7 The runner decides nothing about a result.** The modules under `runner` in `bake/folders.json` start, record and store steps. They stand in no
key. A line in them that changes a result would wake nothing, so such a line is a fault.
*Held by* `test_code_sets.Declared.test_the_runner_is_declared_by_no_step`; else review. *From* 0459.

**4.8 A step that stops writing a kind removes it** from the store itself, in the same branch.
*Held by* review. *From* 0472.

## 5. Bake code

**5.1 One folder a step.** `bake/folders.json` puts every module into exactly one folder. Code that one step needs lives in that step's folder. Code
that several need lives in a library, and a library imports only libraries before it in the list.
*Held by* `test_bake_folders.BakeFolders`. *From* 0459.

**5.2 A step uses another step's results, not its code.** It reads the other step's pieces, through the module that step has for its readers. Where
two steps must apply the same rule, the rule stays in one file, in the folder of the step that owns the fact. Each file of another step that a
step imports stands under `imports` in its row of `bake/folders.json`, with the reason. Any other import across folders is a fault.
*Held by* `test_bake_folders.BakeFolders.test_no_import_crosses_a_folder_without_an_allowlist_entry`,
`test_bake_folders.BakeFolders.test_a_step_declares_each_file_of_another_step_it_imports_with_a_reason`. *From* 0459.

**5.3 Bake code imports no tool.** `tools/` may use `bake/`, never the other way round.
*Held by* `test_bake_layering.BakeLayering`. *From* 0458.

**5.4 Importing a module changes nothing.** It changes no other module and no search path (`sys.path`). It may read a small table, but only after
`bake.shared.code_ran` is imported, which notes the read. No star import, and no name of a module that is put together at run time, because the
run cannot note what such a line used.
*Held by* `test_bake_import_contracts`, `test_bake_folders.BakeFolders.test_no_star_import_in_bake_code`,
`test_bake_layering.BakeLayering.test_bake_code_leaves_the_search_path_alone`. *From* 0459, 0460.

**5.5 A value kept in memory goes through `code_ran.memo`.** No `lru_cache`, no table of a module that fills while it runs.
*Held by* `test_code_ran.Memos`. *From* 0459.

**5.6 Python that a step starts goes through `bake/shared/step_record.py`,** so that its reads and its code count for the step.
*Held by* `test_step_record_contract.Contract`, `test_bake_import_contracts.PythonStarts`. *From* 0459.

**5.7 One door to the store:** `bake/shared/store.py`.
*Held by* `test_store_reads.OneDoor`. *From* 0472.

**5.8 C++ stands beside a Python twin.** First measure that the loop is the slow part and that a better method does not help. The kernel gives the same
bytes as the Python loop at any number of threads, and a test compares both.
*Held by* `test_surface_native.Native`, `test_mountain_native.Native`; the measurement by review. *From* 0464, 0526.

**5.9 One fact, one owner.** Before you write code that decides something the player sees, ask `python3 tools/facts.py who WORD`. If the fact has an
owner, call it or read its record. If it has none, add the row in the same branch.
*Held by* `test_fact_owners.TheTree`. *From* 0212.

**5.10 No pass repairs an earlier pass.** If the first pass makes a wrong result, change the first pass.
*Held by* review. *From* 0526.

**5.11 The old way goes in the same branch.** No switch between old and new, no fallback, no module that waits to be deleted. No comments in code.
*Held by* review. *From* 0019.

## 6. Edits made by hand

**6.1 An edit counts everywhere right after it is made.** Every step, every check and the game read the same list of layers in the same order, the
editor's file `data/world_overlay.json` last.
*Held by* review until FIX.1401 lands with its test. *From* 0526.

**6.2 An edit that cannot be applied is reported,** with its room and the reason. It never disappears without a word.
*Held by* `test_hand_receipts_baked.HandReceiptsBaked`, after the bake. *From* 0526, FIX.832.

**6.3 A small edit has no way of its own.** One moved room or portal goes through the same code as every other change. It is fast because of part 3.
*Held by* review. *From* 0526.

## 7. Checks of the finished world

**7.1 A check reads the finished files,** opened as the game opens them, and measures there. The rule and its numbers come from their owner (5.9). A
check never keeps its own copy of a rule or a number.
*Held by* review. *From* 0212.

**7.2 A check stands right behind the last step that writes what it reads.** A fault then costs minutes and not the whole bake.
*Held by* review. *From* 0526.

**7.3 A kept verdict follows part 4,** like every other result.
*Held by* review until FIX.1403 lands. *From* 0472.

**7.4 No exception for a whole kind** of room, space or side. An exception is a row with a room and a reason, and the check counts and names what it
leaves out.
*Held by* review. *From* 0526.

**7.5 A check guards a rule, not today's numbers.** Counts are reported. Only a broken rule stops the bake.
*Held by* `test_count_bands.Declared`. *From* 0518.

## 8. How to change a step

1. Read its line in part 9 and its section in [the step page](../current/bake-steps.md), and print its contract with
   `python3 -m bake.tools.step_contract TAG`.
2. Write into the ticket which steps the change wakes and what that costs. `python3 -m bake.needs` names the steps, in a worktree that
   `tools/worktree_setup.sh` has prepared.
3. Prove it without a bake: run the changed part on the files of a kept bake, in a scratch folder, and compare old and new byte by byte. Workers never
   bake (ADR 0140).
4. Change everything that belongs together in one branch: code, the row in the recipe, `bake/folders.json`, the tests, the facts registry, the step's
   section, and here its line in part 9 and what is no longer true in part 10.
5. Hand over with three lists: the steps that run once, the outputs that must stay equal, and the outputs that change, with the reason.
6. After the bake that carries it, compare the seconds and the outputs with what you wrote.

A new step needs all of that, and a reason why no existing step can hold the job. A speed-up is not a reason.

## 9. The steps

In the order in which they run. "Unit" is what the step calculates one by one, or should.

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
| `5` | lays the land: heights, water, cliffs, and the floors in the ground | tile |
| `6e` | answers the sides that step 3 left open because they depend on the land | side |
| `6c` | names the rooms and frames that belong to a cave shell | cave |
| `6w` | decides how every way climbs on the land and where it ends | way |
| `7` | puts the answers of `6e` into the edge table and the side plan | side |
| `7p` | paints the paths and the wet ground | tile |
| `7v` | decides which ways have a gate | way |
| `7c` | decides which ground and plants lie where | tile |
| `7s` | places every wall, fence, front and cliff side | side |
| `7k` | makes the cave shells and the play zones | cave |
| `8s` | seats every way on the finished land and fixes its heights | way |
| `8w` | writes the ways as one file for the game | file |
| `8` | finds the last place of every space and lays the layout out for the game | space |
| `8o` | lists who draws the ground at every point | cell |
| `8i` | makes the small pictures that the land shader reads | tile |
| `8x` | writes the layout as one file for the game | file |
| `8g` | draws the ground and cover pictures for the far view, in Godot | picture |
| `8f` | draws the far view, in Godot | tile |
| `8t` | makes ground, trees and props of every room, in Godot | room |
| `8tp` | packs the room tiles that changed | tile |
| `8te` | writes the room tiles as one file | file |
| `8c` | packs the side pieces that changed into tiles | tile |
| `8ce` | writes the side tiles as one file | file |
| `9` | lists every file with what it was made from | file |
| `10` | checks the finished world | check |
| `11` | puts the release into `data/world/` | file |
| `12` | sends the release to the store | file |

## 10. Not true yet

Where the code still breaks a rule, as far as the study of every step on 2026-12-21 found it, and the ticket that ends it. The branch that repairs
it deletes the line. Whoever finds another breach adds a line, with a ticket.

| Rule | What is wrong today | Ends with |
|---|---|---|
| 1.3 1.4 | Step 7 lays the whole land a second time, under the names of step 5 | PERF.177 |
| 1.4 | The layout is laid seven times in one bake: once each in `3l`, `6e`, `6w` and `8s`, three times in `8` | FEAT.599 |
| 1.5 | Only a test reads the file of `8o` | FEAT.586 |
| 2.2 | `7k`, `7c`, `7s` and `8f` open hand layers that nothing watches; the runner only writes a line in the log | FIX.1402 |
| 2.5 | Pieces of step 7 hold the name of a work folder and a time | PERF.177 |
| 2.6 | Ten steps from `7p` to `8t` read files of other steps | FEAT.586 |
| 3.1 3.2 | `1m`, `1r`, `1t`, `3l`, `5`, `6e`, `6c`, `7`, `7s`, `8` and `8o` work on the whole map after a small edit | PERF.79 |
| 3.5 | Plant cover of the far view is worked out on one core | PERF.174 |
| 3.5 | The passes of step 5 after its tiles run over the whole map, on one core | PERF.77 |
| 3.6 | The log books the plant cover of the far view as drawing | PERF.174 |
| 3.7 | `6e`, `6c`, `7p`, `7c`, `7s`, `8i`, `8t`, `8tp` and `8c` have no such test | FEAT.708 |
| 4.2 | One number in the prop rules wakes eleven steps, because the file counts as a whole | PERF.173 |
| 4.2 | `8t` makes rooms again whose data did not change | FIX.1404 |
| 4.2 4.4 | 61 scripts count for the far view where 17 draw it, and the test does not see them | PERF.174 |
| 4.3 | Six older keys still hold a number raised by hand beside the check of their code. It decides nothing; the test names them | FEAT.586 |
| 4.4 | Tiles that a worker of the planes stage makes lose a part of their code record | FIX.1180 |
| 4.4 | The tools that sort a branch for the gate and the landing do not see a changed shader, although it wakes `8f` | FIX.1419 |
| 4.6 | The height data, the floor shifts, the bake calls and the surface state have caches with rules of their own | FEAT.586 |
| 4.8 | Kinds that nobody writes any more stay in the store | FIX.1096 |
| 5.3 | Two modules still import a tool; the test names them | FEAT.586 |
| 5.4 | Five modules still edit the search path; the test names them | FEAT.586 |
| 6.1 | Only the last layout run reads the editor's file, and the release check leaves nested spaces out | FIX.1401 |
| 6.1 | Three readers of floors and ground kinds pass over the hand layer | FIX.1348 |
| 6.3 | A single moved portal has a way of its own through the runner and seven modules | PERF.180 |
| 7.2 | All checks run at the end, in step 10 | FEAT.709 |
| 7.3 | The release check keeps old verdicts when its own rules change | FIX.1403 |

## Decisions behind the rules

[0019](../adr/0019-remove-bug-class-at-source.md) one way, the old one deleted ·
[0055](../adr/0055-never-drop-data.md) data is kept ·
[0140](../adr/0140-one-builder-batched-bakes.md) who bakes ·
[0212](../adr/0212-a-fact-the-player-sees-has-one-writer-the-registry-names-it.md) one owner of a fact ·
[0350](../adr/0350-the-far-tiles-redraw-only-where-the-bytes-their-shader-samples-changed.md) the far view ·
[0458](../adr/0458-the-bake-is-a-chain-of-single-python-steps-each-in-its-own-folder-told.md) steps and folders ·
[0459](../adr/0459-each-bake-step-owns-a-code-folder-and-a-kept-result-is-keyed-by-the-co.md) code that ran ·
[0460](../adr/0460-data-is-never-code-in-a-key-rooms-arrive-as-pieces-tables-stand-beside.md) data in a key ·
[0461](../adr/0461-the-edge-step-is-python-edges-are-pieces-of-the-store-with-one-writer.md) edges ·
[0462](../adr/0462-found-json-is-authored-before-the-bake-read-through-one-accessor-and-k.md) the found layer ·
[0464](../adr/0464-the-game-reads-the-bake-as-godot-binaries-twins-row-files-and-packed-c.md) files for the game ·
[0466](../adr/0466-heights-sit-on-a-1-1024-grid-every-solve-starts-clean-and-stops-by-con.md) heights ·
[0472](../adr/0472-bake-results-live-in-one-local-piece-store-a-kept-result-is-keyed-by-e.md) the store ·
[0518](../adr/0518-tests-guard-rules-counts-only-report-and-a-ratchet-rises-only-by-the-u.md) tests and checks ·
[0523](../adr/0523-step-7-lays-the-land-no-second-time-ledges-stand-on-the-cliff-not-in-t.md) the land is laid once ·
[0525](../adr/0525-a-kept-bake-result-is-renewed-by-the-code-and-data-that-make-it-never.md) kept results ·
[0526](../adr/0526-the-rules-for-bake-steps-and-bake-code-stand-on-one-page-each-with-its.md) this page
