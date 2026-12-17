# 0186 — Dwarven halls take their floor, pillars and ceiling by the kind of hall, from their words
Status: accepted
Date: 2026-11-30   Decided by: the user
Tags: rooms, floors, ceilings, dwarven   Tickets: FEAT.420, FEAT.285

## The user's words
> "Shall we review some bigger changes? Columns holding the ceiling? Colours of the tiles? the tiles? Murals? Shall we get more assistance images first?"

Then, shown the look studies (L1-L8) and asked: floors "Yes, per hall kind (Recommended)"; columns "Grand and long halls (Recommended)"; ceilings "Both (Recommended)" (Trader's Way's painted sky and the crafts street's carved tracery).

## Context
The Blue Mountains halls drew one dwarven floor everywhere (`common`, or `grand` by name words) and plain stone ceilings; their
words describe very different halls: a ruby avenue with a polished floor, a drab street of homes, a shrine, a market under a painted
sky, a crafts hall with an intricate stone ceiling. Look studies were painted for each (FEAT.420).

## Decision
- A dwarven room's floor is its hall kind's: grand (grey and dark red granite squares with a border), common (grey ashlar of mixed
  sizes), homes (large plain slabs), shrine (blue-grey slate in a star), market (warm sandstone); a natural cavern stays rock.
  The kind comes from the room's words (a word file), never a room list.
- Grand halls and long avenues stand with square pillars along their walls carrying the ceiling; caverns and small rooms have none.
- A room's ceiling may take a look its words name: a painted sky, carved tracery.

## Why
The user's choice from the look studies; each hall should read as what its words say.

## Consequences
Refines FEAT.313's two dwarven floors (grand, common) into five. New tileable pictures for the floors and ceilings; a dwarven square
pillar model. The variant is a bake input (tools/readings_materials.py): it lands with a bake.

## Sources
FEAT.420; mume3d-knowledge generations/image-batches/2026-11-30-bm-halls-2-chatgpt.md (L1-L8).
