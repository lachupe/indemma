# 0354 — The bake keys found.json by the data it reads
Status: accepted; superseded in part by [0356](0356-data-is-never-code-in-a-step-s-key.md) (Decision 2's Godot code stamp, the last Consequences bullet: found.json is in no code key)
Date: 2026-12-14
Tags: bake, architecture

## Context

The user, 2026-12-14: "the found tool affects the bake ONLY through found.json's data, and only an actual change of the DATA the bake
reads may trigger a rebake: not formatting, key order, the header's time, review state (held/retired/found diff), or parts no bake step
reads."

Before, found.json had several readers and several sums that did not agree. `bake/bake_inputs.py` summed the part
`bake/inputs/spaces.py found_read()` returned. But the layout port also read `rooms` (the rule's moves and banks) and the header's
`steps`, which that sum left out, so a change there left a step stale. The step keys (`bake/shared/manifest.py`, `bake/step_folders.py`)
and the recorded reads (`bake/shared/reads.py`) summed the file's bytes, so a rewrite of its layout or its header's time rebaked. The
store ingest and the layout port opened the file on their own.

## Decision

1. `bake/shared/found_layer.py` is the one accessor of the found layer for bake code. `view()` is what the bake reads of the parsed
   file: `world`, `schema`; of the header `format` and `steps`; `spaces` and `rooms` whole; `bake` but its stamp, map name and counts;
   of `facts` the sky, the masonry and the chambers. `load()` is the one function that opens the file. Every reader goes through
   `load()`, `view()`, `PATH` or `REL`.
2. `found_layer.sum_of()` is the one sum: `digest()` of the view, the sha256 with sorted keys, every exactly whole number one value
   however written, of any size (the sum reads the file with exact decimals, `found_layer.exact()`). The step keys, a Godot step's
   code stamp (`manifest.code_sha()`, room tiles included), the step folders' sums, the bake's input sums, a recorded read, the call cache and the task store
   (`bake/shared/call_cache.py`) all key found.json by it. A read through `load()` is recorded as the view's (`reads` kind "v"), whatever
   the file is called, and stands for its bytes and its stat. A file that is no JSON object is refused, not summed by its bytes; a
   missing or unreadable one is refused by every reader, never read as empty: `load()` raises and no bake function catches that into a
   value or asks first whether the file is there (a ratchet at 0 in `tests/test_found_layer_sum.py`, beside a test that runs each
   reader on a missing file; the authoring and status verbs are named apart); the store holds the canonical
   view, so a number written otherwise stores the same entry.
3. Left out of the view, so no change of the bake's input: the header's `made`, `tool` and `census`, the review state `held` and
   `retired`, the facts no step reads (`maze`, `aloft`), the bake section's map name and counts, the text's layout and key order, a
   whole number written as 1.0.
4. The stamps (the header's `rules` and `layers`, the bake section's `layers`) say whether the data is still valid, not what it is.
   They are read apart (`found_layer.stamps()`) and keyed nowhere. The guard is the release's preflight
   (`bake/layout_py/found_fresh.py`, ADR 0352): a stamp other than today's fingerprints of the code and the shipped layers refuses
   the release; `found_bake()` refuses a bake section stamped for other layers. A stamp never rebakes and never passes silently. The
   fingerprints themselves are of code and layers that every step depending on them already keys. world.json records the data sum
   it was baked from, not the stamps; overlay.var carries the view, not the stamps. The view and its stamps travel together: the
   found tool's layer (`overlay_load.lay_found()`, on step 8's path through `found_tool.land()`) is laid only with its stamps,
   as the stack's load lays it.
5. `tests/test_found_layer_sum.py` checks the rule, with ratchets at 0: no bake string names the file as a path; no tool spells its
   path; no open() in bake/ or tools/ is handed it, by name or through a name bound to it; and no bake reader, at any depth and
   under any import name, catches a missing file into a value or asks whether it is there but to refuse
   (`tests/found_reads_support.py`, pinned case by case in `tests/test_found_reads_support.py`). The tools read through
   `load()` too: its view, or `load(part=document)`, the whole file, for the authoring and status verbs. A tool may treat a missing
   file as nothing found yet; a bake reader may not. The accessor needs the standard library alone: it records a read only where
   `bake/shared/reads.py` is loaded, which every recording is.

## Consequences

- A part a step starts to read must enter `view()` in the same change; otherwise the step bakes stale. `view()` and its test are the
  one place to change.
- The found tool's own verbs (`found_fresh`, `found_review`, Godot's `run`/`refresh`) still read and write the whole file: they author
  it, they are not the bake.
- The key format changes once, so the first package after this landing rebakes the steps that read found.json.
- A Godot step's static reach (`bake/steps/far_tiles.gd` through `MapOverlay.DEFAULTS`) still names every shipped overlay, found.json
  among them. Those steps now key it by `sum_of()` too, but a change of the view rebakes them although they do not read it at run time.
