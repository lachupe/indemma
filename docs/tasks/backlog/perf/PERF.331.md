---
id: "PERF.331"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "c0168a33-56c9-5e61-bb84-9c5f7681ab7a"
verification: {"measurement": "Near-land GPU time down on the 37-tile spread and five road tiles with equal 8-bit output", "judgement": "Part B changes seen beside today by the user"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "PERF.261 harness: reads and time by stage, 8-bit outputs equal"
deep_check: "Three renderer compile draws and the user's look for each part B change"
track: "Shaders"
implementers: ["c0168a33-56c9-5e61-bb84-9c5f7681ab7a"]
stage: "in-progress"
branch: "perf/land-hidden-0102"
worktree: "land-hidden"
assignment: {"session": "c0168a33-56c9-5e61-bb84-9c5f7681ab7a", "name": "c0168a33-56c9-5e61-bb84-9c5f7681ab7a", "machine": "archalpha", "worktree": "land-hidden", "branch": "perf/land-hidden-0102", "started": "2027-01-02T17:39:29Z"}
---

# PERF.331 — Near land reads 45 to 105 textures a pixel: cut the reads that do not change the picture, then the ones that need a look
## Goal and scope

Request: the user, 2027-01-02, after a read-only review of all shaders ("Review shaders code for efficiency compatibility performance and well bullshit. Do they make sense??"): "Files 7 tickets, research deeper on all of them. I am very interested in 1, 2, 4 (?? move not finished to bake?)". This is finding 2 of that review. Reviewed at 3ea7e1d927; nothing was run in Godot.
Outcome: fewer texture reads per near-land pixel, first where the picture cannot change, then where the user looks at the result.
Depends on: PERF.330 shares the harness. Follows PERF.261 (near land, minus 12 percent) and PERF.288 (far land 10 reads to 3).
Constraints: ADR 0553; the 6,000 gate; "Forbidden: ... a second noise or hash beside the shared one, a look change without the user's look" (shader track).

Fact and owner: none changes for part A; part B changes how spots are drawn (owner: the land shader).

## Acceptance

- A table of reads per pixel by stage (hiding test, setup, ground blend, rock, spots, ways, weather, overlays, far) for a meadow, a road, a cliff and a town edge, before and after.
- Part A (same picture): isolated GPU time of the near-land function down by a measured amount on the 37-tile spread and the five road tiles of PERF.261, all 8-bit outputs equal.
- Part B (needs a look): each change shown to the user beside today before it lands.
- Mobile stays under 6,000 instructions.

## Validation

The PERF.261 harness (`<storage>/perf/near-terrain-1227/`: `timed.c`, `compare.py`, rounded comparison with a negative control). `tests/test_land_shader.py`, `shader_compile_smoke` on three renderers.

## Decisions and evidence

Reads counted by hand from the source at 3ea7e1d927 (worst case; the compiler reports 108 static texture instructions for land on Mobile, `tools/land_shader_size.py`):

| Stage | Where | Reads |
|---|---|---|
| Hiding test | `shell_left_out`: edge noise 1, `room_covers` 5 marks of 1 to 2 reads plus the detail window, cut-away 2, land cuts 1 plus 5 a record | 8 to 14 |
| Setup | way, facts twice, tone near and far, hills, crowns, hollow, told, m0, m1 | 12 to 14 |
| Ground blend | `grounds`: 3 share layers, up to 3 materials of 2 anisotropic reads | 9 |
| Rock | `rock_ratio`: 2 noise, up to 4 material reads of 2; `face_bands` 2 and the cliff layer | up to 13 |
| Spots | `spots`: 3 quarters, then 4 noise reads for each of up to 12 kinds | up to 51 |
| Ways | `ways` and up to two `way_look`: quarter, 3 noise, 3 room reads, materials, pools | up to 19 |
| Far | `far_walk`, only in the blend band or with the atlas | up to 10 |
| Overlays, weather | broad, grain, cover 4; zone lines 16 reads and a 16 by 16 loop; weather 9 value noises (36 integer hashes, no reads) | 6 to 22 |

A meadow pixel near the camera with two spot kinds comes to about 45; a road beside rock with many spot kinds to about 105. `land_look` and `land_slope` are anisotropic, so one read can be up to 16 taps at a shallow angle.

Part A, same picture (proposals, Fable's; each needs the 8-bit equality proof):
1. Open country skips the room test. `room_covers` reads five marks on every land pixel. `room_mask` has mipmaps and `shell_lines` already reads a blurred level of it: one read of a level that spans the 3 by 3 texels says "no room near" and ends the test. Caveat to settle first: the sight window (`sight_at`) can mark a texel the mask does not.
2. `place(layer + P_FACTS, ...)` is read twice with different positions (`land_near.gdshaderinc:437` and `:454`); check whether the first can use the second's value or a cheaper channel.
3. Spots end early with distance: `pull` fades by pixel size, yet a kind whose weight is already zero still reads its four noises.
4. The zone lines (`zone_vote`, `land_shell.gdshaderinc:304`): 16 reads and 256 comparisons a pixel while zones are shown. The zone map is small and changes rarely: a distance-to-border picture made once when the zones load gives the same line from one read.

Part B, picture changes slightly (needs the user's look):
5. Spots share their fine noise. Each kind reads the 3.7 scale and the 0.7 or 1.6 scale with its own seed (`size.zw`, `size.wz`), so nothing is shared. Two shared reads told apart by channel bring 4 reads a kind to 2 plus 2 for all.
6. Weather from the noise picture: three reads of `noise_map` for the nine value noises. Trades arithmetic for reads; only worth it if measured faster on the Intel laptop.
7. Anisotropy level of `land_look` and `land_slope` on the lower presets.

The user's question "move not finished to bake?": for the runtime land shader the move is done in what is decided (kinds, shares, tone, way offsets, cliffs all come from the place pictures). What stays per pixel is detail finer than the pictures hold: tone is stored at 0.5 unit a texel (2 texels a unit, 32 across a room) and the whole file is capped at 95,000,000 bytes (ADR 0553), while a close view has pixels of 0.01 to 0.05 units. Stones, ruts, kerbs, flower masks and rock grain at that size cannot be stored without breaking the cap, so they are repeating materials mixed by the baked shares. Candidates that could still move: item 4 (to load time) and the broad, low-frequency part of the spot masks (into the tone); both are in the list above. The unfinished part of the move is on the bake's side: FIX.2569.

## Handoff / resume

Updated: 2027-01-02
Commit: none; research only, read at 3ea7e1d927
Implemented: nothing yet
Validation: none yet
Next action: extend the PERF.261 harness to print reads and time by stage for the four places; then item 1
Blockers / unverified: read counts are from reading, not measured; no laptop figure

## Note 2027-01-02

2027-01-02, corrections after rereading the code at 326bc2c6f6 (Fable's). Part A item 1 is void: room_covers returns after the first mark when the pixel's own texel is no room (land_shell.gdshaderinc, k < 0: mark <= 0.5 returns false), so open country already pays one mark, not five; only pixels on a room texel read the four neighbours. Item 2 cannot be the same picture: the second P_FACTS read is at edge_at, which is moved by the wobble that the first read's sea share scales; the two positions differ. Left of part A: item 3 (spots leave early where their strength is 0) and a marked way whose show is 0 leaving before its grain reads; both wait for the share of pixels they reach, measured by the harness in <storage>/perf/near-terrain-0102/. Item 4 (zone lines) only costs while the zone overlay is shown and would need a texture slot; not started. Expectation, unmeasured: the same-picture savings are small and the larger ones are in part B.
