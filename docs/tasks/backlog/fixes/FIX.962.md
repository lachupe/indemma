---
id: "FIX.962"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.962 — Bree: an open stepped hollow with a dark blue floor north of Old East Road 117089, by the Prancing Pony (roofed rooms of space:bree drawn without lid or walls)
## Goal and scope

The user, 2026-12-06 (verbatim): "Erm, on a screenshot, there is a cave like north west from the pony inn in bree, wtf is that? In open, kind of?"
Picture: <storage>/guide-final/laptop/views/p1-bree.png (laptop capture, main + feat/guide-shell-442, view p1-bree: 117089 orbit, pitch 0.8, size 21). At the top middle, inside a hedge, grey stepped terraces go down to a flat dark blue floor, open to the sky, west of the Prancing Pony's half-timbered front.

Fact and owner: to look up first (tools/facts.py who): a roofed room's lid (house.model_stands / MapBuildings.key_of()) or the space's floor (space:bree, family "patch", floor_by "cells").

## Acceptance

- No roofed room of space:bree stands open to the sky: each has its lid or building, and its floor its own material (no dark blue sheet).
- The cause removed for every room of its kind, not this pair alone.

## Validation

A probe of the window at 117089: which nodes draw the hollow (their builder) and the rooms they belong to; the same capture after the fix.

## Decisions and evidence

- Rooms under the hollow (edges.json.gz, the baked world of nb1206r): 117612 Game Room [242.5, -109.5, w 0.4, h 1.0, storey 0, floor 0.0, scale 0.667, roofed, INDOORS] directly north of 117089 (242, -110), and 117692 A Hillside Burrow [241.5, -108.5, floor 4.8, roofed, INDOORS] beside it. Both are in space:bree (hand space, display portal, family patch, floor_by cells, front 117063 west).
- Neighbours: the inn's rooms 117079, 117610, 117611 (243-244, -109..-108), Hill Road 117663-117666 (west), Bree-hill 117672.
- Not yet known: which builder draws the terraces and the blue sheet. Leading guesses, to check in this order: (1) 117612, narrow (0.4) and scaled 0.667 against the inn's rooms, falls out of the Pony's building group (MapBuildings.key_of(): HEIGHT_TOLERANCE or the frame test) and so gets no lid, its floor sunk below the road with the land stepping down to it; (2) 117692 is a smial (Settlements.is_smial) whose hill is not drawn in a patch space.

## Handoff / resume

Updated: 2026-12-06 (Blue Mountains)
Commit: none
Implemented: nothing (filed with the evidence; the account was at 4% quota)
Validation: none
Next action: the laptop probes the window at 117089 (the hollow's nodes and their rooms), then fixes the cause
Blockers / unverified: the cause is a guess until the probe

Note 2026-12-11 (fix/terrain-under-models, FIX.998): that branch keeps the world's land under the rooms a house model may hide
until their floor draws. It does not explain this hollow: the rooms here are 117612 Game Room and 117692 A Hillside Burrow in
space:bree's frame, not the world's land, and nothing about them was probed there. The window probe at 117089 above still decides
the cause (do not read FIX.893's Prancing Pony note as evidence about these two rooms).
