# 0153 — The raw Meshy sources get a backup, not a second copy on the laptop
Status: superseded by 0485
Date: 2026-11-28   Decided by: the user
Tags: models, assets, store, meshy

## The user's words
> We will make a backup, no copies to laptop.

(Answer to: second copy of the 11 GB raw Meshy sources in `keep/meshy`?)

## Context
[0024](0024-raw-sources-in-keep.md) keeps raw sources in `keep/`, which the user syncs by hand. The question was
whether the laptop should hold a second working copy.

## Decision
The raw Meshy sources (`keep/meshy`, about 11 GB) are backed up; they are not copied to the laptop.

## Why
The user wants safety through a backup, not a duplicate working tree.

## Consequences
Refines [0024](0024-raw-sources-in-keep.md): `keep/` stays on the desktop; laptop sessions work from the catalogue and
the store only. How and where the backup is made is the user's to do.

## Sources
The coordinator's notes, 2026-11-28.
