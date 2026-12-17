# 0291 — A height window's key holds per room exactly the values its solve takes
Status: accepted
Date: 2026-12-07   Decided by: the coordinator (the design rule of the height windows store), under the user's rule below
Tags: bake, store, caches   Tickets: FIX.995

## The user's words
None recorded for this store. The rule it applies is the user's of 2026-12-05 (AGENTS.md, Principles):
> Do not quick fi, solve the root cause.

## Context
A bake keeps each height window's solve (`bake/solve_regions.py`) as a piece of its pass's step and reads it back when the window's
key is equal and every file the solve read still holds what it held. A hand entry in `data/overlays/readings.json` that moves no
height (one room's `materials`, followed by a found refresh that rewrote only found.json's header) re-solved all 11 windows in each
of the three passes, about 85 s a bake (FIX.995): the solve read readings.json whole, found.json was a whole-file read of every window,
and found.json's header (`layers.placements`, a sum over every overlay layer) was part of every key.

## Decision
A height window's key holds, per room drawn in the window, exactly the values its solve takes, by value, and nothing whole-file and no
provenance (header stamps, sums of other layers, dates). A file every value of which the solve takes is keyed so is left out of the
window's recorded reads (`world_bake.window_leave()`); a file the solve takes anything else from stays in the reads until that is keyed
too. One owner hands the solve and the key the same values: for the hand's readings `bake/hand_layers.py solve_rows()` (a room's
`elevation`, `waterfall` and `side_kinds`), which the solve's readers take their rows from.

## Why
A key that holds a whole file or a provenance stamp re-solves every window for an edit that moves no height; a key that misses a value
the solve takes reads a stale height back with nothing downstream to notice. Per room, by value, from the one reader the solve uses, is
neither.

## Consequences
- readings.json and found.json (`--found`) are no longer recorded reads of a window; found.json's header is no part of any key
  (`world_bake.SOURCE_PROVENANCE`). The values each held are listed in FIX.995.
- tests/test_warm_read_back.py `KeyedByValue` holds the rule on a made-up map: an edit that moves no value reads every window back, an
  edit of a value solves the windows holding its room and no other.
- The other whole-file reads and whole-value members of the key (the other hand layers, the settle, reading_facts.json, the spaces and
  paths whole) still re-solve every window when they change: follow-ups in FIX.995.

## Sources
The diagnosis `<storage>/bake-model/switch/HEIGHT-WINDOW-KEY.md`; the clock table `BAKE-CLOCKS-peredit1207.md` beside it; the branch
fix/height-window-key.
