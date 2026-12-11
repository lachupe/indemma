---
id: "FIX.986"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "3e7a93eab411 2026-12-11"
stage: "shots"
branch: "fix/986-codex"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.986 — Four fast smokes fail alone on LEAK: the exit walk stops before the script keeper again (FIX.165 returns); prove reds FIX.818/862/864, FEAT.475, PERF.49
## Goal and scope

Run alone (`tests/run_all.sh --no-cache NAME`, the route `tools/verify_tickets.py prove` takes), four fast-tier smokes
pass their checks and fail on the exit leak count (allowance 50, tests/leaks.txt): equipment_doll_smoke LEAK 724,
startup_in_game_smoke 196, tooltips_smoke 120, command_engine_smoke 88 (main 2bf649aade, arch, 2026-12-07). In the gate
they run in the shared runner, whose leak counts never fail a test, so no gate shows it. It holds five tickets off
`prove`: FIX.818, FEAT.475, FIX.862, FIX.864, PERF.49. Owned paths: `src/runtime/core/script_keeper.gd`,
`tests/test_support.gd`.

Fact and owner: none (test harness).

## Acceptance

- Each of the four, run alone, leaves no more than it did before the regression (FIX.165 measured 0 to 4 for its six),
  without raising any allowance in tests/leaks.txt.
- The five tickets then prove (`verify_tickets.py prove ID`) or name a real red.

## Validation

`tests/run_all.sh --no-cache --no-shared script_exit_smoke command_engine_smoke tooltips_smoke startup_in_game_smoke equipment_doll_smoke`
runs each smoke in its own Godot. Expect zero exit leaks for `script_exit_smoke` and check the recorded counts for all
four affected smokes. The test machine runs the quick gate and the five ticket proofs.

## Decisions and evidence

- command_engine_smoke run alone with --verbose: 30 RegEx, 26 RefCounted, 22 GDScript, 5 Mutex, 3 WeakRef left;
  22 scripts still in use, test_support.gd and the smoke itself among them, and the map scripts' static caches
  (map_catalogue, room_rects, space_claims, ... gmcp_values, command_engine).
- An empty smoke (`extends test_support.gd`, `end_test(0)`) leaks nothing, so the cause is in what the smoke loads.
- With a print in ScriptKeeper.hold_loaded() (not kept): it holds 818 scripts, and EVERY script still in use at exit is
  among them. So the keeper ran, but the walk never reached it: FIX.165's early stop is back. The keeper is meant to be the
  oldest live script, cleared last. Something older, or a script outside its reach (not a cached .gd under
  src/tests/scenes/addons/bake/tools), is freed mid-walk and stops it.
- Ruled out: built-in scripts in .tscn/.tres (none), CACHE_MODE_IGNORE in src (none), .gd outside the roots (only
  data/world/readings/retired/dump_layers.gd, unused).
- Lead not followed: the global class_name scripts test_support.gd names (MaterialLibrary, ProcessMemory since
  874e372909) are resolved while test_support.gd is analysed, possibly BEFORE its `const ScriptKeeper = preload(...)`,
  which would make them older than the keeper. Next: print the load order (or move the keeper's load ahead of every
  class reference, e.g. a first autoload or the runner) and rerun the four.
- Weak lead: the empty smoke has the same test_support.gd analysis order and leaks nothing, so the order of
  test_support's own class references alone is not it. Stronger lead: INNER classes are live scripts the keeper cannot
  hold (not in ResourceLoader's cache) and can be freed mid-walk. Those whose base is a project script:
  sky_rule.gd OnLayout extends SkyRule (in SkyRule's own file), space_rules_map.gd GridSky extends SkyRule,
  group_frames.gd MemberFrame/RosterLine, unit_frame.gd Portrait, loot_dialog.gd LootRowControl, skills_window.gd SkillRow.
  TRIED (not kept): ScriptKeeper also holding every Script in each held script's get_script_constant_map(), recursively
  (inner classes and preloaded consts): command_engine_smoke still 88 objects, 22 resources. That experiment still used
  the keeper's static array, so it only ruled out expanding the collection alone as a fix.
  Next: bisect what command_engine_smoke loads (its CommandEngine/InputProfile/GMCP/map-facts parts) to the one load that
  brings the leak, and print Godot's script list order at exit (a debug engine build, or --verbose script lines).
- Alternative, if the walk order cannot be held: prove judges a fast test the way the gate does (shared runner). Not
  recommended: the leak rule exists for runs alone.
- The engine's shutdown loop in `GDScriptLanguage::finish()` takes its next list entry before releasing the current
  script reference. Releasing the current script can also release its base and invalidate that next entry. The old
  keeper's static array is itself cleared by this walk, so it only protects older entries if the keeper is always cleared
  last. The exact pair that trips the four project smokes remains to be identified. [Godot 4.7.2 GDScript source](https://github.com/godotengine/godot/blob/ed1daf0bf/modules/gdscript/gdscript.cpp)
- `ScriptKeeper.hold_loaded()` now retains cached scripts and their reachable script bases and constants in native
  `ThemeDB` metadata at process exit. Godot destroys `ThemeDB` after the script walk and before deinitializing the
  GDScript module at server shutdown. This removes the load-order requirement for the holder. Standalone test support
  takes the snapshot after its own cleanup. The shared runner still takes it once at process exit. [Godot 4.7.2 main cleanup](https://github.com/godotengine/godot/blob/ed1daf0bf/main/main.cpp), [GDScript module lifecycle](https://github.com/godotengine/godot/blob/ed1daf0bf/modules/gdscript/register_types.cpp)
- Removed the keeper's single static-variable architecture exception because the static array was deleted. The check
  now allows zero static variables in the keeper. The new `fast own` smoke loads an older script and a self-retaining
  derived script with its base before loading the keeper. It exercises the real engine exit and has a zero-object leak
  limit. The existing leak limits are unchanged.
- 2026-12-11, measured with an instrumented Godot 4.7.2 build (prints in GDScriptLanguage::finish(), ~GDScript and
  ObjectDB::cleanup; <storage>/hunt/fix986/, findings <storage>/hunt/fix986.md): the exit walk is NOT the cause. On
  main's keeper and on Codex's alike it visits every script (1022 of 1022) and the leak is identical (103 objects, 29
  resources for command_engine_smoke). Since GDScript::clear() drops a visited script's functions, statics, constants
  and subclasses, what remains at exit is held by live objects. Codex's ThemeDB keeper and its script_exit_smoke are
  deleted (main's keeper restored).
- command_engine_smoke: PERF.49 (b14a664bf5) put `changed.connect(func(...): rules_edited())` in CommandEngine._init().
  A lambda using self in a RefCounted is a GDScriptLambdaSelfCallable holding a Ref to the object, kept in the object's
  own signal: a cycle, so no CommandEngine was ever freed (with its layers, RegEx patterns and what the smoke's
  callables captured). Now `changed.connect(rules_edited.unbind(2))`: 103 to 0.
- tooltips_smoke and startup_in_game_smoke: the tests' "every window bare" loops made trade_window.gd itself, the trade
  windows' base, never a window; its words, status and cancel_button are parented only by add_footer(), so each bare base
  left them (traced with Engine.capture_script_backtraces()). trade_window.gd is @abstract; WindowFrameSmoke has the one
  finder (window_scripts(), without abstract scripts; window_region_smoke's copy deleted) and the one maker
  (bare_window(), null for an abstract script) for the six tests. Godot 4.7.2's can_instantiate() and new() ignore
  @abstract. tooltips 120 to 0, startup 254 to 43, window_region_smoke 163 to 0 (allowance 180 to 10).
- equipment_doll_smoke (833, unchanged): two whole UI trees made by member initializers and parented only by a later
  setup: Inventory's `window` (InventoryWindow), `bag` and the rest (the smoke makes `InventoryScript.new()` only to call
  note_unread(), then frees it) and InfoBar's `details_host` with its RoomDetailsWindow (parented by the Hud, never by
  InfoBar; the smoke shows an InfoBar alone). Same class of bug as the trade window's footer: a node made at member
  initialisation and handed to a parent later leaks when its owner goes first.
- startup_in_game_smoke's remaining 43: a SessionController with its parts (map_match, action_model, session_readers,
  protocol_decoder, command_sink, ...), error_ring's Logger, ShaderWarmup's Node3D, pipeline_cache_seal. Under the
  allowance; not chased.
- tooltips_smoke also fails its ratchet "icon-only controls without a tooltip: 50, ceiling 49", red alone on origin/main
  fc4dbcdaed too: FIX.1086.

- 2026-12-11, the one way (bug fixes worker): `HeldNodes.own(holder)` (src/runtime/core/held_nodes.gd), the first line
  of an owner's `_init()`, records every node its script variables hold that has no parent yet (an Array's or a
  Dictionary's too) in one RefCounted kept in the holder's metadata; when the holder goes, that record goes with it and
  queue_frees each recorded node still without a parent. A node handed to a parent (the HUD, a sheet page) is left alone.
  queue_free, not free: the record can be let go while one of its nodes is itself being deleted (a double free crashed
  the first version). Called first in `_init()` so that it never takes a node handed in as an argument; a node made in
  the body is made by a member initializer instead (guide_page_view's where_line). `HeldNodes.release(holder)` frees them
  at once, for a RefCounted owner whose own nodes hold lambdas back to it (SessionController.release(), which now also
  lets go of its readers). Applied to 37 owners (every Node script under src/ that leaked when made alone and freed, plus
  the RefCounted owners SessionReaders, SessionController, ZoneController, CommandRunner, StartupWatch, MainMenu,
  RoomNotesLines and console_panel's TabView); the seven hand-written predelete frees (InfoBar, SkillsList, Guide,
  GuidePageView, FindsShare, EntityView, SessionReaders) are deleted. Chosen over making them lazily (hundreds of
  nullable fields) and parenting at construction (a Control under a plain Node is drawn; the HUD reparents).
- Contract: tests/held_nodes_smoke.gd makes every Node script under src/ that takes no argument, alone, frees it and
  requires no node left (Node.get_orphan_node_ids()); it also forbids a NOTIFICATION_PREDELETE that frees a node without
  a parent by hand. Not covered: scripts whose `_init` needs arguments and RefCounted owners (made generically, some
  crash), which the per-smoke leak counts still guard.
- Run alone after it: command_engine 0, tooltips 0 (FIX.1086's ratchet red as on main), startup_in_game 23 (was 43),
  equipment_doll 0 (was 833), held_nodes 0.

## Handoff / resume

- Updated 2026-12-11 CET on `fix/986-codex`.
- Implemented native shutdown retention, the standalone finalizer change, and the zero-budget `script_exit_smoke`.
- Changes remain uncommitted because Git could not lock the read-only worktree index.
- Passed the Python tier, shared-static and UID test modules individually.
- Pending on the test machine are the regression smoke, the four standalone leak counts, the quick gate, and the
  proofs for FIX.818, FIX.862, FIX.864, FEAT.475 and PERF.49. This session was limited to Python and source inspection.

Slice 2026-12-11 (bug fixes session): the Codex keeper change (scripts held in ThemeDB meta, bases and constants walked)
does NOT meet acceptance. Run alone (`tests/run_all.sh --no-cache --no-shared`), command_engine_smoke LEAK 103>50 (29
resources still in use at exit) and equipment_doll_smoke LEAK 833>50, worse than the 88 and 724 measured above; an
earlier pass was the shared runner, whose leaks never fail. script_exit_smoke now runs the bare SceneTree fixture
`tests/fixtures/script_exit/exit_walk.gd` in a child Godot (test_smokes_end_test forbids quit() in smokes) and passes,
so it does not reproduce this leak. Next: a worker that can run Godot, from the inner-class lead above.

Slice 2026-12-11 (bug fixes worker, test machine): WIP, does not meet acceptance yet. Leaks alone (`--no-cache
--no-shared`): command_engine 103 to 0, tooltips 120 to 0 (still red on FIX.1086's ratchet, as on main), startup_in_game
254 to 43, equipment_doll 833 (unchanged). Next: the equipment_doll trees (Inventory's window/bag, InfoBar's
details_host): decide the one way a node made by a member initializer and handed on later is freed when its owner goes
first, apply it to every such owner, then the quick gate. Commit 55a817fa4f carries a stale `Fixes: FIX.986`: the
branch must not land before the finishing commit.

Slice 2026-12-11 (bug fixes worker, test machine, finishing): HeldNodes.own() is the one way an owner's not-yet-parented
nodes are freed; 37 owners, contract tests/held_nodes_smoke.gd. Leaks alone: command_engine 0, tooltips 0, startup_in_game
23, equipment_doll 0. Quick gate at 143fbaf73a (merged origin/main dcc77edc4f): every check passes but tooltips_smoke,
FIX.1086's ratchet red (50 > 49, red on main too), which the gate counts as new because main has no stored result at
the base; handover_check refuses on it. Next: `tools/quick_gate.sh --record-main` at origin/main (the map tier; the
coordinator's call) or FIX.1086 landing, then gate this branch again and hand over. No PLEASE LAND sent.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (3e7a93eab4 2026-12-11 FIX.986: one way for an owner's unparented nodes to go with it (HeldNo); not re-verified by picture.
