# 0166 — In the Blue Mountains halls the great cavern and its pool are rough natural rock; every other walled room is dwarven
Status: superseded by 0490
Date: 2026-11-29   Decided by: the user
Tags: walls, kits, culture, blue-mountains, caves   Tickets: FIX.537, FEAT.285

## The user's words
> Rough natural rock (Recommended)

The user's choice, 2026-11-29, when asked how the walls of the great cavern Gabil Felak should look: rough natural rock, or the
dwarves' cut stone like the rest of the halls.

## Context
Trial 1128f showed the halls' walls as a patchwork of rubble and ashlar: rooms switched dressing on "rough" words or a neighbour's
look, against 0104. The rebuilt rule (`ComplexRule`, FIX.537) gives a complex its people's kit everywhere; the one open question
was the cavern, whose rooms read as natural ("lost in darkness", the three mountains standing in it).

## Decision
- The Dwarven Halls of the Blue Mountains are one complex (`complex: true`, culture dwarven, `data/overlays/regions.json`).
- Gabil Felak's eight rooms (60-64, 67, 68, 73) and the pool between the mountains, Zaram Durinul (66), are stated natural by hand
  (`masonry: natural`, `data/overlays/readings.json`) and wear rough natural rock.
- Every other walled room of the halls wears the dwarven kit. A room whose own words say it is unfinished (walls scarred by picks)
  wears the dwarven kit's cut, unfinished stone (`dwarven_cut`), never rubble.

## Why
The cavern is a natural cave the dwarves built their city in; the rest is their own work.

## Consequences
Refines 0104 (one dressing per complex): a hand statement of natural masonry is how a complex keeps a natural cave inside it.
The cavern's ceiling (FIX.691) and the mountains' models (FEAT.285) are separate work.

## Sources
FIX.537, FEAT.285; ADR 0104; trial 1128f pictures; the user to the Blue Mountains session, 2026-11-29.
