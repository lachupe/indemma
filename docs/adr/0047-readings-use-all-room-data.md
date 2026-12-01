# 0047 — Readings use all of a room's data together, across rooms; the room name is the strongest
Status: accepted
Date: 2026-11-11; record design 2026-11-12   Decided by: the user
Tags: readings, data

## The user's words
> Do not rush this ... the most important step.

## Context
Past readings missed facts in names and descriptions ("Top of a Tree", "Canyon", "Dense trees surrounding").

## Decision
- A reading uses all data together: area and zone lore, the room name (strongest), the description, terrain, exits and
  door names.
- Cross-room readings: ridges along exit lines, upper and lower rooms, waterfall pairs, canyon runs, cave systems with
  surface mouths, deltas, forest patches, towns inside and outside; instances, entrances and landmarks; special
  buildings and complexes; rooms without a proper floor.
- One combined record per room (shown in the room info/details dialog), with a drawn-vs-missing comparison.
- Keep amounts with exact numbers and quantifiers, tree species/age/canopy, enclosure. Storey height is variable per room.
- Paid runs have a hard stop per run and a budget the user sets.

## Why
Readings that see one field at a time miss the facts the user knows are there.

## Consequences
Nothing read is dropped ([0055](0055-never-drop-data.md)). A single room database is a later proposal ([0060](0060-one-room-database.md)).

## Sources
The coordinator's notes, 2026-11-11 and 2026-11-12.
