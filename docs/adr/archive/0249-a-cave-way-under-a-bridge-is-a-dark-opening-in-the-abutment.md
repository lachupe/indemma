# 0249 — A cave way under a bridge is a dark opening in the abutment
Status: superseded by 0494
Date: 2026-12-04   Decided by: the user via the coordinator
Tags: caves, entrances, water, bridges   Tickets: FIX.904

## The user's words
> Dark opening in the abutment

(Taste calls of the 12-03 night plan, Q4: how a cave mouth under a bridge or behind water should look; example Tharbad's 11595 N,
the crack into A Dark Tunnel.)

## Context
A way into a cave from a room of water with no pocket cut for it was drawn as the rock at the waterline (`water_rock`, BankMouth),
Fable's default, under a bridge too: a boulder with a hole standing in the river under the deck.

## Decision
A cave way with no pocket whose room of water lies under a bridge's deck draws the word `abutment_opening`: a dark opening cut into the
bridge's stone abutment, on the abutment's face at the way's side, its sill at the water, never a rock standing in the water. The word is
decided only in `bake/mouth_choice.py` (`drawn_table()`, fact wayin.drawn); the game draws it (`CaveMouth.build_abutment_opening()`, the one
upright dark opening `OpeningDark.arch_fan()` the waterfall's opening uses too). A way at water with no bridge over it keeps `water_rock`;
a pocket the land stage seated stays its pocket.

## Why
Not recorded beyond the words.

## Consequences
Overturns Fable's `water_rock` default for the case under a bridge (only that case). Refines 0132 (water mouths are always drawn).
Open: where no abutment is drawn (a bridge with a model, a bridge in a place's own frame) the opening brings its own block of the
abutment's stone round it; a deck lower than the opening is not read.

## Sources
FIX.904; the coordinator's decisions record, 2026-12-04.
