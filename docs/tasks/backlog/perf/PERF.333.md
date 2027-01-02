---
id: "PERF.333"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shader review"
verification: {"measurement": "Cut test reads at most about 10 textures a pixel in a full town bucket with the same points cut"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Cut grid mirror test and tools/land_shader_size.py --gate"
deep_check: "Three renderer compile draws and a difference picture of Bree from above"
track: "Shaders"
implementers: ["Shader review", "c0168a33-56c9-5e61-bb84-9c5f7681ab7a"]
stage: "in-progress"
branch: "perf/land-cuts-0102"
worktree: "land-cuts"
stage_note: "One read a record, buckets of 32 units"
assignment: {"session": "c0168a33-56c9-5e61-bb84-9c5f7681ab7a", "name": "Shader review", "machine": "archalpha", "worktree": "land-cuts", "branch": "perf/land-cuts-0102", "started": "2027-01-02T15:41:26Z"}
---

# PERF.333 — The land's cut test reads up to 252 textures a pixel in towns: one read a record and smaller buckets
## Goal and scope

Request: the user, 2027-01-02: "Files 7 tickets, research deeper on all of them. I am very interested in 1, 2, 4", then "Keep working". Found while building the read count of FIX.2568; it is the hiding test of PERF.330, with its own cure.
Outcome: the test "is this land pixel inside a cut" costs a handful of reads wherever the player stands, with the same pixels cut as today.
Depends on: none. PERF.330 and PERF.331 count on top of it.
Constraints: ADR 0553 and the 6,000 instruction gate; ADR 0293 (at most 16 textures a shader: the land has 15, so no new texture); the approved land look unchanged.

Fact and owner: the cut grid is `src/runtime/world/land_cut_grid.gd` (class LandCutGrid), read by `in_land_cut` in `src/runtime/world/shaders/land_shell.gdshaderinc`.

## Acceptance

- A land pixel reads at most about 10 textures for the cut test in a bucket full of rooms (today up to 252 when it is in none of them, 379 counted with every branch taken).
- The same points are cut: `LandCutGrid.cuts_at` and the shader agree on a grid of sample points for a town layout, before and after.
- No bucket can hold more cuts than the shader reads (today a bucket over 63 logs an error and drops the rest).
- `tools/land_shader_size.py --gate` passes and the reads gate goes down by what was saved.

## Validation

`tests/test_land_shader.py` (size and reads), the cut grid's own test, `shader_compile_smoke` on three renderers, one difference picture of Bree from above.

## Decisions and evidence

How it works today (read at 3ea7e1d927):
- Every held room that draws its own floor is one cut rectangle (`world_terrain.gd:582` `floor_cuts`), beside the cuts of ways, houses and plates.
- The rectangles are sorted into buckets of 128 units (`LandCutGrid.BUCKET`): 8 by 8 rooms, so a town bucket holds up to 64 floor cuts plus the others. A bucket keeps at most 63 (`HELD_MOST`); more logs "bucket %d holds %d cuts, the shader reads %d" and the rest are not cut.
- The records sit in `land_window`, a one-channel float picture, five texels a record. `in_land_cut` (`land_shell.gdshaderinc:89-116`) walks every record of the pixel's bucket: four reads for the rectangle, and only when the pixel is inside it a fifth and a noise read.
- So a land pixel in a town bucket that lies in no cut (a street left to the land, a garden, the land round the town within the bucket) reads up to 63 x 4 = 252 texels and then goes on with the whole shader. A pixel inside a cut stops at the first hit, on average halfway.
- On Forward+ the test runs twice a pixel: the depth pre-pass needs it for the discard, and the colour pass again.

`tools/land_shader_size.py` (FIX.2568) counts 548 reads at most for land, 397 of them in the hiding test.

Proposal (Fable's), same picture:
1. One texel a record. Make `land_window` four-channel float: rectangle in one texel, rounding in the next (read only on a hit). 4 reads a record become 1. The detail mask and the sight marks in the same picture keep reading `.r`.
2. Smaller buckets: 32 units (2 by 2 rooms). A rectangle is already entered in every bucket it touches, so the result is the same; a bucket then holds about 4 to 9 records. More buckets to fill on the CPU when the held rooms change: measure `LandCutGrid.of` for a town.
3. With both, the cap of 63 cannot be reached by floors; keep the error, and make the build fail a test when a bucket is over.

Not known: how full the buckets really are in Bree and how much of the frame this is. Both come out of one run: log the largest bucket, and time the land with `land_cut_count` forced to 0.

## Handoff / resume

Updated: 2027-01-02
Commit: none; research only
Implemented: nothing yet
Validation: none yet
Next action: a fixer builds 1 and 2 with the CPU mirror test; the Godot checks wait for a free slot
Blockers / unverified: bucket occupancy in a real town and the share of the frame are unmeasured

## Note 2027-01-02

2027-01-02: branch perf/land-cuts-0102 @ fb21258933 (pushed, on top of fix/land-gate-0102). Window is four-channel float; a cut is two texels (rectangle; rounding read only on a hit); buckets 32 units, four spans a texel. Worst case a pixel 548 -> 359 reads (the counter takes 63 cuts a bucket; real occupancy unmeasured). 5872 instructions. Upload a compose: about 0.8 MB of bucket rows (estimate). Nothing run in Godot yet: owed shader_compile_smoke on three renderers, land_holes_smoke, one difference picture of Bree from above, bucket occupancy, then HELD_MOST and the reads gate lowered to what is measured. Second review running.

## Note 2027-01-02

2027-01-02, measured by the probe at the 32-unit grid: open country 15970: 35 cuts, 23 of 21,663 buckets filled, most in one bucket 12, mean 1.91; Bree 117635 and cave 105888: 27 cuts, 16 filled, most 12, mean 2.25; cave mouth 8604: 29 cuts, 20 of 25,317 filled, most 12. So a pixel tests at most 12 records (24 reads with hits) where the gate's worst case counts 63. The bucket rows are about 21,663 / 4 texels, about 87 KB a compose, not the megabytes estimated. The cuts are those near the player, not every room of a town: the ticket's '252 reads in a town bucket' was the code's limit, not what these views hold. Still owed: the same counts at the old 128-unit grid, the pictures main against branch, the gate.
