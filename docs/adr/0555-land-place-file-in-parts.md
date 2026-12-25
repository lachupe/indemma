# 0555 — The land place file ships in four parts, whole tiles to a part
Status: accepted
Date: 2026-12-25   Decided by: the user
Tags: bake, release, land, perf   Tickets: PERF.216

## Evidence
2026-12-25, told that step 8n refused a land file near the 95 MB limit of the hosting service:

> Ok, this is because of github, i assume. But then we need to solve the problem of bigger file, not just reject it. Either split, archive or split on data level

## Context
Step 8n wrote one `data/world/land_place.bin` (about 86 MB) and refused anything over 95,000,000 bytes. A richer rooms picture
(`TONE_QUALITY` 96, 97 MB) did not fit, so the quality was held below the general value to stay under the limit.

## Decision
- The file is `land_place.0.bin` .. `land_place.3.bin`, as the far levels are (ADR 0312): `PARTS` and `PART_LIMIT` are
  `far_levels_file`'s, not copies.
- The split is on the data level: a tile's rows and frames stay whole in one part. Tiles go in order of (row, column) and fill
  a part until the next one would reach the limit. The same tiles give the same parts.
- Every part has the 64-byte head, with its index and the number of parts. Part 0 also holds the tile rows, the patch rows and the
  words; each tile row and patch row names the part its frames are in, with offsets inside that part. A part without tiles is a head alone.
- The game opens part 0 at start and reads a tile's frames by offset from the part the row names, on a worker. It never reads a
  part whole. A missing part, or a part of another version, count or index, is refused as a file; a damaged tile is noticed by its
  checksum as before.
- The bake raises only when the parts together cannot hold the tiles, or one tile alone exceeds the limit, and says to raise `PARTS`.
- The format version is 4. `ROOMS_QUALITY` and `ROOMS_PACKING` are removed: the rooms pictures use `TONE_QUALITY` and `PACKING`.

## Why
The user asked for a solution to the larger file, not a refusal. Parts under the limit follow the far levels' proven pattern
and keep tile reads by offset.

## Consequences
- Supersedes the one-file clause of 0553. The store, release packer and `.gitignore` list the four names as they do `far_levels.N.bin`.
- The total is under the sum of the part limits (380 MB); the rooms pictures grow (quality 96, packing 4).

## Sources
PERF.216; `bake/far/land_place_file.py`, `src/shared/map/land_place_file.gd`.
