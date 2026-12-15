# 0004 — Where the Pandora map has the rooms, follow its layout
Status: superseded by [0020](../0020-pandora-layer-applied-and-done.md)
Date: 2026-10-02   Decided by: the user
Tags: layout, pandora, mountains

## The user's words
> It draws 3D style mountains, not flat with exits up and down placed next to each other

> pandora provides layout. even if there are no lines

> I do not understand how we managed to do everything except exactly the thing I wanted from the start.

## Context
The user asked for "the Pandora map treatment" of the mountain block outside NOC. A study measured Pandora by how many
drawn exit lines it saved, found little to gain and kept MMapper's grid for 933 outdoor rooms.

## Decision
Where Pandora has the rooms, the client follows Pandora's authored layout, spaces and outdoor rooms alike, the way NOC,
the Troll Warrens and Moria were placed. MMapper's grid file stays untouched; the placer solves what raw coordinates
cannot draw. Exception: the Redhorn Pass is flat on both maps and keeps the grid.

## Why
It was the user's request from the start; a proxy measure ("lines saved") had replaced it ([0006](../0006-pass-on-the-users-ask.md)).

## Consequences
Pandora became a layer of applied offsets. Its heights are handled by [0005](../0005-pandora-z-is-an-order.md). Later decisions made
readings and hand moves win over it ([0008](../0008-readings-override-pandora.md), [0020](../0020-pandora-layer-applied-and-done.md)).

## Sources
The coordinator's notes, 2026-10-02 and 2026-10-21.
