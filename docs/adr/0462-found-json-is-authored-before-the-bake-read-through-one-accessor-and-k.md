# 0462 — found.json is authored before the bake, read through one accessor and keyed by the data the bake reads
Status: accepted
Date: 2026-12-21   Decided by: the user (2026-12-14, the data rule); 0352 (2026-12-13, the step removal) names no decider
Tags: bake, architecture   Tickets: FEAT.605

Note: Accepted (merges two accepted decisions; no new rule).

## Evidence
- 2026-12-14: "the found tool affects the bake ONLY through found.json's data, and only an actual change of the DATA the bake reads may
  trigger a rebake: not formatting, key order, the header's time, review state (held/retired/found diff), or parts no bake step reads."
  (0354)

## Decision
**Authoring, not a bake step** (from 0352)
1. `tools/found_refresh.sh` and `tools/readings_sides.py` are authoring tools. Authors and `tools/land_package.sh` run them before
   committing map or overlay changes. The release bake has no step 1 or 1s and changes no tracked file under `data/overlays/`.
2. Before `bake_store_driver begin`, `bake/release.sh --run` runs `python3 -m bake.layout_py.found_fresh --map="$map"`. It refuses to
   start when found.json is missing, lacks `bake`, has a stale `bake.layers` stamp, was made from other inputs than now (the header's
   rules hash, `rule_inputs` and `layout_inputs` against today's fingerprints of the code and the shipped layers) or carries baked
   land or placement data; or when readings_sides.json disagrees with `bake/inputs/readings_sides.py build()`.

**One accessor** (from 0354)
3. `bake/shared/found_layer.py` is the one accessor for bake code. `load()` is the one function that opens the file; every reader goes
   through `load()`, `view()`, `PATH` or `REL`. `view()` is what the bake reads: `world`, `schema`; of the header `format` and
   `steps`; `spaces` and `rooms` whole; `bake` but its stamp, map name and counts; of `facts` the sky, the masonry and the chambers.
4. Outside the view, so no change of the bake's input: the header's `made`, `tool` and `census`, the review state `held` and `retired`, the
   facts no step reads (`maze`, `aloft`), the bake section's map name and counts, the text's layout and key order, a whole number
   written as 1.0.
5. `found_layer.sum_of()` is the one sum: the sha256 of the view with sorted keys, every exactly whole number one value however written, of
   any size (exact decimals, `exact()`). The step folders' sums, the bake's input sums, a recorded read, the call cache and the task
   store key found.json by it. The file is an overlay layer, so it is in no code key (0356).
6. A read through `load()` is recorded as the view's (`reads` kind "v"), whatever the file is called, and stands for its bytes and its
   stat. The store holds the canonical view.
7. A file that is no JSON object is refused. A missing or unreadable one is refused by every bake reader, never read as empty: no bake
   function catches that into a value or asks first whether the file is there. A tool may treat a missing file as nothing found yet.
8. The stamps (the header's `rules` and `layers`, the bake section's `layers`) say whether the data is still valid, not what it is. They
   are read apart (`found_layer.stamps()`) and keyed nowhere; a stamp never rebakes and never passes silently. The guard is point 2;
   `found_bake()` refuses a bake section stamped for other layers. world.json records the data sum it was baked from and overlay.var
   carries the view, neither the stamps. The found tool's layer (`overlay_load.lay_found()`, on step 8's path through
   `found_tool.land()`) is laid only with its stamps.
9. Tools read through `load()` too: its view, or `load(part=document)`, the whole file, for the authoring and status verbs. The accessor needs
   the standard library alone.
10. `tests/test_found_layer_sum.py` holds ratchets at 0: no bake string names the file as a path; no tool spells its path; no `open()` in
    bake/ or tools/ is handed it; no bake reader catches a missing file into a value.

## Why
Several readers with sums that disagreed left a step stale on one edit and rebaked everything on another. A refresh inside the bake ran after
the ingest, so the store never saw it.

## Consequences
- A part a step starts to read must enter `view()` in the same change; otherwise the step bakes stale.
- The found tool's own verbs (`found_fresh`, `found_review`, Godot's `run` and `refresh`) read and write the whole file: they author it.

## Replaces
- 0352: carried in 1, 2. Dropped: the removal steps (done).
- 0354: carried in 3-10. Dropped: decision 2's Godot code stamp and the last consequence (0356); the one-time rebake.

## Sources
ADRs 0352, 0354, 0356; `bake/shared/found_layer.py`; `bake/layout_py/found_fresh.py`; `tests/test_found_layer_sum.py`,
`tests/found_reads_support.py`, `tests/found_fresh_smoke.gd`, `tests/test_readings_sides.py`.
