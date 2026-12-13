---
id: "FEAT.602"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.602 — Draw far tiles without Godot (8f)
## Goal and scope

Step 8f (367.9 s cold) draws dirty tiles in `bake/steps/far_tiles.gd`. Replace the draw in
`bake/far/far_levels.py` with Python or a native kernel called by Python. Read land and layout pieces,
retain selective drawing and packing, and leave the binary files to the final exporter. Part of FEAT.586.

## Acceptance

- 8f starts no Godot. Compare with an independent Godot draw of the same inputs. Require identical level
  specifications and tile keys. The four `far_levels.*.bin` parts contain three levels (texel sizes 2, 8, 32),
  each with passes 0, 1 and 2.
- Pack both draws through the same mip builder and BC3 encoder. For each level and pass report the maximum
  absolute RGBA8 channel difference across every tile, mip and texel including the apron, after decoding BC3
  and cropping block padding. Each maximum must be **at most 2 out of 255** (`bake/far/far_levels_file.py`,
  `hold()` and `TOLERANCE`). Compressed bytes may differ.
- Keep the separate check that exported blobs match `far_packed.tile`. That check in
  `bake/tools/verify.py` alone cannot detect an incorrect renderer.

## Validation

Set `work` to a prepared scratch run through 8x with its matching store and the same ground pictures.

```sh
python3 -m bake.step_folders try 8f --work="$work"
```

Keep the old Godot run separate from the candidate store so the candidate draws every reference tile cold.
Run the comparison above and test that a missing tile or an over-limit channel fails.

Run the Python rule tests and quick gate. For FEAT.586 the coordinator compares a cold release with the same-input
whole-map reference, replays unchanged inputs with no recomputation, then checks a one-room edit against a clean
bake of the edit. Record which pieces changed. Timings are advisory.

## Decisions and evidence

Cold times come from [The release steps, one by one](../../../current/bake-pipeline.md#the-release-steps-one-by-one-measured-2026-12-12) (2026-12-12).

## Handoff / resume

Updated: 2026-12-13
Branch: feat/bake-602b-draw (w602b)
Implemented: the verification side only. `bake/far/far_levels_file.py` `hold_blobs()` and `worst_by_pass()` report the worst
RGBA8 channel per level and pass after BC3 decode (`hold()` reads two folders through them); tests in
`tests/test_far_levels_file.py` (class Hold) show a missing tile and a channel over `TOLERANCE` fail and a draw at the tolerance holds.
Not done, by the owner's ruling 2026-12-13: no numpy port of the draw. The LAND_BAKE shader is loaded by the game
(`src/runtime/world/land_bake.gd`) and GroundRaster is runtime code, so a Python twin would be a second owner of the land's look
(AGENTS principle 1). 8f stays a Godot step under the folder rule; its "no Godot" goal moves to a C++ core ticket.
Evidence: the bake build's active shader is about 5030 lines after includes and defines (Forward+, GROUND_SURFACE and
MOUNTAIN_SURFACE on), with 159 texture reads and 30 derivative calls.
Validation: `python3 -m pytest -q tests/test_far_levels_file.py tests/test_far_levels.py` on the test machine, 39 passed.
