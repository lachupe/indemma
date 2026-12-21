# 0119 — The relief reading is the land's height prior everywhere and always
Status: superseded by 0471
Date: 2026-11-01   Decided by: the user
Tags: heights, readings, land, pandora

## The user's words
Not quoted; recorded as the user's rule on 2026-11-01.

## Context
A worker removing Pandora holds also switched off the relief reading as "Pandora-derived"; the Misty Mountains summits fell
from 167 to 86 m and lost their snow.

## Decision
- The relief reading (`tools/relief_read.py`: each outdoor room's place between valley floor and summit, read from its name and
  description against the heightmap) is a reading, not Pandora data, and is on everywhere as the land's height prior, not only
  in the Misty block.
- Removing Pandora inputs never disables or bypasses it; strip only the Pandora inputs it took (slopes, z orders, mask).
- Moria is a special case for now, to be revisited.

## Why
Pandora gave positions only, never heights.

## Consequences
Refines [0005](../0005-pandora-z-is-an-order.md). Pandora's role: [0118](0118-pandora-only-seeds-positions.md).

## Sources
The coordinator's notes, 2026-11-01; tools/relief_read.py.
