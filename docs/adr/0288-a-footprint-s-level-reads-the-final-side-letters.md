# 0288 — A footprint's level reads the final side letters
Status: accepted, revised in part by 0423
Date: 2026-12-07   Decided by: the Bake reshaping coordinator (the order fault of FIX.971, found in package nb1207e's proofs)
Tags: bake, land, spaces   Tickets: FIX.971   Supersedes: the order in 0286 ("solved before closed_sides measures the sides")

## Context
ADR 0286 solved a footprint's level before closed_sides measured the sides, and its `meets` list after them. On the bake of
9c186b2af7 the tunnel under Trail End took rule 1 ("front open", 124.96) from 123122's north side read open; closed_sides then shut
that side (a cliff), so the level came from a letter the final record does not hold and ground_edges_smoke found a room|foot seam.

## Decision
The last steps that write a side's letter (closed_sides, then the exits rule, side_record.apply_map()) run first; the level, the
`meets` list and the `left_off` report are then worked out together on those final letters (bake/footprint_levels.py:final()). No
rule of a footprint's level reads a letter a later step can change. The circular case, a level laid into the land the letters are
measured on, is FIX.976's design question.

## Consequences
A footprint whose front room's side closed_sides shuts takes rule 4 (the face), not rule 1; tests/test_footprint_levels.py holds
the rule. The planes stage's report keeps its shape (`footprint_levels` {by, unlevelled, left_off}).
