---
id: "FEAT.443"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.443 — Crisper mountains from the 32k ME-DEM: detail heights, landform colour, adaptive fine grid (POC poc/dem32k)
## Goal and scope

The mountains should read as crisp ridges and gullies at map and wide distance (the user, 2026-11-30, comparing with a
web map of Middle-earth built on the same data: "It seems to have a clearer image, crisper heights"), without changing
room floors or playability. Today the land's heights come from the 8-bit 10k ME-DEM (a JPEG), shrunk to 4000 px,
blurred, laid at 2 texels a cell (about 650 m a sample) and solved round the rooms; colour and classes are 2 texels a
cell too. The 32k ME-DEM (16-bit, 62 m a pixel; bburns/Arda release dem-32k-v1, about 1 GB) holds the relief we drop.

Owned paths (when taken up): bake/arda.py and bake/arda_cache.py (a 32k source), a detail stage after the planes stage
in tools/world_bake.py, height_fine.bin's writer, world_terrain.gdshader and world_surface.gd (the detail map),
data/world/bake.json (sources), docs/current/bake-pipeline.md. The 32k source goes to the library, never the release
(ADR 0196/0198).

## Acceptance

- The 32k is read at full 16-bit depth through the bake's warp (the POC's check: correlation 0.998 with the bake's 10k
  level on the Misty box, 0.986 on the full box).
- Relief finer than a cell is added to the fine heights away from rooms (none within 1 cell, whole from 2.5) and off
  water; room floors, steps and the story's checks are unchanged.
- A landform colour (crest lighter, gully darker, snow by ridge and slope) at a strength the user accepts in
  pictures: muted, no white bands, no knife-edge spikes up close.
- The fine grid is adaptive (16 points a cell only where the land is rugged, 8 elsewhere), or the user decides
  otherwise after seeing the full-16 upper bound.
- Sizes stated before a landing: height_fine.bin, the detail map, the release delta.

## Validation

The bake's verify (height.bin is the mean of the fine points, floors flat); the plain quick gate; off-screen captures on
arch before/after at play, wide, far and map distance (the POC's views-full.txt: the Shire, Bywater, the Old Ford, the
Fords of Isen, Caradhras, the Redhorn, the Misty Mountains).

## Decisions and evidence

- POC (throwaway, never lands): branch poc/dem32k @ a6e292d0f (pushed; tools/poc/play.sh, f16.sh and views-full.txt in it too), worktree ~/mume/indemma-dem32k on arch, outputs <storage>/poc-dem32k/ (sources src/, full8d = the full map
  with the kit at 8 points a cell, o16d = the Misty box at 16, captures caps-*/capsF-*, sheets/, play.sh to play one).
  Tool: tools/poc/dem32k_detail.py (re-runs only read+fit with scratch caches, then adds the detail and writes
  dem_detail.png: RG slope, B weight, A landform).
- Measured, full map at 8 points a cell: height_fine.bin 52.4 MB today, 45.9 MB with the 32k detail (it compresses
  better); dem_detail.png 51.2 MB; net about +45 MB on a 271 MB data/world.
- Seen (sheets F-*.png): the Misty Mountains at map distance (8816-huge) gain crisp ridges, the best result; mid
  distance gains ridge structure; up close (8707-wide) full strength gives knife-edge spikes and white snow bands
  ("They do not look that natural and pretty to be honest", the user). The lowlands barely change. Next try: detail
  heights at half strength, landform softer (blends, not thresholds; snow by slope too, greyed).
- The Caves fine16 POC's box bake (poc/fine16-tmp) renders with flecks and a dark band (its paint/cover made for the box,
  the rest linked): judge only full-map bakes.
- Adaptive estimate: 9.1% of all cells (14% of land) hold more than 4 units of height range today: 16 there and 8
  elsewhere is about 66-80 MB of heights against roughly 180-210 MB for a full 16. The user: "It just feels a waste to
  invest fine16 into every corner, where we dont even have a map."
- The full-map FINE16 bake (job dem32k-f16b, <storage>/poc-dem32k/f16.sh: waits for no package, MemoryMax 24G) was
  stopped by the user after 11 minutes; it had never run before. Restart: tools/job.sh start dem32k-f16c --
  <storage>/poc-dem32k/f16.sh.
- Licence: the 32k carries the same open question as the 10k (ME-DEM's makers); ask in the Arda letter (FEAT.440 notes).
- Joint ticket (2026-12-01): this ticket also carries the Caves track's FINE16 question ("Should the whole map move
  to FINE16, or stay at FINE8?"): fine16 waits (the user, 2026-12-01: "wait with that"). Caves POC poc/fine16-tmp @ 03dca20b1 (arch only, never lands), worktree
  ~/mume/indemma-poc-fine16, outputs <storage>/tmp/poc-fine16-r12 (FINE8 box), -r13 (FINE16 box), -sheets (main / fine8 /
  fine16 for 118528 15158 15164 15254 8209 8301 8363 8440 8510 8638 8707 9606); -r2, -r6..r11 are failed tries.
  Seen: the FINE8 box matches main (the box bake is sound); FINE16 is crisper at play distance, nearly the same far
  away, and changes shapes (8440's spire becomes a flat block, 8638 gains a rounded ridge); water edges turn blocky at
  8363 (The Ford) and 8440. The Redhorn strip (15158, 15164, 15254) draws no land in BOTH box bakes, so the box cut
  (bake/box_inputs.py clip() or the box clamp) is the likely cause, not FINE16; not diagnosed. Replay offline, no bake:
  tools/planes_faces_stage.py in the POC worktree (2-3 min, POC_TRACE=1). The POC's texel fixes (FINE // 2 in
  planes_faces.py, mouth_grid.py, massifs.py) must be redone on a proper branch if FINE16 is chosen.
- Retries reviewed 2026-12-01: the "-half" sheets are half-size copies of the same full-strength runs, so the
  half-strength tune pass has not run yet. Full map at 8 (sheets F-*): the Misty Mountains at map distance (8816-huge)
  gain crisp ridges; 8707 wide still shows the knife-edge spikes and white snow bands; in the lowlands
  (2432-huge, the Shire) the detail adds faint diagonal streaks and one long ridge line west of the Brandywine, which
  the tune must remove or keep off the plains. dem32k-detail failed once (exit 1) and passed on the re-run (o16d);
  dem32k-f16 failed at once (rc 127, launcher), dem32k-f16b was stopped by the user after 11 min (exit 143) in the
  land stage (misty-block and redhorn solved), so no full-16 numbers exist.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none here (POC: poc/dem32k @ a6e292d0f)
Implemented: POC only
Validation: captures in <storage>/poc-dem32k (caps-* Misty box, capsF-* full map at 8)
Next action (parked by the user 2026-12-01, "lets leave it for now"): 1) diagnose the Redhorn gap and FINE16 water
edges offline; 2) tune strengths on full8d (half heights, soft landform, no lowland streaks) and re-capture;
3) only then the full-16 or adaptive bake (dem32k-f16c) and the user's FINE16 decision
Blockers / unverified: the full-16 bake never ran to the end; the Redhorn gap; the ME-DEM licence

## Refresh 2026-12-22

Parked by the user on 2026-12-01, "lets leave it for now", and on FINE16 "wait with that". The status still says open; nothing here is to be started without a new word.
