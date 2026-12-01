---
status: current
checked: 2026-11-29
---
# Strict GDScript typing plan, November 2026 (FEAT.379)

Step 0 done 2026-11-29 (the rules on, every folder excluded; ADR 0173; results under "Step 0 results" below); step 1 done the same day ("Step 1 results"). The user asked for fully typed GDScript with `untyped_declaration` and the
`unsafe_*` warnings as **Error**, accepting a big diff, conflicts with open branches, behaviour changes from added types
and more casts for JSON data. `inferred_declaration` stays off (`:=` is wanted). The gain is earlier bug catching;
speed gains are modest (measure below).

## How it was measured

A throwaway worktree of origin/main `15c91e7da` on the test machine, its `project.godot` given the five warnings plus
`return_value_discarded` at Warn (not committed). A headless editor (`--headless --editor --lsp-port`, through
`tools/godot_slot.sh`) served its language server; a small client opened every tracked `.gd` (1,487 files) and recorded
the diagnostics: ~4 min of editor start, 96 s for the files. The client and the raw results (`diags.jsonl`) are in
`storage/typing-study/` on the test machine; step 0 commits the client as a tool. The worktree is removed.

## Counts

Already typed: **every parameter and every return type** (0 warnings), only **65 untyped declarations** (57 `var`,
8 `for` iterators; 49 of the `var`s in `tests/`). The work is almost all `unsafe_*`, i.e. reading `Variant` data.

| Warning (target set) | All | `src/` + `bake/` | `tools/` | `tests/` |
|---|---:|---:|---:|---:|
| unsafe_call_argument | 17,079 | 7,478 | 1,726 | 7,875 |
| unsafe_property_access | 8,127 | 122 | 972 | 6,963 |
| unsafe_method_access | 6,505 | 592 | 621 | 5,292 |
| unsafe_cast | 5,924 | 3,429 | 588 | 1,907 |
| untyped_declaration | 65 | 2 | 13 | 50 |
| **sum** | **37,700** | **~11,700** | **3,920** | **22,087** |

Outside the target set, for reference: return_value_discarded 8,319 (`append()`, `connect()`, `erase()`: noise, keep it
off); the default-Warn ones nobody sees headless: shadowing ~1,020, integer_division 372, confusable 91,
incompatible_ternary 78, unused 162, redundant_await 41. One real error: the retired `dump_layers.gd` of data/world/readings/retired (kept, never loaded: step 0 results)
names three `OverlaySchema` members that no longer exist (retired script; delete it or exclude `res://data`).

Per area, target set (`ctor` = `int()`/`float()`/`bool()` of a Variant, `acc` = property + method access):

| Area | Warnings | ctor | cast | acc | Files with any | kLOC |
|---|---:|---:|---:|---:|---:|---:|
| src/runtime/rooms | 2,573 | 1,523 | 618 | 38 | 129/148 | 48.6 |
| src/shared/map | 2,230 | 954 | 886 | 149 | 75/94 | 38.5 |
| src/runtime/world | 1,708 | 1,008 | 372 | 75 | 77/96 | 38.4 |
| src/runtime/hud | 1,300 | 714 | 244 | 174 | 89/118 | 40.7 |
| src/runtime/session | 846 | 415 | 321 | 40 | 53/68 | 16.4 |
| src/runtime/features | 631 | 216 | 209 | 80 | 28/30 | 12.1 |
| src/runtime/editor | 330 | 109 | 104 | 29 | 12/14 | 6.2 |
| bake | 291 | 58 | 173 | 16 | 6/7 | 2.8 |
| src/shared/rooms | 256 | 114 | 128 | 3 | 7/7 | 3.3 |
| src/runtime/map | 213 | 98 | 69 | 1 | 12/16 | 3.5 |
| src/runtime/render | 209 | 155 | 44 | 0 | 11/16 | 6.1 |
| src/runtime/app | 204 | 95 | 49 | 17 | 18/21 | 10.4 |
| src/runtime/bodies | 189 | 101 | 36 | 0 | 22/34 | 12.9 |
| src/runtime/demo | 184 | 16 | 14 | 142 | 5/5 | 1.5 |
| src/shared/ground | 122 | 53 | 50 | 0 | 5/6 | 2.6 |
| src/runtime/core | 107 | 67 | 29 | 1 | 8/13 | 2.9 |
| src/runtime/ground | 81 | 54 | 8 | 1 | 8/11 | 2.9 |
| src/runtime/data | 72 | 26 | 24 | 2 | 3/3 | 1.6 |
| src/runtime/profile | 71 | 19 | 37 | 12 | 7/9 | 1.5 |
| src/shared/core | 65 | 47 | 8 | 2 | 7/14 | 1.9 |
| src/shared/profile | 9 | 2 | 4 | 2 | 1/1 | 0.3 |
| tools | 3,920 | 1,358 | 588 | 1,593 | 154/177 | 37.7 |
| tests | 22,087 | 3,126 | 1,907 | 12,255 | 485/560 | 148.2 |

Worst single files: `bake/steps/found_tool.gd` 246 (102 casts), `src/runtime/rooms/portal_icon.gd` 210,
`tools/face_report.gd` 198, `src/runtime/demo/demo_studio.gd` 190; in tests `room_moves_smoke.gd` 964,
`editor_smoke.gd` 768, `terrain_smoke.gd` 670.

## What the unsafe ones are

Checked idiom by idiom with the warnings at Error (Godot 4.7.2):

| Idiom | Under the strict rules |
|---|---|
| `float(d["x"])`, `int(...)`, `bool(...)` of a Variant | **error** (unsafe_call_argument) |
| `d["x"] as float`, `d["s"] as Dictionary` | **error** (unsafe_cast: every cast from Variant) |
| `out.assign(d["a"])` | **error** (argument is Variant) |
| `v.size()`, `v.foo` on a Variant | **error** (unsafe_method/property_access) |
| `var f: float = d["x"]`, `var sub: Dictionary = d["s"]` | allowed, checked at run time |
| `var f: float = d.get("x", 0.0)` | allowed |
| `var arr: Array[float] = d["a"]` | allowed statically, **fails at run time** on a JSON array |
| `Dictionary[String, float]` read, `str(v)`, `n.get_child(0) as Node3D` | allowed |

So the fix for nearly all of it is one move: **read a Variant into a typed local, then use the local**.

1. **JSON / Dictionary data, ~80 % of `src/`**: 5,844 `int/float/bool(Variant)` constructors and 3,429 `as` casts
   (2,713 of all casts are `as Dictionary`, 1,280 `as Array`). Keys read most: `name`, `kind`, `id`, `room`, `count`,
   `at`, `dir`, `height`, `side`, `width`, `scale`, `door`. Files with the most casts: `found_tool.gd`,
   `space_schema.gd`, `map_overlay.gd`, `world_surface.gd`, `action_model.gd`, `mob_database.gd`.
2. **Typed function arguments fed from Variant** (6,501 `function` cases; in tests 2,887 are `check()` with a
   Variant): same fix.
3. **Node access through a base type**: in tests 5,667 accesses on `Node3D` and 1,437 on `Node` (`get_node()`,
   `get_child()`, `find_child()` then a member of the subclass); in `src/` only ~270. Fix: `var w := n as WorldView`
   (a cast between object types is not unsafe) or a typed `@onready var`.
4. **Engine Variant returns** (`Callable.call()`, `Object.get()`, `call()`, signal arguments): a few hundred, same fix.

### Data shapes that would deserve small typed classes

Overlay entries and spaces (`map_overlay.gd`, `space_schema.gd`, `overlay_io.gd`, `found.json` in `found_tool.gd`),
room layout records (`room_layout.gd`, `map_layout.gd`), world surface / readings (`world_surface.gd`), mob records
(`mob_database.gd`, `data/mobs/mobs.json`), things (`data/things/`), protocol frames (`action_model.gd`,
`mume_link.gd`). A class per shape with one `from_dict()` would remove most of the casts and constructors at the read
sites of `src/shared/map` and `src/runtime/session` (an estimated 3,000-4,000 of the 9,300 data warnings) and turn
key typos into compile errors. But each touches many call sites across folders that other branches edit daily, so it
is **not** part of this conversion: the mechanical pass first, classes later, one shape per ticket where a shape
keeps causing bugs. Speed from a class over a Dictionary is small (below).

## Behaviour risks

1. **Typed assignment is stricter than the constructors.** `float("1.5")` is 1.5, but `var f: float = "1.5"` is a
   run-time error and the value stays unset; the same for `null` (a missing key read with `d.get("k")` or `d["k"]`
   on an absent key). Every `float(d.get("k"))` that today tolerates a missing key or a numeric string must keep a
   default (`d.get("k", 0.0)`) or go through the helper of step 1.
2. **`Array[T] = json_array` passes the analyzer and fails at run time** ("Trying to assign an array of type Array to
   a variable of type Array[float]"); JSON never gives typed arrays. Pattern: `var raw: Array = d["a"]` then
   `out.assign(raw)`. `assign` converts numbers: `[1, 2.5]` into `Array[int]` is `[1, 2]`. Existing sites of the shape
   to check: `walker.gd:1301`, `geometry_pointer.gd:316`, `geometry_ops.gd:528` (fine today only if the dictionary was
   built in code with typed arrays).
3. **Integer division.** JSON numbers are always float. `d["n"] / 2` divides floats today; after
   `var n: int = d["n"]`, `n / 2` divides integers. Each new `int` local used in a division needs a look (the
   integer_division warning shows them in the editor; 372 such divisions exist already).
4. **Truncation stays the same**: `int(2.7)` and `var n: int = 2.7` are both 2; `bool(1.0)` and a typed bool both true.
5. **A wrong type now stops the script.** With the warnings at Error, a script that warns fails to load (parse error)
   in every debug run: the editor, `run.sh`, every test and the game run from the editor. The gate catches that;
   the risk is a script that no test loads, covered by `scripts_compile_smoke`.

## Release builds, tools and tests

- Warnings exist only in debug builds (`DEBUG_ENABLED`): release export templates neither compute nor enforce them, so
  the shipped game is unaffected. The editor, debug exports and all our headless runs (`run.sh`, tests, the bake's
  Godot) are debug, so there a warning at Error is a parse error and the script does not load (verified).
- `debug/gdscript/warnings/directory_rules` (Godot 4.5+) is a Dictionary of `res://` folder to `0` = no warnings in
  it, `1` = warnings as set (verified on 4.7.2). This is the rollout switch: everything not yet converted is listed
  with `0`, and a folder is taken off the list when it is clean. Verified in step 0 on 4.7.2 (a scratch project, an
  untyped `var` with `untyped_declaration` at Error): **the deepest matching rule wins**, whatever the order in the
  Dictionary (`res://a: 0` with `res://a/b: 1`: `a/b/y.gd` warns, `a/x.gd` does not; a third level `res://a/b/d: 0`
  is quiet again); a rule matches **whole folder names** (`res://a` does not cover `res://ab/`; a trailing `/` makes no
  difference); **a single file cannot be named** (`res://c/z.gd: 0` excludes nothing, `res://c/w.gd: 1` under
  `res://c: 0` includes nothing).
- An excluded folder loses **all** warnings, the default ones too; nothing is lost in practice (no one reads them
  headless).
- `@warning_ignore("unsafe_cast")`, `@warning_ignore_start(...)` / `@warning_ignore_restore(...)` exist for the few
  places where Variant use is the point (a generic JSON walker, a debugger); each one is counted (step 0's check).
- **tools/**: same rules as `src/` (bake helpers and reports are real logic). Converted after `src/`.
- **tests/**: proposed to stay excluded. 22,087 warnings, more than all the rest, mostly node access in smoke tests and
  `check()` on Variant; the gain is low and conversion would touch 485 files that every branch edits. Revisit when
  `src/` and `tools/` are done (the user's call).

## Speed (short)

Micro-benchmark on the test machine, Godot 4.7.2 debug, efficiency cores, 2 M iterations, best of 3:

| Loop | Untyped | Typed |
|---|---:|---:|
| float arithmetic | 45 ms | 36 ms (-20 %) |
| Vector3 accumulate over a PackedVector3Array | 44 ms | 21 ms (-52 %) |
| Dictionary rows, two fields | 77 ms | 70 ms (-10 %) |
| Same rows as a typed inner class | | 64 ms (-17 % vs untyped dict) |

Our hot paths are already typed by declaration (the unsafe warnings are at data reads, not in math loops), the
frame cost is mostly GPU (`docs/current/performance.md`) and the heaviest CPU work is C++ (`native/`). Expect no
visible frame-rate change; the typed-class gain matters only in loops over many records (bake steps), and those are
better moved to C++ where they matter. No hot-path profiling run was needed to conclude this.

## Step 0 results (2026-11-29)

- `project.godot` `[debug]`: the five at Error (2); `directory_rules` lists 23 folders with 0, one per rollout package
  folder: the 15 `src/runtime/*` and 5 `src/shared/*` layers, `bake`, `tools`, `tests`. No `scenes` entry (it holds no
  script) and no `data` entry: no run loads `data/` (the retired `dump_layers.gd` stays there unloaded: deleting it would change a
  bake input). A warnings-only change of project.godot is no bake input (`bake/manifest.py` `project_bytes()`). Because files cannot be named and the deepest rule wins, a package removes one entry; a folder too big for one
  package is cut by its subfolders (replace the entry by `FOLDER: 1` plus one `0` per not yet converted subfolder: the
  exclusion count rises by the subfolders, which the ceiling allows only by the user's word, so do it in the package
  that converts the first of them and say so) or converted in several packages that leave the entry until the last.
- `tools/typing_warnings.py`: the LSP counter (a headless editor through `tools/godot_slot.sh`, on a temporary copy of the
  project whose `project.godot` has no rules and the five at Warn, every other top-level entry linked). About 25 s to the
  language server with a warm cache, 80 s for all 1,492 scripts. `--zero FOLDER` is a package's proof (exit 1 unless 0).
- `tests/architecture_smoke.gd` `check_typing()`, ceilings `typing` in `tests/architecture_allowlist.json`: the five at
  Error, excluded folders <= 23, `@warning_ignore` of the five <= 0 (each needs a `#` reason on its line or above).
- The 65 untyped declarations are typed (2 in `src/runtime/hud`, 13 in `tools`, 50 in `tests`): `:=` where the right
  side is `X.new()`, `: Variant` where it is a Variant read (no behaviour change; the folder's package types it
  properly), typed `for` iterators. `tools/thread_bench.gd`'s deliberately untyped benchmark keeps its Variant as
  `var sum: Variant`, its `@warning_ignore("untyped_declaration")` replaced by `-> Variant`.
- Baseline (origin/main 9e971ad37 + step 0; the per-folder table is in FEAT.379's Handoff): 36,072 target warnings,
  untyped 0, property 7,483, method 5,943, cast 5,822, call_argument 16,824; src+bake 11,566, tools 3,963, tests 20,543.

What step 0 changes for the later steps:
- **tools/ cannot be split by file list.** 160 of its 183 scripts sit in `tools/` itself (subfolders: `lib` 11,
  `animlab` 5, `blender` 3, `murals` 2, `import` 1, `meshy_kit` 1). Step 6 is therefore: packages by subfolder or file
  list that leave `res://tools: 0` in place, each proven by `tools/typing_warnings.py --zero` on its folder or files
  (the counter takes files too), and the last package removes `res://tools`.
- The same holds for the big `src/` folders of step 5 (`src/runtime/rooms` 153 scripts, `src/shared/map` 97,
  `src/runtime/world` 96, `src/runtime/hud` 121): their packages go by file list with `--zero` on those files, and the
  entry goes with the folder's last package. Until then the gate does not stop a new warning in a half-done folder;
  the counter shows it.
- Typing a declaration can change counts outside it (a typed `:=` local makes its later uses checked); tests/ fell by
  ~90 when its 50 untyped declarations were typed.

## Step 1 results (2026-11-29)

- **`TypedRead`** (`src/shared/core/typed_read.gd`, static, no state). On a Dictionary: `num(d, key, default = 0.0) ->
  float`, `int_of(d, key, default = 0) -> int`, `flag(d, key, default = false) -> bool`, `text(d, key, default = "") ->
  String`, `dict(d, key) -> Dictionary`, `arr(d, key) -> Array`, `strings(d, key) -> PackedStringArray`, `fill(out, d,
  key)` (`out.assign()`, a typed Array from JSON's untyped one). On one value: `num_of(v)`, `int_val(v)`, `flag_of(v)`,
  `text_of(v)`, `dict_of(v)`, `arr_of(v)`, the same defaults.
- What it gives, measured on 4.7.2 before writing it: `float()`/`int()` of a float, int, bool, String or StringName as
  before (`"1.5"` 1.5 and int 1, `"abc"` 0, `"1e3"` int 13: int() of a String reads its digits); **`float(null)`,
  `int(null)`, `bool(null)`, `bool("...")` and the constructors of an Array, Dictionary or vector were script errors**
  ("Nonexistent constructor": the function stopped there), so the reader gives the default for those. That is the one
  behaviour change: a read that crashed now goes on with its default. `flag` of a String is the default (bool() of a
  String failed); `text` of null is the default (`str(null)` is `"<null>"`); `dict`/`arr` give the container itself (writes
  go through) or a new empty one.
- Use it where the data may hold a string, null or a missing key; a typed local (`var n: int = row["n"]`) where the type
  is certain (data built in code: io_queue's jobs, quit_clock's times). `tests/typed_read_smoke.gd` (fast) covers the
  edges above.
- Converted: src/shared/core 66 -> 0, src/shared/profile 9 -> 0, src/runtime/data 72 -> 0, src/runtime/profile 71 -> 0
  (218 in all, 28 scripts plus the reader, about 20 minutes of work and 20 minutes of tests); their four
  `directory_rules` entries are gone, the exclusion ceiling 23 -> 19. Integer division: no division got new int
  operands (quit_clock's `/ 1000` was already integer, now visible as integer_division at Warn).
- No architecture rule "JSON through the reader or a typed local": in a converted folder the strict warnings already
  refuse anything else at load, so a lint would only repeat the compiler; in an excluded folder it would flag the
  whole folder. Not added.
- Not seen before: a converted folder shows the default warnings again (shadowing, integer_division,
  static_called_on_instance) at Warn; harmless, left for the folder's owner.

## Rollout

Each package is one folder (or a file list once file rules are proven), done by a Sonnet worker in its own worktree,
plain quick gate, handed over as a branch; the folder's `directory_rules` entry is removed in the same commit, so
`scripts_compile_smoke` (it loads every script, and the quick gate runs it whenever a `.gd` or `project.godot`
changes) fails on any new warning there from then on. No new test is needed for that.

| Step | Scope | Warnings | Packages | Worker time (est.) |
|---|---|---:|---:|---|
| 0 | `project.godot`: the five warnings at Error, `directory_rules` listing every folder (all of `src/` subfolders, `bake`, `tools`, `tests`, `data`) with 0; verify nested and file rules; commit the LSP counter as a tool in tools/ (per folder counts); a check in `architecture_smoke` that the exclusion list and the `@warning_ignore` count of unsafe warnings only shrink (ceilings in `tests/architecture_allowlist.json`, lowered by each package); fix the 65 untyped declarations; delete or exclude the retired `dump_layers.gd` | 65 | 1 | 2-3 h |
| 1 | `src/shared/core`: a small typed reader (`TypedRead.num(d, key, default) -> float`, `int_of`, `flag`, `text`, `dict`, `arr`; null, missing and numeric strings handled as `float()` does today) used instead of `float(d.get(...))` in data loading, and an architecture rule that new code reads JSON through it or a typed local; plus `src/shared/profile`, `src/runtime/data`, `src/runtime/profile` | ~220 | 1 | 3 h |
| 2 | Small quiet folders: `src/runtime/core`, `ground`, `demo`, `map`, `render`, `app`, `bodies`, `src/shared/ground` | ~1,300 | 3 | 2-3 h each |
| 3 | `src/shared/rooms`, `src/runtime/editor`, `src/runtime/features`, `bake` | ~1,500 | 3 | 3 h each |
| 4 | `src/runtime/session`, `src/runtime/hud` | ~2,150 | 4 | 3 h each |
| 5 | `src/runtime/world`, `src/shared/map`, `src/runtime/rooms` (map-heavy, most open branches touch them; schedule each when no branch on that folder is in flight, 500-600 warnings a package) | ~6,500 | 12 | 3 h each |
| 6 | `tools/` (by subfolder or file list) | 3,920 | 7 | 2-3 h each |
| 7 | `tests/`: converted too (the user, 2026-11-29; ADR 0173), folder by folder after `src/` | 22,087 | ~40 | 2-3 h each |

Total for `src/`, `bake` and `tools`: about 30 packages, roughly 80-100 worker hours; Sonnet suffices (mechanical,
rules in the brief), Opus only for step 0 and step 1's reader API. Packages under `src/shared` and `bake` can make
`bake/stale.py` ask for a bake: collect them into one batched baked landing, like other code that feeds the bake.
Conflict risk: low per package if a package is taken only when `git log --since=3.days -- FOLDER` on `origin/main`
and the open branches are quiet; a conflict is only typing lines, re-done on the fresh base.

Worker brief, per package: read this page's "What the unsafe ones are" and "Behaviour risks"; change only the
package's folder; typed local or `TypedRead` for every Variant read; `.assign()` from an `Array` local for typed
arrays; look at every division whose operands became `int`; no `@warning_ignore` without a one-line reason; remove the
folder's `directory_rules` entry; the new typing-warnings counter (tools/) for the folder shows 0; `tools/quick_gate.sh` plus the folder's
own smoke tests by name.

**First package: step 0** (it changes behaviour of nothing, makes every later package self-gating, and lands without
a bake).
