# 0060 — One room database as the source of every room input
Status: proposed
Date: 2026-11-12   Decided by: the user (direction); priority lowered the same day
Tags: data, readings, architecture   Tickets: FEAT.267

## The user's words
> ANY input should come from this database. Almost. Except mmapper.

> Keep performance in mind. Room info should profit. Easily extendable: in the long term it replaces everything we have on room data. Coordinates, everything mmapper has, additional knowledge, lore.

Later the same day: it "doesn't change much for the bake".

## Context
Room facts are spread over about 20 files (overlay, hand files, readings, vocabularies); a tool joins them only after the bake.

## Decision
Proposed: an input database every reading writes into and the bake, room card and dossier read; a separate drawn report
written after each bake. Migration one reader at a time, each step proven by an identical bake, old files deleted at the end.
Filed as FEAT.267 at low priority; room info first if built.

## Why
One source for room facts; but the user saw little gain for the bake.

## Sources
The coordinator's notes, 2026-11-12; FEAT.267.
