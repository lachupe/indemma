# 0596 — A gate is as tall as the fence it stands in
Status: accepted
Date: 2026-12-29   Decided by: the user
Tags: bake, sides, doors   Tickets: FIX.2036, MAPEDIT.1385

## Evidence
The user, 2026-12-29:
- asked about the tall timber gate standing free before a barn's own door (104711 east): "1 FIX, we need gate as tall as the fence and standing together with the fence"
- asked whether that holds for every gate in a fence, wall or hedge or only for the 11 tall ones: "1 All of them"

## Context
Timber gates in low stone walls kept their tall leaves (3.4 to 3.5) and hid the barn behind them. All other gates in a yard's course were cut to 1.4, lower than most fences, walls and hedges beside them. The course's height the bake recorded (`flanks`) counts the part of a wall that is sunk in the ground.

## Decision
1. A gate in a yard's course (fence, hedge, drystone, broken or ruined wall) is as tall as the course stands over the ground beside it, the lower of its two sides. Its posts are as tall.
2. No kind of gate is excepted. A house's own door is no gate.
3. Where no course was measured beside it, the gate keeps its own height, at most 1.4.

## Why
A gate belongs to its fence. A taller one stands free and hides what is behind it.

## Consequences
Seen after the next bake with the side stage: many farm gates go from 1.4 to about 1.75 (stone walls) and 2.0 (fences). `flanks` stays as it is for covers.

## Sources
FIX.2036; `bake/ways/way_records.py` (`gate_height()`), `bake/side_pieces/side_pieces.py` (`course_top()`), `bake/side_pieces/side_frame.py` (`top_beside()`).
