---
id: "FIX.414"
kind: "fix"
status: "superseded"
priority: "P2"
area: "geometry/exits"
renamed_from: []
owner: "unassigned"
closed: "2026-11-10"
---

# FIX.414 — Four legend homes in special_places LEGEND_HOMES are not legendhome in the layout (12917 west draws a cave hole)
## Goal and scope

`tools/special_places.py` LEGEND_HOMES names four homes (Risneth's Chamber, Small but Elegant Home, The Rests of Argonbar,
Fantasy's Xanadu) that the layout does not mark `display: legendhome`, so they miss the legend-home front (FEAT.144 last chain,
`LegendHomeWay`) and 12917 west draws T13's boulder cave hole instead of a home's door. One source: either hand entries with
`display: legendhome`, or the layout reads the LEGEND_HOMES list as data (preferred: one list, no copy).

## Acceptance

- Every LEGEND_HOMES name is a legend home in the layout; a rule test that a list name gets the display.

## Validation

`tests/legend_home_smoke.gd`; a props/world bake if the layout data changes.

## Decisions and evidence

Found by the FEAT.144 final chain worker, 2026-11-08 (FEAT.144 notes).

- 2026-11-09 (verifier at e76838d97, fix/67-verifier-reds): ground_edges_smoke is red: 12830 east (Sir Lantalaith) and the footprint space:the-rests-of-argonbar-home stand 2.13 apart with no side fact facing it; likely this legend-home layout (layout_hand.json).

- 2026-11-09 (the user, in game): "12917 is NOT a legend home, it's an actual room" (The Rests of Argonbar). The legend home of
  12916 and its level change are reverted; this fix is superseded.

## Handoff / resume

Updated: 2026-11-09 CET (revert, branch fix/414-revert)
Reverted: space:the-rests-of-argonbar (rules' cave space turned down) and space:the-rests-of-argonbar-home are out of
data/overlays/layout_hand.json, tools/place_by_hand/hand_20261101_legend_homes.json and its applied/ record; tools/legend_homes.py
(legend_home_gaps) and its rule test, and the burrow case of tests/legend_home_smoke.gd, are removed: they existed for that home.
LEGEND_HOMES in tools/special_places.py is untouched (the census skip list, older than this fix). Landing: layout_hand.json changed,
so tools/props_bake.sh and a world bake; found.json still holds whatever its writer last wrote, refresh drops nothing needed.
(Older handoff below, history.)

Updated: 2026-11-09 CET (second session: ground_edges_smoke red fixed, see below)
Commit: see branch fix/414-legend-homes
Implemented: three of the four names (Risneth's Chamber, Small but Elegant Home, Fantasy's Xanadu) already were legend homes in
the hand layer (family legend, front Portal look "door": that is what the layout reads as `legendhome`, SpaceSchema.said_display());
only The Rests of Argonbar (12916, front 12917 west) was the rules' cave space. Hand entry space:the-rests-of-argonbar-home added
with the rules' cave space turned down (tools/place_by_hand/hand_20261101_legend_homes.json, applied to data/overlays/layout_hand.json),
as every other legend home is. found.json still holds the stale cave space (its writer drops it at refresh). special_places.legend_home_gaps()
+ a rule test: every LEGEND_HOMES name is a live hand legend space. A legend home never draws a cave hole (its icon is always
LEGEND_DOOR, LayoutPlacement.place()); tests/legend_home_smoke.gd now holds a hand-"cave" home as proof.
Validation: test_special_places, legend_home_smoke
Next action: land with a world bake and tools/props_bake.sh (data/overlays/layout_hand.json changed); the found.json writer drops the stale cave space space:the-rests-of-argonbar at its next refresh
Red on main (ground_edges_smoke, 12830 east vs space:the-rests-of-argonbar-home, 2.13 apart): the home took its room's own cell (308,-176)
as a footprint (floor_by "cells": the land of that cell), which borders Sir Lantalaith 12830's east side; the land there lies 2.13 off
12830's floor, with no side fact facing it. Fix: the home's front Portal says `stands: "room"` (hand_20261101_legend_homes.json, re-applied
to layout_hand.json), so its floor is the floor of 12917, the room it is entered from, as the room-floor homes are. No statement needed.
Landing: layout_hand.json changed, so test_props_layer_fresh is red until tools/props_bake.sh runs. hand_edits_hold_smoke is red on main too
(1, Elven Village frame_undefined [mume:8358962]), not from this.
Blockers / unverified: 12917 west not looked at in game
