---
status: current
checked: 2026-12-21
---
# GDScript style

Indemma follows the official [GDScript style guide](https://docs.godotengine.org/en/4.7/tutorials/scripting/gdscript/gdscript_styleguide.html)
and [static typing](https://docs.godotengine.org/en/4.7/tutorials/scripting/gdscript/static_typing.html) pages for
Godot 4.7. Coding agents know those pages; this one holds only where Indemma differs, the mistakes agents make in
GDScript, and what enforces each rule. A rule with a check is enforced by the gate; a rule without one is a review
point until a check exists.

## Hard rules

| # | Rule | Enforced by |
|---|---|---|
| 1 | **Godot 4.7.2 GDScript only.** No Godot 3 API: `yield`, `onready var` / `export var` without `@`, `instance()`, `KinematicBody`, `connect("signal", obj, "method")`, `deg2rad`. | the parser for most; review for the quiet ones (rule 5) |
| 2 | **Every declaration typed; a Variant is read into a typed local before it is used** (see "Typed code in practice"). | the five strict warnings at Error ([ADR 0173](../adr/0173-strict-gdscript-typing-unsafe-warnings-are-errors.md)) outside the folders `directory_rules` in `project.godot` still excludes; `scripts_compile_smoke` loads every script |
| 3 | **Never silence a check to pass it.** No `@warning_ignore` of a strict warning, no new gdlint finding left for the baseline to carry. The ignores ceiling rises only by the user's word; such an ignore then carries a one-line `#` reason, which `check_typing()` reads (a line a tool reads, so rule 4 allows it). | `architecture_smoke` `check_typing()` (ignores ceiling 0); the gdlint baseline only falls |
| 4 | **No comments in code**, `##` doc comments included (AGENTS.md principle). Only lines a tool reads stay. | review |
| 5 | **Signals and calls by reference, never by name:** `door_opened.connect(_on_door_opened)`, `_rebuild.call_deferred()`, `door_opened.emit()`, not `connect("door_opened", ...)`, `call_deferred("_rebuild")`, `emit_signal(...)`, `call("name")`. A name in a string escapes the type checks and a rename. `MumeLink` signals are connected only in `PackageRouter`. | `architecture_smoke` for `link_subscribe`; review for the rest |
| 6 | **Look engine API up, do not guess it:** the [4.7 class reference](https://docs.godotengine.org/en/4.7/classes/index.html), not memory of older versions. | none |
| 7 | **gdlint as `gdlintrc` sets it; gdformat only reports.** | `tools/quick_gate.sh` (`tools/gdlint_check.py` against `tools/gdlint_baseline.json`) |

## Where Indemma differs from the official guide

The reasons are in the header of `gdlintrc`.

- **Code order by topic, not by kind:** a file groups what belongs together; `class-definitions-order` is off.
- **Lines up to 200 columns**, not 100 (p90 116).
- **No comments or doc comments** (rule 4); names say the what, the commit, ticket or ADR the why.
- **Names:** a trailing `_` that dodges a keyword or a member (`floor_`, `range_`, `diff_`); `UPPER_CASE` static vars
  act as constants; a private preload is `_Pascal`.
- **File size:** up to 2,500 lines; past that gdlint only warns.
- **Counts:** no limit on public methods or returns (static helper modules, early returns); up to 10 function
  arguments.

Everything else follows the guide: tabs, `and` / `or` / `not`, double quotes, `snake_case` files, functions and
variables, `PascalCase` classes, `CONSTANT_CASE` constants, a leading `_` for private members, signals in the past
tense (`room_entered`, `layout_changed`).

## Typed code in practice

Measured on 4.7.2 in the strict typing work (FEAT.379,
[its plan](../history/plan-strict-typing-2026-11.md#what-the-unsafe-ones-are)).

- **JSON and Dictionary data:** `TypedRead` (`src/shared/core/typed_read.gd`: `num`, `int_of`, `flag`, `text`, `dict`,
  `arr`, `fill`) where the value may be missing, null or a numeric string; a typed local (`var n: int = row["n"]`) where
  the type is certain. Never `float(d["x"])` or `d["x"] as float`: both are unsafe.
- **Typed arrays from JSON:** `var raw: Array = d["a"]` then `out.assign(raw)`. `var a: Array[float] = d["a"]` passes
  the analyzer and fails at run time.
- **Integer division:** JSON numbers are floats. A new `int` local used in a division changes the result; look at each.
- **Containers:** `Array[T]` and `Dictionary[K, V]` for data built in code. Plain `Array` and `Dictionary` stay for JSON
  shapes until a shape gets its own class with `from_dict()` (one shape per ticket, where a shape keeps causing bugs).
- **A node of a subclass:** `var w := n as WorldView` (a cast between object types is safe) or a typed `@onready var`.
  `as` gives `null` when the object is something else: test with `is` first where that can happen.
- **Loops:** `for room: Room in rooms`.
- **Overrides:** a method that overrides a typed method inherits its return type (Godot 4.7, GH-115763), so every path
  returns a value.
- **After `await`:** the object held before it may be freed; check `is_instance_valid(x)` before using it.

## Nodes and signals

- Most of Indemma's nodes are built in code: keep a typed reference to a node when you create it, never look it up by
  path afterwards.
- `get_node("A/B")` and `$A/B` only for nodes a scene defines, read once into a typed `@onready var`. Nothing checks a
  path in a string; a wrong one fails only when the line runs.
- Signals go up, calls go down: a node calls methods on its children and signals to its parent.

## Hot paths

Per-frame code (`_process`, `_physics_process`), per-room loops and bake steps.

- No node lookup and no new allocation per frame; cache in a member or an `@onready var`.
- `&"name"` StringName literals for names compared or used as keys in hot code.
- Packed arrays (`PackedVector3Array`, `PackedFloat32Array`) for large numeric data; a typed vector loop over one ran
  in half the time of an untyped one (FEAT.379).
- CPU-heavy loops belong in C++ (`native/`); the frame cost is mostly GPU ([performance](performance.md)).

## Checks

| Check | What it stops |
|---|---|
| `project.godot` strict warnings at Error, `scripts_compile_smoke` | untyped declarations and unsafe access, outside the excluded folders |
| `tests/architecture_smoke.gd` (`check_typing()`, fact rules) | new excluded folders, strict-warning ignores, a `MumeLink` signal connected outside `PackageRouter` |
| `tools/quick_gate.sh` gdlint step | new gdlint findings in changed scripts |
| `tools/typing_warnings.py` | counts strict warnings in the excluded folders (a conversion package's proof) |

Not checked yet: the quiet Godot 3 idioms and string-based calls of rules 1 and 5, plain `Array` / `Dictionary`
annotations on data built in code, node paths in strings, and a local dump of the 4.7.2 class reference
(`godot --doctool`) for agents to search.
