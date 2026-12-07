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
   sha256 of every layer file and the merge code's version, never the map's hash (Slice 2): what it holds for a map is its
   binding, checked key by key against the map that loads it.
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

## Part B: the test Godot's start-up (same ticket, the user's word)

The user, 2026-12-05, on the three items below: "Erm i thought all of this was already in place!! Add to the same ticket,
prioritize, right after wide bake". State today (2026-12-05): the fast tier shares Godots (shared_runner) and scene tests build
their own world (`auto_load = false`), but none of the three below exists for the map tier.

7. **A light load for one-room tests.** A test that looks at a few rooms does not open the view over all 30,035 rooms (6.3 s, one
   frame) nor the distant map (5.4 s). One switch on the world's configure (window.configure / test support), the test names
   its rooms; the full load stays in startup_monitor_smoke, the nightly tier and the verifier. Gain ~11 s per such test.
8. **Map tests share one Godot.** extend shared_runner to the map tier: one engine start and one parsed map (and the PERF.51
   compiled overlay) per group of tests, a fresh world per test; a test that leaks state is marked to run alone. Gain ~6-8 s and one
   slot per test. Designed and split 2026-12-06 into PERF.57 (pooling), PERF.58 (re-laying tests) and PERF.59 (a read-only world product); see docs/perf/map-tier-memory-and-sharing-2026-12-06.md.
9. **A new worktree reuses the imported models.** `.godot/imported` (3.5 GB, 11,027 models) is shared between worktrees of one
   machine (keyed by the source file's hash, as Godot's import already is), so a fresh worktree or gate does not re-import; the
   2026-12-04 Caves gate began with a full import. Gain: minutes per new worktree, and disk.

Order: 7, 9, 8 (8 is the largest change). Each lands with its number: a scene test's start-up seconds, a fresh worktree's import
minutes, a map tier's summed seconds.

## Not

- Changing what the layers say or their JSON form (they stay hand-editable and diffable).
- SQLite inside the game (needs a GDExtension; the user: "The only addons are: links to the godot engine").

## Handoff

Next action: step 1 (measure), then steps 2-5 on one branch (perf/51-overlay-once, coordinator worker). The user, 2026-12-05: "Prioritize this ticket." First after the wide bake lands.

Slice 1 (2026-12-05 night, branch perf/51-overlay-once; no Godot run: the wide bake held the machine). Steps 2-6 written, step 1's
probe ready. One merge of a layer, `OverlayIO.merge_layer()` (facts.json `overlay.merged`); `load_files()` takes the shipped part
of a shipped stack (`OverlayCompiled.covered()`: every layer of `MapOverlay.DEFAULTS` but the edited one) from a load product
(`LoadProduct`, `user://cache/products/overlay/<stamp key>.bin`, store_var form: the header with the stamp, then the payload),
stamped with `MERGE_VERSION`, the merge scripts' digest, the sha256 of every layer and of space_ids.json (Slice 1 also stamped the
map's sha256 and room count; Slice 2 removed both: the stamp never names the map, the binding digest in the header does); on a miss `compile_shipped()` runs merge_layer() over them and keeps the file. Keys a layer cannot place are counted per
layer (`MapOverlay.unplaced`), kept in the merge, printed by every compile and listed by `tools/overlay_compile.gd`. Any writer of
a layer changes its hash, so nothing invalidates by hand; the hand layer the editor saves (layout_hand.json) is the edited one in
its stack and is never in the compiled part. A release whose layers are not there reads `res://data/world/overlay.bin` by its
release fields (version, layer names, map, rooms) and refuses to load without it. Left for a later slice: the release build
writes that file (`tools/overlay_compile.gd --release=PATH`) and the world pack drops data/overlays/** (other readers of single
layers in the game first: FoundLayer, SpaceRulesLoad, JsonFile.cached readers). Contract: tests/overlay_compiled_smoke.gd (map).
Commands and open questions: storage/coordinator/PERF51-HANDOFF.md.

Slice 2 (2026-12-05 night, same branch; the review and Bake reshaping, the user's ruling "We should never reference the map
hash"; still no Godot run). The stamp no longer names the map: MERGE_VERSION, the code key (run.sh's INDEMMA_CODE_KEY, the md5 of
all of src/ in the game), the sha256 of the layers, space_ids.json and data/props. What a compiled file holds for is its binding
(every key the layers name, with what the map made of it), kept in its header and checked key by key against the map that loads
it (`OverlayCompiled.holds()`); a release whose binding does not hold lists the keys and loads. Tools and bake steps merge fresh
(no code key). The payload is groups of entries, a room under its stable key, provenance per entry (shape in the handoff file).
pick_tests requires overlay_compiled_smoke for edits of `OverlayCompiled.MERGE_CODE`; the smoke removes a file it finds wrong.

Slice 1 dropped (2026-12-06, RIP6 on feat/split, coordinator agreed), reason "one merge path": the runtime cache of slice 1
and 2 (LoadProduct, `user://cache/products/overlay`, OverlayCompiled.take/covered/stamp, tools/overlay_compile.gd,
tools/overlay_split_probe.gd) kept a second way to an overlay beside the merge. Deleted. Instead the bake's layout step (the found
tool's layout write, after layout.json) merges and translates the shipped layers once (OverlayIO.merge_layer, the one merge) and
writes `overlay.var` (OverlayBake.write: Godot's store_var, deflate) beside the other baked files, printing every key it cannot
place (step 4). The game (BakedMapLoad) fills its overlay from that file only (OverlayCompiled.fill, map identity by room ids);
tests/overlay_compiled_smoke.gd holds the baked file equal to the merge. Left: the editor's load of a user's layer
(`--overlay=`, overlay_document) still merges the stack in the game, and the map tests merge their own layers (an open design
question on feat/split, RIP.md RIP6).
