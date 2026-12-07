# 0289 — The land stage is computed in every pass and keeps no result in the store
Status: accepted
Date: 2026-12-07   Decided by: the user via the coordinator
Tags: bake, store, caches   Tickets: none

## The user's words
> So land store also blocks creation of the other, more important cache? then remove for sure

## Context
The coarse land stage of the world bake (`world_bake.land_stage`) kept its whole result as one piece of the bake store, under a digest
of its inputs (`bake/land_result.py`, `bake/land_digest.py`), and read it back in a later bake of the same inputs. Measured on a pair
of identical bakes of main (2026-12-07, the coordinator's clock tables):

- a read-back saves about 4.5 s per run of the stage, up to about 18 s a bake;
- a pass that read the land back told the story cache it had run code the cache's record cannot see, so the story cache kept no
  shifts: one of the two things that keep that cache from sparing the two trial passes, about 80 s a bake;
- a result read back under a key that misses an input is a stale land, and nothing downstream would notice.

## Decision
The land stage is computed in every pass of every bake, from its record (`land_lay.LandInputs`), the solve, Arda and the hand's
layers. No result of the stage is kept in the store and none is read back; there is no digest of the stage's inputs and no switch
that brings either back. The relief areas' land stays a piece of the pass's step (`bake/land_pieces.py`, kind `<step>.area`), and
the height windows stay pieces of theirs (`bake/solve_regions.py`).

## Why
The saving is small beside what it blocks and beside the risk of a stale land (Context).

## Consequences
- `bake/land_result.py`, `bake/land_digest.py` and their tests are gone; `tests/test_land_stage.py` holds the stage's own rules.
- The log no longer says "the land's inputs", "the land read back" or "the land kept in the store".
- The story cache still keeps nothing while a pass forks the window workers or reads a height window back: open.
- The pieces the removed code left in a store (kinds `land.<stage>.<pass>.result` and `land.<stage>.<pass>.inputs`) are read by
  nothing; no step removes a kind it never reads, so they stay until a one-off clean-up.

## Sources
The coordinator's notes and clock tables, 2026-12-07; the branch fix/land-store-out.
