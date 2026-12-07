---
id: "FIX.986"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

`tests/run_all.sh --no-cache command_engine_smoke tooltips_smoke startup_in_game_smoke equipment_doll_smoke` (each in a
Godot of its own): no LEAK. tools/quick_gate.sh.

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
  (inner classes and preloaded consts): command_engine_smoke still 88 objects, 22 resources. Inner classes ruled out.
  Next: bisect what command_engine_smoke loads (its CommandEngine/InputProfile/GMCP/map-facts parts) to the one load that
  brings the leak, and print Godot's script list order at exit (a debug engine build, or --verbose script lines).
- Alternative, if the walk order cannot be held: prove judges a fast test the way the gate does (shared runner). Not
  recommended: the leak rule exists for runs alone.

## Handoff / resume

Updated: 2026-12-07 CET
Commit: none (ticket only)
Implemented: nothing; measurements above.
Validation: the four results lines in arch:~/mume/storage/prove/<smoke>-*/results.txt.
Next action: the load-order print, then the fix.
Blockers / unverified: whether this is a regression (no earlier alone-run counts of these four exist).
