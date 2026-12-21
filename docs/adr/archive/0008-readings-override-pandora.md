# 0008 — A room reading overrides Pandora and rule layouts; the user's hand corrections stand over both
Status: superseded by 0471
Date: 2026-10-08   Decided by: the user
Tags: readings, layout, pandora

## The user's words
> Pandora is NOT perfect, apply what the reader says. I will manually fix again, if I wont like it. The same applies to moria. Pandora is NOT 100% best layout. On the other hand it mostly followed the natural graph of exits, and thus might be better then mmapper, but still not perfect

> we should land as many place readings as possible, and only then start manual editing the map

## Context
Place readings of the room texts disagreed with hand/Pandora layouts, Moria among them.

## Decision
A reading of the room texts overrides Pandora and rule layouts. Land as many place readings as possible first, then
edit by hand. The user's own hand corrections still stand over a reading (the coordinator's reading of the quote).

## Why
Pandora mostly follows the exit graph but is not the best layout; the readings carry the text's facts.

## Consequences
Layer order is `MapOverlay.DEFAULTS`; see [0010](../0010-edits-are-overlay-entries.md) and [0020](0020-pandora-layer-applied-and-done.md).

## Sources
The coordinator's notes, 2026-10-08.
