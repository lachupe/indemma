---
id: "PERF.330"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "c0168a33-56c9-5e61-bb84-9c5f7681ab7a"
verification: {"measurement": "Hidden land pixels read at most the textures the hiding test and edge derivatives need; shown pixels unchanged"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Counting view of hidden-after-work and sunk land pixels in four views"
deep_check: "Isolated GPU time with a hidden share; difference pictures along outlines, cuts, cut-away and ring seams on Forward+ and Mobile"
track: "Shaders"
implementers: ["c0168a33-56c9-5e61-bb84-9c5f7681ab7a"]
stage: "in-progress"
branch: "perf/land-hidden-0102"
worktree: "land-hidden"
assignment: {"session": "c0168a33-56c9-5e61-bb84-9c5f7681ab7a", "name": "c0168a33-56c9-5e61-bb84-9c5f7681ab7a", "machine": "archalpha", "worktree": "land-hidden", "branch": "perf/land-hidden-0102", "started": "2027-01-02T17:39:20Z"}
---

# PERF.330 — Land pixels that end up hidden still run the whole land shader: skip the work, keep the edges steady
## Goal and scope

Request: the user, 2027-01-02, after a read-only review of all shaders ("Review shaders code for efficiency compatibility performance and well bullshit. Do they make sense??"): "Files 7 tickets, research deeper on all of them. I am very interested in 1, 2, 4 (?? move not finished to bake?)". This is finding 1 of that review. Reviewed at 3ea7e1d927; nothing was run in Godot.
Outcome: a land or cave-shell pixel that is going to be thrown away stops paying for the whole shader, and the pixels beside it look exactly as today.
Depends on: none. PERF.331 measures with the same harness.
Constraints: ADR 0553 (land read from the bake's pictures, 6,000 instruction gate); the shader track's acceptance (approved land look kept on every renderer); review 2026-12-21 finding F4 (no derivative taken after a discard).

Fact and owner: none changes.

## Acceptance

- A count, per view, of land pixels that run the near-land code and are then not shown (hidden by discard, or drawn under a room floor), on Forward+ and on Mobile, for: open country, Bree, a cave mouth, a cut-away view.
- Where that share is above a few percent of the screen, those pixels read at most the textures the hiding test and the edge derivatives need.
- Pictures before and after differ by nothing along room outlines, land cuts, the cut-away dither and ring seams (difference picture, both renderers).
- land stays under the 6,000 gate.

## Validation

Measurement first (a counting view, then the isolated harness of `<storage>/perf/near-terrain-1227/timed.c` with a hidden share added). `shader_compile_smoke` on the three renderers and `tests/test_land_shader.py` after the change. One difference-picture run.

## Decisions and evidence

What the code does today:
- `src/runtime/world/shaders/land_body.gdshaderinc:18` works out `hidden` first (`shell_left_out`), but `discard` is at line 53, after `land_near`, `far_walk`, `shell_lines` and two noise reads. `cave_shell_top.gdshader:249-262` discards after the whole triplanar stone work (12 anisotropic reads and the parallax).
- The room floor and the models do the opposite: discard first, derivatives after (`terrain_floor.gdshaderinc:274` then `dFdx` at 280 and `fwidth` at 384; `palette_opaque.gdshaderinc:168`). That is finding F4 of the 12-21 review, still open (plan step 5, no ticket).

Why the land discards late, and why a plain early discard is wrong: four values take a derivative of something computed, not of an input: `fwidth(toward...)` of the way direction read from the place picture (`land_near.gdshaderinc:433`), `fwidth(area)`, `fwidth(vote.x)` and `fwidth(grid_edge)` (`land_shell.gdshaderinc:364,375,385`), plus two `texture()` calls with implicit level (`land_body.gdshaderinc:36,45`). A shown pixel needs its hidden neighbour in the same 2x2 block to have computed them. The cut-away hides by a per-pixel dither (`land_shell.gdshaderinc:201`), so there nearly every shown pixel has a hidden neighbour: an early discard would break every filter in the cut-away.

Proposed way (proposal, Fable's): keep the one late `discard`, but hand `hidden` into `land_near` and return right after the way read and `turn` (2 reads), skip `far_walk`, `spots`, `grounds`, `rock_ratio`, `ways`, weather; turn the two implicit `texture()` calls into `textureGrad` with the inputs' own derivatives. A hidden pixel then reads about 12 to 15 textures, not 45 to 105. Shown pixels compute what they compute today.

Which pixels are hidden, from the code (sizes unmeasured):
1. Ring overlap. Eight rings (`land_rings.gd`: spacing 2, then 8, 16, ...). An outer ring's mesh leaves out a hole smaller than the finer ring's square by up to one snap step plus a guard cell a side; the band between is hidden by `inner` (`land_shell.gdshaderinc:176`). For ring 1 that band is up to about 24 units wide round a 384-unit square, up to a quarter of ring 0's area.
2. Room footprints. Vertices wholly inside a footprint are sunk 6 units (`land_vertex.gdshaderinc` `footprint_sunk`) and are NOT discarded (`room_covers` returns false when `sunk > 0`): under a floor they are overdraw. The band between the sunk vertices and the wandering outline (vertex spacing 2 in a 16-unit room: up to about 40 percent of a single room's square) and every room marked "top" (`FOOTPRINT_TOP`, never sunk) are discarded after full work.
3. Land cuts (`in_land_cut`), the cut-away, the world's edge.

By renderer: Forward+ has a depth pre-pass, and a shader with discard runs its own fragment there (12-21 review, F19: `scene_shader_forward_clustered.h:300`); the driver can drop what discard does not need, and sunk land fails the depth test in the colour pass. Mobile has no pre-pass: ring 0 is centred on the player, so it sorts nearest and is likely drawn before the floors; then every sunk land pixel under Bree's floors runs the whole near shader and is painted over. This is the case to measure first; if it holds, a cheap flat output for pixels whose three vertices are all sunk may be worth more than the discard fix. Open question for the fixer: can sunk land ever be seen (floors of the cut kind, `terrain_floor_cut`, show land through them)?

Cost scale known today: the isolated near-land function takes 12.5 to 21 microseconds per 65,536 pixels on an RTX 3060 Ti (`<storage>/perf/near-terrain-1227/results.md`), so about 0.4 to 0.65 ms for a full 1080p screen there; no figure exists for the Intel laptop.

## Handoff / resume

Updated: 2027-01-02
Commit: none; research only, read at 3ea7e1d927
Implemented: nothing yet
Validation: none yet
Next action: build the counting view (a debug colour for hidden-after-work and for sunk pixels) and take the four views on Forward+ and Mobile
Blockers / unverified: hidden share unmeasured; draw order of ring 0 against floors on Mobile unverified

## Note 2027-01-02

2027-01-02: branch perf/land-hidden-0102 @ 61912f27e8 (on top of perf/land-cuts-0102 merged with main). land_near takes hidden and returns after the way read and turn; the far walk is skipped for a hidden pixel; the two implicit-level noise reads and shell_lines still run for every pixel, so no textureGrad rewrite was needed and a shown pixel computes what it did. Mobile 5862 instructions. Nothing run in Godot. Owed: the counting probe (being built, tools/ only), its two reviews, one run on Forward+ and Mobile, before/after GPU time (tools/perf_quick.sh), difference pictures. Sunk land under floors is not changed yet: the count of sunk pixels seen and unseen decides.

## Note 2027-01-02

2027-01-02, first count (tools/land_hidden_probe.sh, Mobile, 1920x1080, branch @ a793028f16, <storage>/perf/land-hidden/after/mobile). Share of the screen with a land pixel that is thrown away after the hiding test, drawn over everything / nearer than the finished picture: open country from the high camera 0 / 0; the same place low to the horizon 4.01 / 0.96 percent, nearly all of it the overlap under a finer ring; cave mouth 8604 low to the horizon 12.11 / 3.74 percent (ring overlap 11.19, world's edge and the rest 1.09, land cuts 0.00). Bree 117635 and the cave 105888 are their own places and draw no world land at all: 0 land pixels. Sunk land (the varying sunk > 0): 0 pixels in all five views, seen or unseen; the ticket's 'sunk land under Bree's floors' does not exist, since Bree is not on the world land. Only mask value 254 (a space's blended foot) sinks; no view with one was taken. GPU time of a frame after the change, median of 120: 2.38, 3.40, 3.17, 3.68, 1.00 ms (RTX 3060 Ti, other jobs running). Before figures, before/after pictures and Forward+ are not taken yet: the coordinator asked at 19:14 for no new Godot runs until the release landing; the run is prepared (<storage>/shader-gate-0102/run-330.sh). Review (Opus, by reading): land and cave shell 'run it', no shown pixel found that can differ; its note: terrain_floor.gdshaderinc reads its stone at 311 before its last discard at 462, the same saving may be there (not looked at).
