"""A hand course's open end runs on into the far river beside it (FIX.372; the user, 2026-11-05: the rivers "need to flow somewhere or
rather from somewhere"): a course (rivers_hand.json) drawn to a room's river and a far river (bake/land/arda_rivers.py, ME-GIS' Rivers) are
one river, but the far river is held off every room (arda_rivers.NEAR_ROOMS to FULL_ROOMS), so the hand's end stopped 2-4 cells short
of it (RV.9, 10, 11, 14 at their last point, RV.15, 18, 21 at their first).

One rule (join_ends()), read by the land stage before anything paints or carves the courses, so every reader sees the one line: an end
the hand did not draw into a room (no room's cell within HELD: a course drawn a cell beside a cave's hall or a hold's barracks still runs
on, away from them) and no lake feeds, with the far river's blue (valleys.FED_CLASS) farther than
valleys.FED_NEAR and within JOIN_MOST cells, runs on to the nearest such texel and INTO cells past it, when no room's cell lies within
CLEAR of the join; the hand's points get the new end and the course is curved through them again (hand.smooth_line()). A canyon keeps
its hand line. The end is then fed (valleys.fed()) and keeps its width."""
from __future__ import annotations

import numpy as np

from bake.land import valleys
from bake.shared.grid import east_cells, north_cells
from bake.inputs.hand_readers import smooth_line

## The farthest (cells) an end runs on to meet its river, how far (cells) it runs into it, and how near (cells) a room's cell may lie to
## the join (a room's own land: no water is drawn across it); an end within HELD (cells) of a room's cell is drawn into that room.
JOIN_MOST = 5.0
INTO = 0.5
CLEAR = 0.7
HELD = 0.75


def join_ends(courses, far, room_cells, box, per_room):
    """Runs each open end of `courses` (read_hand_rivers(), changed in place) on into the far rivers' blue `far` (uint8 rows x columns
    at `per_room` texels to a cell, arda_rivers.far_blue()); `room_cells` the (x, y) of the rooms. The joins: [{"id", "end", "to", "cells"}]."""
    far = np.asarray(far)
    rows, cols = np.nonzero(far >= valleys.FED_CLASS * 255.0)
    xs, ys = east_cells(box, cols, per_room), north_cells(box, rows, per_room)
    cells = np.array(sorted(room_cells), np.float64).reshape(-1, 2)
    joins = []
    for course in courses:
        if course.get("canyon") or not len(xs):
            continue
        hand = [tuple(p) for p in course.get("hand_points") or course["points"]]
        for end in (0, -1):
            if end == 0 and course.get("from_lake"):
                continue
            tip = np.array(hand[end], np.float64)
            if len(cells) and float(np.min(np.hypot(cells[:, 0] - tip[0], cells[:, 1] - tip[1]))) <= HELD:
                continue
            d = np.hypot(xs - tip[0], ys - tip[1])
            k = int(np.argmin(d))
            if not valleys.FED_NEAR < d[k] <= JOIN_MOST:
                continue
            way = np.array([xs[k] - tip[0], ys[k] - tip[1]]) / d[k]
            to = tip + way * (d[k] + INTO)
            line = tip + np.linspace(0.0, 1.0, 24)[:, None] * (to - tip)[None, :]
            if len(cells) and float(np.min(np.hypot(cells[:, None, 0] - line[None, :, 0], cells[:, None, 1] - line[None, :, 1]))) < CLEAR:
                continue
            new = (float(to[0]), float(to[1]))
            hand = hand + [new] if end == -1 else [new] + hand
            joins.append({"id": course["id"], "end": "last" if end == -1 else "first", "to": [round(new[0], 2), round(new[1], 2)],
                          "cells": round(float(d[k]), 2)})
        if hand != [tuple(p) for p in course.get("hand_points") or course["points"]]:
            course["hand_points"], course["points"] = hand, smooth_line(hand)
    return joins
