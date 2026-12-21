# 0239 — The bake builds only what a change reaches, kept by everything it reads
Status: superseded by 0472
Date: 2026-12-03   Decided by: the user (via the coordinator)
Tags: bake, architecture, process   Tickets: FEAT.207

## The user's words
> It feels like whatever we do, bake takes like an hour

> Please send a fable agent analysing and doing this.

"This" is the coordinator's plan, which the user quoted back: "What would actually change it: build only what a change reaches. The pieces
partly exist: the land solve keeps untouched tiles, there's a stage plan, and there's an old ticket for it (FEAT.207). It needs: 1. Measure
first: the untimed 7 minutes of stage 7, plus stages 4 and 5, about an hour of work and no new build. 2. Stage 2 redoes only the tiles around
the ledges instead of the whole map. 3. Planes, paint, cover and side pieces keep their untouched tiles, as the land solve already does. 4. The
one-core steps run in parallel."

Earlier, 2026-11-07 (FEAT.207): "Impact needs to be adaptively assessed. One room added somewhere on the edge does not change entire map. One
change in height possibly affects some rooms around, but it should not affect the whole map."

## Context
A release bake took 35 minutes on a quiet machine and 50 on a busy one, whatever the change (2026-12-03: edges 204 s, stage 1 774 s, stage 2
875 s). The measurement of that day (FEAT.207, slice of 2026-12-03) found two parts that were baked again although nothing they read had
changed: stage 2 solved the surface stage 1 had kept for it (the two stages read different desolation records, so their keys never met), and
the cave shell baked every cave in every release.

## Decision
A part of the bake whose inputs did not change is not baked again: its result is kept and read back. A kept result is keyed by everything the
part reads (its code, the files it opens, its arguments as bytes), never by an assumption that it was not touched; a miss costs time, a wrong
hit is not possible by construction. Two rules follow for any such store:

1. The key is made from what the code reads, and a test holds that nothing else is read (the cave shell's imports:
   tests/test_cave_shell_store.py; the stamp's reads: tests/test_bake_speedups.py).
2. A kept result is proven by bytes: the same inputs give the same output with the store cold, warm and off.

Two stages that are meant to share a result read their inputs from the same place: a stage never reads a record from "whatever folder it
writes into" when the other stage writes into another.

## Why
The user's words above: the bake's time should follow the size of the change.

## Consequences
- `bake/call_cache.py` `TaskStore` is the store for a step's pure tasks; the cave shell uses it. A new store of this kind uses it, or says why not.
- A release's stage 1 names the folder whose desolation record stage 2 reads (`world_bake.py --desolation-of`).
- Open, in FEAT.207: the desolation record made before the coarse bodies in the same bake (today it is the bake before's); the side pieces'
  land pass, the planes' join and the story passes, which are still baked whole.

## Sources
FEAT.207 (the slice of 2026-12-03, with the measured tables); docs/current/bake-pipeline.md; the coordinator's notes, 2026-12-03.
