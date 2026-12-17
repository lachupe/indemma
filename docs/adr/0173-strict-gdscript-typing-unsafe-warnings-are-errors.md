# 0173 — GDScript is strictly typed: untyped and unsafe warnings are errors, rolled out folder by folder
Status: accepted
Date: 2026-11-29   Decided by: the user (asked 2026-11-27, plan accepted 2026-11-27, conversion started 2026-11-29)
Tags: architecture, tooling, tests   Tickets: FEAT.379

## The user's words
> Ok, do the strict typing ticket

(2026-11-29, starting the conversion.) The 2026-11-27 request and acceptance were not recorded verbatim; the plan's first
paragraph records them: fully typed GDScript with `untyped_declaration` and the `unsafe_*` warnings as Error, accepting a big
diff, conflicts with open branches, behaviour changes from added types and more casts for JSON data; `inferred_declaration`
stays off (`:=` is wanted).

## Context
The 2026-11-27 study (docs/current/plan-strict-typing-2026-11.md) counted ~37,700 warnings of the five over all scripts:
every parameter and return already typed, 65 untyped declarations, the rest reads of `Variant` data (JSON, nodes through a
base type, engine Variant returns). Warnings exist only in debug builds; at Error a warning is a parse error and the script
does not load in any debug run (editor, `run.sh`, tests, the bake's Godot); release exports are unaffected.

## Decision
- `project.godot` holds `untyped_declaration`, `unsafe_property_access`, `unsafe_method_access`, `unsafe_cast` and
  `unsafe_call_argument` at Error (2). `inferred_declaration` stays off.
- Not yet converted folders are listed in `debug/gdscript/warnings/directory_rules` with 0 (no warnings there). A conversion
  package fixes one folder and removes its entry in the same commit; from then on `tests/scripts_compile_smoke.gd` (the quick
  gate runs it whenever a `.gd` or `project.godot` changes) refuses any new warning there.
- On Godot 4.7.2 the deepest matching folder rule wins (whatever the order), a rule matches whole folder names (`res://a` is
  not `res://ab`), and a single file cannot be named (a file key is ignored). So the list is one entry per rollout folder:
  each `src/<side>/<layer>`, `bake`, `tools`, `tests`.
- Two ceilings in `tests/architecture_allowlist.json` (`typing`), checked by `tests/architecture_smoke.gd`, only fall: the
  number of excluded folders and the number of `@warning_ignore` of one of the five warnings; each such ignore carries a
  one-line reason.
- `tools/typing_warnings.py` counts the five warnings per folder, excluded folders included (it runs the language server on a
  temporary copy of the project without the rules); a package's proof is its folder at 0.
- The conversion is mechanical: a Variant is read into a typed local (or a typed reader, plan step 1) and the local is used.
  Typed data classes for overlay entries, spaces and the like are not part of it (one shape per ticket, later).

## Why
Earlier bug catching: a key typo, a wrong type or a missing member fails when the script loads, not in some later room. Speed
gains are modest (the plan's measure).

## Consequences
- Every debug run refuses a script with one of the five warnings in a converted folder; conversions follow the plan's rollout
  (step 1 `src/shared/core` with its typed reader, then the quiet folders, the map-heavy ones when no branch is on them,
  `tools/` last). Open branches touching a converted folder must be typed when they rebase.
- An excluded folder loses all warnings, the default ones too (nobody reads them headless).
- `tests/` is converted too (the user, 2026-11-29, as the coordinator relayed it: tests converted as well, after `src/`),
  folder by folder like the rest, last in the rollout (plan step 7).
- The retired `dump_layers.gd` of data/world/readings/retired (it names OverlaySchema members that no longer exist) stays:
  no game, bake or test run loads it (scripts_compile_smoke covers src, scenes, bake, tools and tests), and the folder is a
  bake input summed as one, so deleting it would ask for a bake. `res://data` is not excluded.
- A change of only these warning settings in `project.godot` is no bake input: `bake/manifest.py` `project_bytes()` sums
  project.godot without its `gdscript/warnings/` keys (tests/test_bake_stale.py), so the rollout packages land without bakes.

## Sources
FEAT.379; docs/current/plan-strict-typing-2026-11.md; project.godot `[debug]`; tests/architecture_smoke.gd `check_typing()`;
tools/typing_warnings.py.
