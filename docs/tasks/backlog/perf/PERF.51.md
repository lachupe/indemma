---
id: "PERF.51"
kind: "perf"
status: "open"
priority: "P0"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.51 — The overlay is merged once, not in every Godot

## Goal and scope

The user, 2026-12-05 ~00:30, on "every Godot reads and merges all 23 overlay files", verbatim: "This at least must habe been done ONCE".
Earlier the same night: "Shall we may be use some binary format, proto for example, instead? Produce json, convert once and use for
tests and read release".

Today every Godot that loads the world (each layout and scene test, about 100 per map tier, every game start, every bake step in
Godot) reads the 23 layer files of `data/overlays/` (~27 MB JSON), translates their room keys (`mume:`, `fp:`, `local:`) to map ids and
merges them field by field (MapOverlay). startup_monitor_smoke measured it at 6.7 s of a 28 s world load (2026-12-04, gate 1403159).

Goal: the merge and key translation run once per change of their inputs, by one tool; every Godot loads the finished result.

## Solution

1. Measure the split first (one headless run): JSON parse vs layer merge vs key translation, per layer. Expectation: the merge and
   translation, not the parse, hold most of the 6.7 s; the design below holds either way.
2. One writer, the compile step: reads the 23 layers and the map file, merges and translates exactly as MapOverlay does today, and
   writes one compiled overlay in Godot's own binary form (var_to_bytes / binary Resource; no protobuf, no add-on), stamped with the
   sha256 of every layer file, of the map file and of the merge code's version.
3. Every reader (MapOverlay's load path, tests, the game, bake steps) loads the compiled file when its stamp matches the inputs; on a
   mismatch it compiles first (or, in a release, refuses: a release ships only the compiled file, never the 23 JSONs).
4. The compile step reports every key it cannot place (the 94 `local:<map hash>:<id>` keys that stop applying after any map edit,
   Bake reshaping's finding 6, 2026-12-05) instead of dropping them silently.
5. Contract test: the compiled overlay equals a fresh merge, field by field, on the real map; a changed layer file makes the stamp
   mismatch. facts.json row "overlay.merged" with its one owner and drawn_check.
6. Editors that write a layer (the hand tools) invalidate the stamp; saving still writes the JSON layer only.

Later, with the per-room bake store (storage/coordinator/FABLE-per-room-bake.md, Bake reshaping): the layers become per-room pieces
and the merged overlay a per-room step output; the release ships per-room compiled blocks. This ticket is the whole-map first step
and must not block that design.

## Not

- Changing what the layers say or their JSON form (they stay hand-editable and diffable).
- SQLite inside the game (needs a GDExtension; the user: "The only addons are: links to the godot engine").

## Handoff

Next action: step 1 (measure), then steps 2-5 on one branch (perf/51-overlay-once, coordinator worker). The user, 2026-12-05: "Prioritize this ticket." First after the wide bake lands.
