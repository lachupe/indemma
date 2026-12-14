# 0354 — The bake keys found.json by the data it reads
Status: accepted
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

1. `bake/shared/found_layer.py` is the one accessor of the found layer for bake code: `view()` is what the bake reads of the parsed
   file (`world`, `schema`; of the header `format`, `rules`, `steps`, `layers`; `spaces`, `rooms`, `bake` whole; of `facts` the sky,
   the masonry and the chambers), and `load()` reads it. Every reader goes through `load()`, `view()`, `PATH` or `REL`.
2. `found_layer.sum_of()` is the one sum: the sha256 of the view with sorted keys, its numbers as Godot parses them. The step keys, the
   step folders' sums, the bake's input sums and a recorded read's digest all key found.json by it.
3. Left out of the view, so no change of the bake's input: the header's `made`, `tool` and `census`, the review state `held` and
   `retired`, the facts no step reads (`maze`, `aloft`), the text's layout and key order, a whole number written as 1.0.
4. `tests/test_found_layer_sum.py` checks the rule, and a ratchet at 0 forbids any bake string that names the file as a path outside
   the accessor.

## Consequences

- A part a step starts to read must enter `view()` in the same change; otherwise the step bakes stale. `view()` and its test are the
  one place to change.
- The found tool's own verbs (`found_fresh`, `found_review`, Godot's `run`/`refresh`) still read and write the whole file: they author
  it, they are not the bake.
- The key format changes once, so the first package after this landing rebakes the steps that read found.json.
- A Godot step's static reach (`bake/steps/far_tiles.gd` through `MapOverlay.DEFAULTS`) still names every shipped overlay, found.json
  among them. Those steps now key it by `sum_of()` too, but a change of the view rebakes them although they do not read it at run time.
