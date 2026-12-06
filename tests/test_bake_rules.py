"""The bake's rules on made-up land: eleven suites (check_*), each one test of BakeRules. They were `--self-check`
(bake/selfcheck.py, with its own expect()); BAKE.13 made them unittests that read no shipped state (no data/world, no
store pull). The shipped bake's own faults are `bake/tools/verify.py`'s.

    python3 -m unittest tests.test_bake_rules
"""
# reads: world
from __future__ import annotations

import hashlib
import json
import math
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

import numpy as np

from bake.area_solve import area_land, texel_runs
from bake.common import WATERY
from bake.fine import derived_coarse, fine_field
from bake.fineio import read_fine, write_fine
from bake.grid import FINE, STEP_MAX, cell_texels, fine_points, rect_texels
from bake.hand import course_texels, keep_statements, level_hand_rivers, planned_ledges, read_ledges, stamp_hand_summits
from bake.knowledge import LAYER_DEFAULTS, SOURCE_RANK
from bake.readings import readings_settings
from bake.relief_land import exit_verdict
from bake.room_heights import COMPASS_STEP, room_heights
from bake.settle import AFLOAT_DECK, BRIDGE_CLEARANCE_MIN, RIVER_DIP, Settling, settle_surface
from bake.rect_points import rect_of
from bake.spaces import placed_cell
from bake.story import (STORY_CAP, STORY_STEP_DEFAULT, STORY_TOLERANCE, STORY_UPDOWN_LEAST, story_begin, story_clues, story_cycles,
                        story_links, story_reaches, story_solve, story_squeeze, story_step, unstacked_pairs)
from bake.tools.verify import ledge_faults


def check_fine(expect):
    """SPEC section 3's band cases on made-up land: 1 x 1, half, quarter, third of a cell, a cliff, a corner; the
    grid's file round trip and its derived coarse image."""
    box = {"west": 0, "east": 5, "south": 0, "north": 5}
    coarse = np.full((12, 12), 10.0, np.float32)

    def spec(key, rect, f, words=False, exits=None):
        return {"id": key, "rect": rect, "f": f, "words": words, "exits": exits or {}}

    def run(specs, land=coarse):
        fine, info, overlaps = fine_field(box, land, 2, None, specs, 0.0)
        return fine.astype(np.float32), info, overlaps

    def cell(x, y, w=1.0, h=1.0, dx=0.0, dy=0.0):
        return (x - 0.5 + dx, y - 0.5 + dy, w, h)

    # 1 x 1: 8 points across, a 4 x 4 floor, 2-point bands that rise to the edge value half way to the land.
    grid, info, _ = run([spec("a", cell(2, 2), 5.0)])
    i0, i1, j0, j1 = fine_points(cell(2, 2), box)
    expect((i1 - i0, j1 - j0) == (8, 8) and info["a"]["inset"] == [2, 2, 2, 2], "fine: a cell has 8 x 8 points, bands of 2: %s" % info["a"])
    c = info["a"]["core"]
    expect(np.all(grid[c[2]:c[3], c[0]:c[1]] == 5.0) and c[1] - c[0] == 4, "fine: a cell's floor is 4 x 4 and flat to 0")
    expect(abs(grid[j0 + 4, i0] - 7.0) < 0.01 and abs(grid[j0 + 4, i0 + 1] - 6.0) < 0.01,
           "fine: bands at u/(B+0.5) of the edge value 7.5: %.3f %.3f" % (grid[j0 + 4, i0], grid[j0 + 4, i0 + 1]))
    expect(abs(grid[j0 + 4, i0 - 1] - 10.0) < 0.01 and info["a"]["sides"] == "SSSS", "fine: land outside is untouched: %s" % info["a"]["sides"])
    # between two stamped rooms the band stays within their two floors with the land's detail on (round 3, item 7), monotonic
    high = np.full((12, 12), 150.0, np.float32)
    textured, _, _ = fine_field(box, high, 2, np.zeros((12, 12), np.float32), [spec("a", cell(2, 2), 140.0), spec("b", cell(3, 2), 146.0)], 1.0)
    ti0, ti1, tj0, tj1 = fine_points(cell(2, 2), box)
    row = textured.astype(np.float32)[tj0 + 4, ti0 + 2:ti0 + 14]
    expect(row.min() >= 139.99 and row.max() <= 146.01 and np.all(np.diff(row) >= -0.01),
           "fine: the band between two stamped rooms is monotonic and within their floors, detail on: %s" % np.round(row, 2))
    # a hand river course: its texels run along the line, upstream first, and the land along it never rises downstream
    rbox = {"west": 0, "east": 5, "south": 0, "north": 5}
    course = {"points": [(1.0, 2.0), (4.0, 2.0)], "width": 0.5}
    cells = course_texels(course, rbox, 2)
    expect(cells and all(a[2] <= b[2] for a, b in zip(cells, cells[1:])) and cells[0][2] < 0.6 and cells[-1][2] > 2.4,
           "a hand river's texels run along its line from upstream: %d texels" % len(cells))
    rising = [0.0] * (12 * 12)
    for i, j, t in cells:
        rising[j * 12 + i] = 10.0 + t                    # the land rises along the course: it is let down to stand level at its lowest start
    let = level_hand_rivers(rising, [course], rbox, 2, 12, 12)
    ordered = [rising[j * 12 + i] for i, j, _ in cells]
    expect(let > 0 and all(a >= b - 1e-6 for a, b in zip(ordered, ordered[1:])), "and the land along a hand river never rises downstream: %d let down" % let)
    # a hand summit: the height at its point, the land round it falling away, the steep side shorter, nothing lowered
    flat = [10.0] * (12 * 12)
    stamp_hand_summits(flat, [{"at": (2.5, 2.5), "height": 30.0, "radius": 2.0, "steep": {"toward": 0, "radius": 1.0}}], rbox, 2, 12, 12)
    top = flat[5 * 12 + 5]
    east_edge = [flat[5 * 12 + 5 + k] for k in range(0, 4)]
    west_edge = [flat[5 * 12 + 5 - k] for k in range(0, 4)]
    expect(top > 28.0 and min(flat) >= 10.0 and east_edge[2] < west_edge[2] and all(a >= b - 1e-6 for a, b in zip(east_edge, east_edge[1:])),
           "a hand summit stands at its height, falls away, is steeper on its steep side and lowers nothing: %.1f east %s west %s" % (top, east_edge, west_edge))
    # the end of a bridge: the east side leads to a deck at 9.0, the band rises the whole way to it (not to the mean 7.0)
    ramped = spec("a", cell(2, 2), 5.0)
    ramped["ramp"] = {"e": 9.0}
    grid, info, _ = run([ramped])
    expect(abs(grid[j0 + 4, i1 - 1] - 9.0) < 0.01 and abs(grid[j0 + 4, i1 - 2] - (5.0 + 4.0 * 1 / 2)) < 0.01 and info["a"]["sides"][1] != "C",
           "fine: a bank's band reaches the deck's height at its last point (u/B of 9.0): %.3f %.3f %s" % (grid[j0 + 4, i1 - 1], grid[j0 + 4, i1 - 2], info["a"]["sides"]))
    # a half cell (8 x 4): the floor wins, a band of 1 across the short axis
    grid, info, _ = run([spec("h", cell(2, 2, 1.0, 0.5, 0.0, 0.25), 5.0)])
    expect(info["h"]["inset"] == [1, 2, 1, 2] and info["h"]["core"][3] - info["h"]["core"][2] == 2, "fine: a half has a 2-point floor, B 1 across: %s" % info["h"])
    # a quarter (4 x 4)
    grid, info, _ = run([spec("q", cell(2, 2, 0.5, 0.5, 0.25, 0.25), 5.0)])
    expect(info["q"]["inset"] == [1, 1, 1, 1] and info["q"]["core"][1] - info["q"]["core"][0] == 2, "fine: a quarter has a 2 x 2 floor: %s" % info["q"])
    # a third of a cell (2 or 3 points): no band, a straight step
    grid, info, _ = run([spec("t", cell(2, 2, 1 / 3, 1 / 3, 0.2, 0.2), 5.0)])
    expect(info["t"]["inset"] == [0, 0, 0, 0], "fine: a third has no band: %s" % info["t"])
    t0, t1, u0, u1 = fine_points(cell(2, 2, 1 / 3, 1 / 3, 0.2, 0.2), box)
    expect(t1 - t0 in (2, 3) and np.all(grid[u0:u1, t0:t1] == 5.0) and grid[u0, t0 - 1] == 10.0, "fine: a third's floor is its points, then the land")
    # a sliver of less than 2 points still gets a 2 x 2 floor
    grid, info, _ = run([spec("s", cell(2, 2, 0.05, 0.05), 5.0)])
    c = info["s"]["core"]
    expect(np.all(grid[c[2]:c[3], c[0]:c[1]] == 5.0) and c[1] - c[0] >= 2 and c[3] - c[2] >= 2, "fine: the floor wins: 2 x 2 at least: %s" % info["s"])
    # a cliff: two tall rooms, 0 and 10, no exit: only their own values, the step wanders inside the bands' strip
    left, right = spec("L", (0.5, 0.5, 1.0, 4.0), 0.0), spec("R", (1.5, 0.5, 1.0, 4.0), 10.0)
    grid, info, _ = run([left, right])
    i0, i1, j0, j1 = fine_points(left["rect"], box)
    expect(info["L"]["sides"][1] == "C" and info["R"]["sides"][3] == "C", "fine: a drop of 10 with no exit is a cliff: %s %s" % (info["L"]["sides"], info["R"]["sides"]))
    row = grid[j0 + 3:j1 - 3, i0 + 2:i0 + 14]
    expect(set(np.unique(row)) <= {0.0, 10.0}, "fine: a cliff has no values between: %s" % np.unique(row))
    steps = {int(np.argmax(r >= 5.0)) + 2 for r in row}
    expect(len(steps) >= 2 and steps <= {7, 8, 9}, "fine: the cliff's step wanders in the strip of the bands: %s" % sorted(steps))
    expect(np.all(row[:, :5] == 0.0) and np.all(row[:, 7:] == 10.0), "fine: the cliff never enters a floor")
    # a corner: a room with a rise to its west and a fall to its north: the larger u/(B+0.5) wins, the mean on a tie
    grid, info, _ = run([spec("c", cell(2, 2), 0.0), spec("w", cell(1, 2), 2.0), spec("n", cell(2, 3), -2.0)])
    i0, i1, j0, j1 = fine_points(cell(2, 2), box)
    expect(abs(grid[j0, i0] - 0.0) < 0.02, "fine: a corner on a tie takes the mean of its two sides: %.3f" % grid[j0, i0])
    expect(abs(grid[j0 + 1, i0] - 0.8) < 0.02, "fine: a corner takes the side with the larger u/(B+0.5): %.3f" % grid[j0 + 1, i0])
    # smaller rect wins where two overlap, and the pair is listed
    grid, info, overlaps = run([spec("big", cell(2, 2, 2.0, 2.0), 5.0), spec("small", cell(2, 2), 7.0)])
    expect(overlaps == [["small", "big"]] or overlaps == [["big", "small"]], "fine: overlaps are listed: %s" % overlaps)
    expect(grid[fine_points(cell(2, 2), box)[2] + 4, fine_points(cell(2, 2), box)[0] + 4] == 7.0, "fine: the smaller rect wins")
    # the file and the derived coarse image
    import tempfile
    fine = np.arange(48 * 48, dtype=np.float32).reshape(48, 48) % 200.0
    fine = fine.astype(np.float16)
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "height_fine.bin")
        codec, digest, size = write_fine(path, fine)
        back = read_fine(path, codec, size).reshape(48, 48)
        expect(np.array_equal(back, fine) and hashlib.sha256(open(path, "rb").read()).hexdigest() == digest,
               "fine: the file round trips (%s, %d bytes)" % (codec, size))
    coarse2 = derived_coarse(fine, 2)
    expect(coarse2.shape == (12, 12) and abs(float(coarse2[0, 0]) - float(fine[:4, :4].astype(np.float32).mean())) < 0.1,
           "fine: height.bin is the mean of 4 x 4 points")


def check_story(expect):
    """Checks the story on made-up cases (--check; tests/test_world_bake.py; SPEC sections 4 and 5): the words' steps, an up that the
    land must carry, a loop of ups, `level` and `share`, a statement against an exit, a statement missing its reason, each reason
    of a storey, a room put on storey 0, and the elevation entries."""
    import tempfile
    # --- The steps' words.
    expect(story_step({"name": "Base of a Cliff", "desc": ""}, {"name": "Field", "desc": ""}) == 3.0, "a cliff in a name is a step of 3.0")
    expect(story_step({"name": "Rocky Ledge", "desc": ""}, {"name": "Gentle Slope", "desc": ""}) == 2.5, "the pair takes the strongest step its words give")
    expect(story_step({"name": "Field", "desc": "A gentle slope."}, {"name": "Field", "desc": ""}) == 1.5, "the description speaks when the name is silent")
    expect(story_step({"name": "Field", "desc": ""}, {"name": "Road", "desc": ""}) == STORY_STEP_DEFAULT, "silent words give 2.0")

    def line(heights, ups=(), width=1.0):
        """Rooms in a row, x = 0.., each joined to the next by east and west; `ups`: (from index, to index) up exits."""
        rooms = {}
        for index, h in enumerate(heights):
            exits = []
            if index > 0:
                exits.append(("west", [str(index - 1)], []))
            if index + 1 < len(heights):
                exits.append(("east", [str(index + 1)], []))
            rooms[str(index)] = {"name": "Field", "desc": "", "terrain": "FIELD", "x": index, "y": 0, "z": 0, "exits": exits, "area": "", "server": ""}
        for a, b in ups:
            rooms[str(a)]["exits"].append(("up", [str(b)], []))
        return rooms

    def springs_of(count, w=0.5):
        return [(str(i), str(i + 1), w) for i in range(count - 1)]

    # --- An up that the land carries: the room at the end of the way up stands its step over the room at its foot.
    base = {str(i): 10.0 for i in range(9)}
    rooms = line([10.0] * 9, ups=[(1, 6)])
    world = set(rooms)
    links = story_links(rooms, world)
    expect(links == [{"upper": "6", "lower": "1", "exit": "up", "from": "1", "to": "6"}], "an up exit is a pair, upper and lower: %s" % links)
    heights, report = story_solve(base, springs_of(9), 0.22, set(), [("6", "1", story_step(rooms["6"], rooms["1"]))], [])
    expect(heights["6"] - heights["1"] >= 2.0 - 1e-6, "an up exit puts its far room a step over its near room: %.3f" % (heights["6"] - heights["1"]))
    expect(0 < heights["6"] - base["6"] < 2.0 and heights["1"] < base["1"] and abs(heights["8"] - base["8"]) < abs(heights["6"] - base["6"]),
           "the land carries it: both rooms move and the rooms round them follow (%.2f, %.2f)" % (heights["6"] - base["6"], heights["1"] - base["1"]))
    # A room that cannot move leaves the other to make the step; two that cannot leave it short.
    heights, _ = story_solve(base, springs_of(9), 0.22, {"1"}, [("6", "1", 2.0)], [])
    expect(heights["1"] == 10.0 and heights["6"] - heights["1"] >= 2.0 - 1e-6, "a held room stands and the other rises the whole step")
    heights, _ = story_solve(base, springs_of(9), 0.22, {"1", "6"}, [("6", "1", 2.0)], [])
    expect(heights["6"] - heights["1"] < 1.0, "two held rooms are not moved: the pair stays short, for the check to list")
    # The cap guards the automatic rules only, and says where it stopped a room; a room a hand statement names has none.
    heights, report = story_solve(base, springs_of(9), 0.22, {"1"}, [("6", "1", 20.0)], [])
    expect(abs(heights["6"] - base["6"] - STORY_CAP) < 1e-6 and [c["room"] for c in report["capped"]] == ["6"] and report["capped"][0]["wanted"] > STORY_CAP,
           "an automatic step over the cap stops at it and is listed: %.2f, %s" % (heights["6"] - base["6"], report["capped"]))
    heights, report = story_solve(base, springs_of(9), 0.22, {"1"}, [("6", "1", 20.0)], [], free={"6"})
    expect(heights["6"] - heights["1"] >= 20.0 - 1e-6 and "6" not in [c["room"] for c in report["capped"]],
           "a room a hand statement names moves as far as the statement needs (its neighbours' springs may stop at the cap): %.2f, capped %s" % (heights["6"] - heights["1"], report["capped"]))
    # A step the land takes away after the solve (a river carved under the upper room) is allowed for by the shifts.
    heights, _ = story_solve(base, springs_of(9), 0.22, set(), [("6", "1", 2.0)], [], shifts={"6": -1.5})
    expect(heights["6"] - 1.5 - heights["1"] >= 2.0 - 1e-6, "the floor shift of the upper room is allowed for: %.3f" % (heights["6"] - 1.5 - heights["1"]))
    # --- A loop of ups cannot close.
    loop = story_cycles([("a", "b"), ("b", "c"), ("c", "a"), ("c", "d")])
    expect(loop == {("a", "b"), ("b", "c"), ("c", "a")}, "a loop of ups is found, the way out of it is not part of it: %s" % sorted(loop))
    expect(story_cycles([("a", "b"), ("b", "c")]) == set(), "a chain of ups is no loop")
    expect(story_reaches([("a", "b"), ("b", "c")], "a", "c") and not story_reaches([("a", "b"), ("b", "c")], "c", "a"), "what lies under a room by ways down")
    # --- `level` and `share`: one floor.
    base = {"p": 10.0, "q": 12.0, "r": 15.0}
    heights, _ = story_solve(base, [], 0.22, set(), [], [["p", "q", "r"]])
    expect(max(heights.values()) - min(heights.values()) < 1e-6, "rooms that share one level stand at one height")
    heights, _ = story_solve(base, [], 0.22, set(), [], [["p", "q", "r"]], shifts={"p": 0.0, "q": 0.5, "r": -1.0})
    floors = [heights[k] + {"p": 0.0, "q": 0.5, "r": -1.0}[k] for k in base]
    expect(max(floors) - min(floors) < 1e-6, "and their floors are one even where the land shifts them differently")
    heights, report = story_solve(base, [], 0.22, {"p"}, [], [["p", "q"]])
    expect(heights["q"] == 10.0 == heights["p"], "a level with a held room stands at the held room's height")
    # --- A made-up map for the storeys and the statements.
    def room(x, y, z, name, exits=(), desc="", terrain="FIELD"):
        return {"name": name, "desc": desc, "terrain": terrain, "x": x, "y": y, "z": z, "exits": list(exits), "area": "", "server": ""}

    rooms = {
        "1": room(0, 0, 0, "Foot of a Cliff", [("up", ["2"], []), ("east", ["3"], [])]),         # S: stacked with 2
        "2": room(0, 0, 1, "Tower Stair", [("down", ["1"], [])]),                                # (a) stacked, same spot
        "3": room(1, 0, 0, "A Tree", [("up", ["4"], [])]),
        "4": room(2, 0, 1, "On a Flet", [("down", ["3"], [])]),                                  # (b) words
        "5": room(5, 0, -1, "A Hollow", []),                                                     # no reason: storey 0
        "6": room(6, 0, 0, "Field", [("east", ["7"], [])]),
        "7": room(7, 0, 0, "Field", [("west", ["6"], [])]),
        "8": room(9, 0, 0, "Field", [("up", ["9"], [])]),
        "9": room(10, 0, 0, "Field", [("down", ["8"], [])]),
        "10": room(14, 0, 1, "Hideout", [("down", ["11"], [])]),                                 # kept by a decision
        "11": room(15, 0, 0, "Field", [("up", ["10"], [])]),
        "12": room(20, 0, 1, "Loft", []),                                                        # a hand statement gives it storey 1
        "13": room(20, 1, 0, "Field", []),
        "14": room(21, 1, 1, "On a Platform", []),                                               # words, but no way up leads to it: storey 0
        "15": room(30, 0, -1, "Burrow", [("up", ["18"], []), ("east", ["16"], [])]),             # (a) stacked under 18: its group keeps -1
        "16": room(31, 0, -1, "Burrow", [("west", ["15"], []), ("south", ["17"], [])]),          # (d) joined to 15
        "17": room(31, -1, -1, "Burrow", [("north", ["16"], [])]),                               # (d) joined to 16, two steps from 15
        "18": room(30, 0, 0, "Mound", [("down", ["15"], [])]),
        "19": room(40, 0, 1, "Pass", [("east", ["20"], [])]),                                    # a group with no member for a reason: storey 0
        "20": room(41, 0, 1, "Pass", [("west", ["19"], [])]),
        "21": room(50, 0, 1, "On a Flet", [("down", ["23"], []), ("east", ["22"], [])]),         # (b) words: keeps itself, not its neighbour
        "22": room(51, 0, 1, "Platform Walk", [("west", ["21"], [])]),                            # joined to a worded room only: storey 0
        "23": room(50, 1, 0, "A Tree", [("up", ["21"], [])]),
        "24": room(60, 0, 0, "Threshold", []),                                                   # set into the land north and south
        "25": room(60, 1, 0, "Hillside", []),
        "26": room(60, -1, 0, "Hillside", []),
        "27": room(61, 0, 0, "Road", []),                                                        # east: not a named side
        "28": room(70, 0, 0, "Dale", [("west", ["30"], [])]),                                    # set in east and west
        "29": room(71, 0, 0, "Ledge", [("west", ["28"], ["CLIMB"])]),                           # a climb down: a face's way, ordered
        "30": room(69, 0, 0, "Path", [("east", ["28"], [])]),                                    # a walk: no face, no order
    }
    body, left_out = set(rooms), set()
    with tempfile.TemporaryDirectory() as folder:
        hand = os.path.join(folder, "hand.json")
        statements = [
            {"id": "HS.1", "kind": "above", "rooms": ["9", "8"], "by_at_least": 5.0, "reason": "the ledge", "author": "t", "made": "2026-10-20"},
            {"id": "HS.2", "kind": "above", "rooms": ["8", "9"], "reason": "wrong way round", "author": "t", "made": "2026-10-20"},
            {"id": "HS.3", "kind": "level", "rooms": ["6", "7"], "anchor": "6", "reason": "one deck", "author": "t", "made": "2026-10-20"},
            {"id": "HS.4", "kind": "above", "rooms": ["13", "12"], "reason": "x", "author": ""},
            {"id": "HS.5", "kind": "share", "rooms": ["6", "999"], "reason": "x", "author": "t", "made": "2026-10-20"},
            {"id": "HS.6", "kind": "above", "rooms": ["12", "13"], "storey": True, "reason": "a loft over the yard", "author": "t", "made": "2026-10-20"},
            {"id": "HS.7", "kind": "level", "rooms": ["8", "9"], "anchor": "8", "reason": "level against the way up", "author": "t", "made": "2026-10-20"},
            {"id": "HS.8", "kind": "set_in", "rooms": ["24"], "sides": ["north", "south"], "by_at_least": 9.0, "reason": "set into the hill",
             "author": "t", "made": "2026-10-21"},
            {"id": "HS.9", "kind": "set_in", "rooms": ["24"], "sides": ["up"], "by_at_least": 9.0, "reason": "x", "author": "t", "made": "2026-10-21"},
            {"id": "HS.10", "kind": "set_in", "rooms": ["28"], "sides": ["east", "west"], "by_at_least": 6.0, "reason": "a dale", "author": "t",
             "made": "2026-11-22"}]
        with open(hand, "w") as handle:
            json.dump({"schema": 1, "statements": statements}, handle)
        story = story_begin(rooms, body, left_out, hand, None, None, [{"room": "10", "reason": "decided", "origin": "decision"}])
    expect(story["storeys"].get("2", {}).get("reason") == "stacked:1" and story["storeys"]["2"]["origin"] == "layout",
           "reason (a): the way up leads to a room at the same spot, stacked: %s" % story["storeys"].get("2"))
    expect(story["storeys"].get("4", {}).get("reason") == "words:flet:name" and story["storeys"]["4"]["origin"] == "bake rule",
           "reason (b): the upper end of an up exit called a flet: %s" % story["storeys"].get("4"))
    expect(story["storeys"].get("12", {}).get("reason") == "hand:HS.6" and story["storeys"]["12"]["storey"] == 1 and rooms["12"]["z"] == 1,
           "reason (c): a hand statement with storey true: %s" % story["storeys"].get("12"))
    expect(story["storeys"].get("10", {}).get("reason") == "decided:decided", "a room a decision keeps is kept: %s" % story["storeys"].get("10"))
    dropped = {d["room"]: d["was"] for d in story["dropped"]}
    expect(dropped.get("5") == -1 and dropped.get("14") == 1 and rooms["5"]["z"] == 0 and rooms["14"]["z"] == 0,
           "a room off storey 0 without a reason, and one with words but no way up to it, are put on storey 0: %s" % dropped)
    expect(all(story["storeys"].get(i, {}).get("reason") == r and story["storeys"][i]["storey"] == -1 for i, r in (("16", "group:15"), ("17", "group:15"))),
           "(d) rooms joined by compass exits to a stacked room keep its storey, with the member that holds it: %s" % [story["storeys"].get(i) for i in ("16", "17")])
    expect(dropped.get("19") == 1 and dropped.get("20") == 1 and rooms["19"]["z"] == 0 and rooms["20"]["z"] == 0,
           "a group with no member for a reason goes to storey 0 whole: %s" % dropped)
    # --- A room dropped onto a held cell is squeezed with its occupant, or kept (round 3).
    sq = {"a": room(60, 0, 0, "Field", [("east", ["x"], [])]), "d": room(60, 0, 1, "Hollow", [("west", ["y"], [])]),
          "e": room(70, 0, 0, "Field", []), "f": room(70, 0, 1, "Hole", [("east", ["q"], []), ("west", ["r"], []), ("north", ["t"], []), ("south", ["u"], [])])}
    sq_dropped = [{"room": "d", "was": 1, "name": "Hollow"}, {"room": "f", "was": 1, "name": "Hole"}]
    sq_storeys = {}
    squeezed, occupied = story_squeeze(sq, set(sq), sq_storeys, sq_dropped)
    expect(sq["d"]["rect"] == (59.5, -0.5, 0.5, 1.0) and sq["a"]["rect"] == (60.0, -0.5, 0.5, 1.0) and len(squeezed) == 2,
           "a dropped room takes the half on the side of its exits, the occupant the other: %s %s" % (sq["d"].get("rect"), sq["a"].get("rect")))
    expect([o["room"] for o in occupied] == ["f"] and sq_storeys["f"]["reason"] == "occupied:e" and [d["room"] for d in sq_dropped] == ["d"],
           "a room whose exits want both halves keeps its storey, occupied: %s %s" % (occupied, sq_storeys.get("f")))
    expect(story["storeys"].get("21", {}).get("reason", "").startswith("words:") and "22" not in story["storeys"] and rooms["22"]["z"] == 0,
           "a group is held by a stacked, decided or hand member, not by words: %s" % story["storeys"].get("22"))
    expect("5" in story["land"] and "2" not in story["land"] and "4" not in story["land"], "the land is the rooms of storey 0")
    by_id = {s["id"]: s for s in story["statements"]}
    expect(by_id["HS.4"]["held"] is False and by_id["HS.4"]["why"] == "no reason", "a statement without its author is refused: %s" % by_id["HS.4"])
    expect(by_id["HS.5"]["held"] is False and by_id["HS.5"]["why"] == "no such room", "a statement naming an unknown room is refused: %s" % by_id["HS.5"])
    expect(by_id["HS.2"]["held"] is False and by_id["HS.2"]["why"] == "statement_vs_exit", "a statement against an up exit loses: %s" % by_id["HS.2"])
    expect(by_id["HS.7"]["held"] is False and by_id["HS.7"]["why"] == "statement_vs_exit", "a `level` against an up exit loses: %s" % by_id["HS.7"])
    expect(by_id["HS.6"]["held"] is True and by_id["HS.6"]["why"] == "storey", "a storey statement is held by the storey: %s" % by_id["HS.6"])
    expect(by_id["HS.9"]["held"] is False and by_id["HS.9"]["why"] == "malformed", "a set_in on no compass side is refused: %s" % by_id["HS.9"])
    set_in_edges = sorted(e for e in story["statement_edges"] if e[3] == "HS.8")
    expect(set_in_edges == [("25", "24", 9.0, "HS.8"), ("26", "24", 9.0, "HS.8")],
           "a set_in is the story's order too: every land room across a named side over the set-in room by its height, none across "
           "a side it does not name: %s" % set_in_edges)
    expect(sorted(e for e in story["statement_edges"] if e[3] == "HS.10") == [("29", "28", 6.0, "HS.10")],
           "a set_in orders the room across a climbed side, never one across a walked side: %s" % story["statement_edges"])
    expect([e for e in story["statement_edges"] if e[3] not in ("HS.8", "HS.10")] == [("9", "8", 5.0, "HS.1")] and story["unions"] == [["6", "7"]],
           "the statements that stand become an inequality and a union: %s %s" % (story["statement_edges"], story["unions"]))
    expect([(l["upper"], l["lower"]) for l in story["enforced"]] == [("9", "8")],
           "of the ways up and down only the pair beside each other is enforced; the stacked, the stair to a flet and the lone ones are not: %s" % story["enforced"])
    # fix10: two outdoor rooms side by side ask at least a storey, whatever their words say; the words' step is kept beside it.
    expect(story["needs"][("9", "8")]["need"] == STORY_UPDOWN_LEAST and story["needs"][("9", "8")]["words"] == STORY_STEP_DEFAULT
           and "updown_least" in story["needs"][("9", "8")]["origin"],
           "a way up between two fields side by side asks a storey, not its silent words' step: %s"
           % {k: v for k, v in story["needs"][("9", "8")].items() if k != "link"})
    rows = unstacked_pairs(rooms, story["links"])
    expect(any(r["a"] == "3" and r["b"] == "4" and r["touching"] and r["bearing"] == "E" for r in rows) and not any(r["a"] == "1" for r in rows),
           "the unstacked list holds the flet's way, bearing east, and not the stacked stair: %s" % rows[:3])
    # --- The overlays' elevation entries become steps.
    rooms2 = line([10.0] * 5, ups=[(0, 1), (3, 4)])
    links2 = story_links(rooms2, set(rooms2))
    clues, unpaired, zeros = story_clues([("f", "k:1", 2.3), ("f", "k:0", 3.0), ("f", "k:2", -1.5), ("f", "k:3", -2.0), ("f", "k:4", 0.0), ("f", "k:zz", 1.0)],
                                         {"k:0": "0", "k:1": "1", "k:2": "2", "k:3": "3", "k:4": "4"}, set(rooms2), links2)
    expect(clues == [{"upper": "1", "lower": "0", "need": 2.3, "origin": "elevation:f:k:1"}, {"upper": "4", "lower": "3", "need": 2.0, "origin": "elevation:f:k:3"}],
           "an elevation entry is a step over (or under) the room its way leads to, origin kept: %s" % clues)
    expect([u["room"] for u in unpaired] == ["0", "2"] and zeros == 1,
           "one it cannot pair is listed (a lifted room with no way down, a sunk one with no way up), a zero is counted: %s" % unpaired)


def check_rects(expect):
    """The rectangles' texels without Arda: a room of a cell has its cell's texels in the order the bake always laid them,
    one sized over two cells both cells' (TODO 1.12: the land under its whole rectangle, not only its own cell), and a float
    rectangle the texels whose middles it holds; a place off the whole cells stands in the cell holding it."""
    box = {"west": -4, "east": 5, "south": -3, "north": 6}

    for texels in (1, 2, 4):
        room = {"x": 1, "y": 2}
        own = rect_texels(rect_of(room), box, texels)
        i, j = (1 - box["west"]) * texels, (box["north"] - 2) * texels
        old = [(i + di, j + dj) for dj in range(texels) for di in range(texels)]
        expect(own == old, "a room of one cell has its cell's texels in the old order at %d a cell: %s" % (texels, own))
        room["rect"] = (0.5, 1.5, 2.0, 1.0)
        sized = rect_texels(rect_of(room), box, texels)
        east = [(t[0] + texels, t[1]) for t in old]
        expect(sorted(sized) == sorted(old + east) and len(sized) == 2 * texels * texels,
               "a room sized 2 by 1 has both its cells' texels at %d a cell: %d" % (texels, len(sized)))
        expect(sorted(cell_texels(1, 2, box, texels) + cell_texels(2, 2, box, texels)) == sorted(sized),
               "and they are the two cells' at %d a cell" % texels)
    # A float rectangle 1.5 cells by 0.75 from (0.5, 1.5), at two texels a cell, the texels' middles a
    # quarter cell off each cell's middle: three columns (0.75, 1.25, 1.75) and one row (1.75).
    floats = rect_texels((0.5, 1.5, 1.5, 0.75), box, 2)
    expect(len(floats) == 3 and len({j for _, j in floats}) == 1,
           "a float rectangle 1.5 by 0.75 holds three texels' middles at two a cell: %s" % floats)
    expect(rect_texels((-40.0, -40.0, 2.0, 2.0), box, 2) == [], "a rectangle outside the box has none")
    whole = rect_texels((box["west"] - 0.5, box["south"] - 0.5, 10.0, 10.0), box, 2)
    expect(len(whole) == 400 and len(set(whole)) == 400, "the box's own rectangle has every texel once: %d" % len(whole))
    # A place the client gives off the whole cells stands in the cell holding it, west of 0 and south of 0 too.
    expect(placed_cell([462, -59, 0]) == (462, -59, 0), "a whole cell is itself")
    expect(placed_cell([448.5, -93.875, 0]) == (449, -94, 0) and placed_cell([-78.6, -0.4, 1.0]) == (-79, 0, 1),
           "a fractional place stands in the cell holding it, not the one towards zero: %s %s" % (
               placed_cell([448.5, -93.875, 0]), placed_cell([-78.6, -0.4, 1.0])))


def check_mountain(expect):
    """The mountains' clearance (bake/mountain.py walked_clearance(), round 2) on a made-up box: 0 inside a room's rect, the distance off
    it beside, a corridor's tube along an exit between two rooms a cell apart; the cliffs' fall beside a mountain room standing over the
    land only, never on the corridor nor on the uphill side; a whole field faded to nothing on the rects."""
    from bake.doors import clearance
    from bake.mountain import CORRIDOR_HALF, MID, MountainField, stand_radius, walked_clearance
    box = {"west": 0, "east": 9, "south": 0, "north": 9}
    rows = cols = 10 * MID
    # two mountain rooms a cell apart (a gap cell between them) joined by an exit, a hill room alone
    rooms = [((1.5, 4.5, 1.0, 1.0), "MOUNTAINS", 40.0), ((3.5, 4.5, 1.0, 1.0), "MOUNTAINS", 40.0), ((7.5, 7.5, 1.0, 1.0), "HILLS", 40.0)]
    walks = [((2.0, 5.0), (4.0, 5.0))]
    # the land: 40 at the rooms' row, falling away south, rising north
    ys = 9.5 - (np.arange(rows) + 0.5) / MID
    hm = np.repeat((40.0 + 6.0 * (ys - 5.0))[:, None], cols, 1).astype(np.float32)

    def point(x, y):
        return int(round((9.5 - y) * MID - 0.5)), int(round((x + 0.5) * MID - 0.5))
    d_stand, d_walk, d_room, fall = walked_clearance(box, 0, 0, rows, cols, rooms, walks, hm)
    r = stand_radius(rooms[0][0], "MOUNTAINS")
    expect(d_stand[point(2.125, 5.125)] == 0.0 and abs(d_stand[point(2.375, 5.125)] - (math.hypot(0.375, 0.125) - r)) < 1e-5
           and abs(d_room[point(2.0, 6.375)] - 0.875) < 1e-5,
           "mountains: a room's stand area is walked (0), its cell beyond it (%.3f) and the land off its rect (%.3f) by their distance"
           % (d_stand[point(2.375, 5.125)], d_room[point(2.0, 6.375)]))
    expect(d_walk[point(3.0, 5.0)] == 0.0 and abs(d_walk[point(3.0, 5.625)] - (0.625 - CORRIDOR_HALF)) < 1e-5,
           "mountains: the exit's corridor between two rooms a cell apart is walked, its tube %.2f either way" % CORRIDOR_HALF)
    expect(fall[point(2.0, 3.875)] > 0.5 and fall[point(2.0, 6.125)] == 0.0 and fall[point(8.0, 6.875)] == 0.0,
           "mountains: the cliffs: the land falls beside a mountain room where it stands under the floor, not uphill nor beside a hill room: %.2f %.2f %.2f"
           % (fall[point(2.0, 3.875)], fall[point(2.0, 6.125)], fall[point(8.0, 6.875)]))
    # an entrance's footprint and its front are walked: the cell north of a room through its north side
    kept, fronts = clearance([{"room": "r", "side": "north", "cells": [[2, 6]]}], {"r": (1.5, 4.5, 1.0, 1.0)})
    d_stand2, d_walk2, _, _ = walked_clearance(box, 0, 0, rows, cols, rooms, fronts, hm, kept=kept)
    expect(kept == [(1.5, 5.5, 1.0, 1.0)] and d_stand2[point(2.375, 6.375)] == 0.0 and d_walk2[point(2.0, 5.625)] == 0.0,
           "mountains: a portal's footprint (%s) and its front through the room's side (%s) are walked" % (kept, fronts))
    # the field on a made-up mountain: no relief on the rooms' rects (their floors and bands)
    T = 2
    yt = 9.5 - (np.arange(10 * T) + 0.5) / T
    coarse = np.repeat((20.0 + 60.0 * np.exp(-((yt - 5.0) ** 2) / 8.0))[:, None], 10 * T, 1).astype(np.float32)
    field, report = MountainField.build(box, coarse, None, rooms, T, say=lambda *_: None, walks=walks)
    on_walks = max(float(np.abs(field.relief[point(x, 5.125)]).max()) for x in (1.875, 2.125, 2.625, 2.875, 3.125, 3.375, 3.875, 4.125))
    expect(on_walks < 1e-6 and float(np.abs(field.relief).max()) > 1.0 and "fall_points" in report,
           "mountains: relief off the walks (%.2f most; the cliffs on: %s points fall) and none on the stands and the corridor (%.4f)"
           % (float(np.abs(field.relief).max()), report.get("fall_points"), on_walks))
    # the skirt (fix round, 2026-10-22): inside every rect the relief never lowers the land (a room's sides stand on it), and it comes in
    # off the rect over SKIRT, never as a cliff along the side's line
    from bake.mountain import SKIRT
    inside, beside = 0.0, 0.0
    for (w, s_, ww, hh), _t, _f in rooms:
        for x in np.arange(w + 0.125, w + ww, 0.25):
            for y in np.arange(s_ + 0.125, s_ + hh, 0.25):
                inside = min(inside, float(field.relief[point(x, y)]))
        for x in np.arange(w + 0.125, w + ww, 0.25):
            beside = min(beside, float(field.relief[point(x, s_ - 0.125)]), float(field.relief[point(x, s_ + hh + 0.125)]))
    expect(inside >= 0.0 and float(field.relief.min()) < -3.0 and beside > 0.5 * float(field.relief.min()),
           "mountains: the relief never lowers a room's rect (least %.2f inside), and right beside it only eased (%.2f, of %.2f; SKIRT %s)"
           % (inside, beside, float(field.relief.min()), SKIRT))


def check_doors(expect):
    """bake/doors.py on a made-up box: a portal's door on a room's north side, the land rising 10 over its floor beyond the side and the
    room's core tilting up to it: faults() names it, hold() lays the threshold at the floor (faults() then none), lets the room's own core
    down only, never touches the room beside it nor the land away from the door, never raises water."""
    from bake import doors
    box = {"west": 0, "east": 9, "south": 0, "north": 9}
    rows = cols = 10 * FINE
    ys = 9.5 - (np.arange(rows) + 0.5) / FINE
    land = np.repeat((20.0 + 10.0 * np.clip((ys - 5.5) * 2.0, 0.0, 1.0))[:, None], cols, 1)
    # room r at cell (2, 5), its core tilting up northward (0.15 a unit); room q beside it at (3, 5), 26 high; a pond west of the door
    rooms_doc = {"r": {"floor": 20.0, "core": [18, 23, 34, 39], "inset": [1, 1, 1, 1]}, "q": {"floor": 26.0, "core": [26, 31, 34, 39], "inset": [1, 1, 1, 1]}}
    land[33:40, 17:24] = 20.0 + 0.15 * 16.0 * (5.0 - ys[33:40, None]) * -1.0
    land[33:40, 25:32] = 26.0
    wet = np.zeros(land.shape, bool)
    wet[30:34, 14:17] = True
    land[wet] = 12.0
    door = doors.doors_of([{"space": "s", "room": "r", "side": "north", "display": "portal", "icon": "cave", "cells": [[2, 6]]},
                           {"space": "t", "room": "r", "side": "up", "display": "portal", "icon": "cave", "cells": []},
                           {"space": "u", "room": "x", "side": "north", "display": "portal", "icon": "cave", "cells": []}],
                          {"r": (1.5, 4.5, 1.0, 1.0), "q": (2.5, 4.5, 1.0, 1.0)})
    expect(len(door) == 1 and (door[0]["x"], door[0]["y"], door[0]["cx"], door[0]["cy"]) == (2.0, 5.5, 2.0, 5.0),
           "doors: only a portal's way across a compass side of a stamped room, on the side's line at its footprint's middle: %s" % door)
    before = land.copy()
    found = doors.faults(land, box, door, rooms_doc, wet)
    report = doors.hold(land, box, door, rooms_doc, wet)
    after = doors.faults(land, box, door, rooms_doc, wet)
    expect(found and not after and report["held"] == 1,
           "doors: the threshold under the land is found (%s), held at the floor (%s), then none (%s)" % (found, report, after))
    expect(np.array_equal(land[33:40, 25:32], before[33:40, 25:32]) and np.array_equal(land[:, 50:], before[:, 50:])
           and np.array_equal(land[:20, :], before[:20, :]),
           "doors: the room beside and the land away from the door are untouched")
    expect((land[34:39, 18:23] <= before[34:39, 18:23] + 1e-9).all() and (land[wet] <= before[wet] + 1e-9).all()
           and np.array_equal(land[36:38, 19:21], before[36:38, 19:21]),
           "doors: the room's own core is only let down, its stand round its middle untouched, the water never raised")


def check_ledges(expect):
    """The release's ledge contract (bake/tools/verify.py ledge_faults()) on made-up planner files and world.json entries: a whole zigzag kept,
    one with a stretch steeper than a lane left to a ladder; planned ledges shipping none, a count short of the planned with nothing
    left to ladders, a planner file the bake did not read, or one with no ledge, each a fault."""
    import tempfile
    whole = [[0, 0, 0], [0, 0.2, 0], [1, 0.8, 0], [0, 1.4, 0], [0, 1.6, 0]]
    broken = [[0, 0, 0], [0, 0.2, 0], [0.5, 3.9, 0], [0, 4.0, 0]]
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "ledges.json")
        with open(path, "w") as handle:
            json.dump({"ledges": [{"rooms": ["1", "2"], "course": whole, "whole": True},
                                  {"rooms": ["3", "4"], "course": broken, "whole": False}]}, handle)
        planned, kept = planned_ledges(path), read_ledges(path)
    expect(len(planned) == 2 and len(kept) == 1 and kept[0]["rooms"] == ["1", "2"],
           "ledges: of a whole zigzag and a broken one both planned, the whole one kept: %d, %s" % (len(planned), kept))
    good = {"count": 1, "planned": 2, "left_to_ladders": 1}
    expect(ledge_faults(good, 1, 2) == [] and ledge_faults({"count": 0, "planned": None, "left_to_ladders": 0}, 0) == [],
           "ledges: a bake shipping what it planned less the broken, and one with no --ledges, hold: %s" % ledge_faults(good, 1, 2))
    expect(ledge_faults({"count": 0, "planned": 40, "left_to_ladders": 0}, 0),
           "ledges: 40 planned and none shipped is a fault")
    expect(ledge_faults({"count": 0, "planned": 3, "left_to_ladders": 3}, 0),
           "ledges: planned, every one left to ladders, none shipped is a fault")
    expect(ledge_faults({"count": 20, "planned": 26, "left_to_ladders": 0}, 20),
           "ledges: shipped short of planned with nothing left to ladders is a fault")
    expect(ledge_faults(good, 0, 2), "ledges: ledges.json emptier than world.json says is a fault")
    expect(ledge_faults({"count": 0, "planned": None, "left_to_ladders": 0}, 0, 43),
           "ledges: a release's planner file the bake did not read (no --ledges) is a fault")
    expect(ledge_faults({"count": 0, "planned": 0, "left_to_ladders": 0}, 0, 0),
           "ledges: a planner file with no ledge at all is a fault")


def check_keep_statements(expect):
    """keep_statements() on made-up floors (--check): an `above` statement whose upper end is a bridge the settle stood at its banks lowers the
    lower end, a free upper end rises, a chain holds after it, a level group goes to its pinned member, and where both ends are pinned it says so."""
    specs = [{"id": i, "f": f} for i, f in (("a", 113.75), ("b", 100.0), ("c", 104.0), ("d", 108.5), ("e", 50.0), ("g", 51.0), ("h", 40.0))]
    fixed = {"br": {"floor": 115.1875, "kind": "bridge"}, "br2": {"floor": 30.0, "kind": "bridge"}}
    edges = [("br", "a", 1.6, "HS.9"), ("c", "b", 5.0, "HS.2"), ("d", "c", 5.0, "HS.3"), ("br2", "br", 1.0, "HS.x")]
    rows = keep_statements(specs, fixed, edges, [["e", "g"]], pinned={"g"})
    f = {s["id"]: s["f"] for s in specs}
    expect(115.1875 - f["a"] >= 1.6 - STORY_TOLERANCE and f["a"] < 113.75, "a statement over a bridge lowers its other end: %s" % f["a"])
    expect(f["c"] - f["b"] >= 5.0 - STORY_TOLERANCE and f["d"] - f["c"] >= 5.0 - STORY_TOLERANCE and f["b"] == 100.0, "a chain of statements holds, its free upper ends risen: %s" % f)
    expect(f["e"] == 51.0 and f["h"] == 40.0, "a level group goes to its pinned member, other rooms stay: %s" % f)
    expect(any(r["id"] == "HS.x" and r["held"] is False for r in rows), "two pinned ends are listed held false: %s" % rows)
    specs = [{"id": "ledge", "f": 113.75}, {"id": "river", "f": 110.75}, {"id": "far", "f": 100.0}]
    keep_statements(specs, {"deck": {"floor": 115.1875, "kind": "bridge"}}, [("deck", "ledge", 3.0, "HS.9")], [], steps=[("ledge", "river", 3.0), ("river", "far", 2.0)])
    f = {s["id"]: s["f"] for s in specs}
    expect(115.1875 - f["ledge"] >= 3.0 - STORY_TOLERANCE and f["ledge"] - f["river"] >= 3.0 - STORY_TOLERANCE and f["far"] == 100.0,
           "a room a statement lowers takes the room under it by a way down with it, as far as its step needs, no further: %s" % f)


def check_surface(expect):
    """tools/surface_bake.py on made-up maps (--check): a plate under a 15 drop keeps its floor and a smaller blob, a cliff cut stands off the cell
    line, a corridor keeps its grade or is listed as a steep walk, a hand river never rises, quick and release agree on the plates and the corridors,
    and the tiles meet (the same map solved with two tile sizes)."""
    from bake import surface_bake as sb
    box = {"west": 0, "east": 39, "south": 0, "north": 11}

    def room(i, x, y, terrain, f, exits=(), sides="FFFF", **kw):
        return dict({"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": list(exits), "sides": sides}, **kw)

    # a mountain pair 15 apart with a walked exit (an S-bend or a steep walk) and a cliff beside, a hill pair with a gentle exit
    rooms = [room("1", 5, 5, "MOUNTAINS", 100.0, [("east", ["2"], ["EXIT"])], "CCFC"),
             room("2", 6, 5, "MOUNTAINS", 115.0, [("west", ["1"], ["EXIT"])], "CCCC"),
             room("3", 5, 7, "HILLS", 40.0), room("4", 5, 6, "MOUNTAINS", 90.0, sides="CFFF"),
             room("5", 20, 5, "HILLS", 50.0, [("east", ["6"], ["EXIT"])]), room("6", 21, 5, "HILLS", 52.0, [("west", ["5"], ["EXIT"])]),
             room("7", 30, 5, "FIELD", 20.0, [("east", ["8"], ["EXIT"])]), room("8", 31, 5, "FIELD", 18.0, [("west", ["7"], ["EXIT"])])]
    river = {"id": "T.1", "points": [(33.0, 8.0), (34.0, 8.0), (36.0, 8.0)], "width": 0.5}
    inputs = sb.synthetic(box, rooms, land=51.0, rivers=[river])
    inputs["info"]["1"]["sides"] = "CCFC"
    results = {}
    for mode in ("quick", "release"):
        results[mode] = sb.build(inputs, mode, 2, lambda m: None)
        # (the paint's points and ways are made after the planes stage, on the final plates: the surface makes the classes alone; here the plates are the surface's)
        results[mode]["paint"] = sb.paint_layers(sb.ctx.fork_context(), 2, lambda m: None)
    fine = results["release"]["fine"].astype(np.float32)
    doc = results["release"]["document"]

    def at(result, x, y):
        i = (x - box["west"] + 0.5) * FINE - 0.5
        j = (box["north"] + 0.5 - y) * FINE - 0.5
        b = result["fine"][int(j):int(j) + 2, int(i):int(i) + 2].astype(np.float64)
        tx, ty = i - int(i), j - int(j)
        return float((b[0, 0] * (1 - tx) + b[0, 1] * tx) * (1 - ty) + (b[1, 0] * (1 - tx) + b[1, 1] * tx) * ty)
    def near(result, x, y):
        i = int(round((x - box["west"] + 0.5) * FINE - 0.5))
        j = int(round((box["north"] + 0.5 - y) * FINE - 0.5))
        return float(result["fine"][j, i])
    for mode in ("quick", "release"):
        off = [k for k, p in doc["plates"].items() if abs(at(results[mode], p["c"][0], p["c"][1]) - p["f"]) > 0.05]
        expect(not off, "surface %s: every plate floor reads exactly at its centre (off: %s)" % (mode, off))
    expect(max(doc["plates"]["1"]["rim"]) <= 4.0 * 1.12 + 1e-2 and min(doc["plates"]["1"]["rim"]) >= 2.5 * 0.88 - 1e-2, "the plate of a mountain room under a 15 drop is a small blob (its rim: the radii within the outline's wobble): rim %s" % doc["plates"]["1"]["rim"])
    expect(doc["cuts"].get("side", 0) >= 1 and int((results["release"]["cuts"] > 0).sum()) > 0, "a cliff side makes a cut, and cuts.bin has its edges: %s" % doc["cuts"])
    steep = {(r["a"], r["b"]) for r in doc["steep_walks"]}
    expect(("1", "2") in steep or doc["corridors"]["bent"] >= 1, "a 15 step on a walked exit is an S-bend or a listed steep walk: bent %d steep %s" % (doc["corridors"]["bent"], sorted(steep)))
    lo, hi = 50.0, 52.0
    mid = [at(results["release"], 20.5 + 0.1 * k, 5.0) for k in range(1, 9)]
    expect(min(mid) >= lo - 0.5 and max(mid) <= hi + 0.5, "the corridor between two hill rooms stays between their floors: %s" % [round(v, 2) for v in mid])
    # The water over a hand course (bake/water_bake.py) is flat stretches stepping down; its bed rises to each stretch's lip (a
    # sill), so what never rises downstream is the water's level, and the bed stays under it.
    water = results["release"]["water"]
    label = np.zeros(results["release"]["fine"].shape, np.int32)
    for j, i0, n, k in water["runs"]:
        label[j, i0:i0 + n] = k
    levels = {r["id"]: r["level"] for r in water["document"]["reaches"]}
    course_levels = []
    for k in range(0, 30):
        i = int(round((33.0 + 0.1 * k - box["west"] + 0.5) * FINE - 0.5))
        j = int(round((box["north"] + 0.5 - 8.0) * FINE - 0.5))
        if label[j, i] > 0:
            course_levels.append(levels[int(label[j, i])])
            expect(near(results["release"], 33.0 + 0.1 * k, 8.0) <= levels[int(label[j, i])] - 0.2, "a hand river's bed lies under its water at %d" % k)
    expect(len(course_levels) >= 20 and all(b <= a + 0.01 for a, b in zip(course_levels, course_levels[1:])),
           "a hand river's water never rises downstream: %s" % course_levels[:30])
    worst = 0.0
    for row in results["release"]["corridors"]:
        flat = row[8]
        for k in range(0, len(flat), 3):
            a_, b_ = near(results["quick"], flat[k], flat[k + 1]), near(results["release"], flat[k], flat[k + 1])
            worst = max(worst, abs(a_ - b_) - 2.0 ** (math.floor(math.log2(max(abs(a_), 1e-3))) - 10))
    expect(worst <= 0.1, "quick and release agree on every corridor's centre line within 0.1: %.3f" % worst)
    # the paint (R6): a plate's centre is its floor, a walked pair's path runs between the centres, the plate's mask is held off a cell line where
    # the terrain changes (3 hills, 4 mountains), the same in both modes and the same bytes again
    for mode in ("quick", "release"):
        expect(results[mode].get("paint") is not None, "surface %s: the paint is made" % mode)
    paint = results["release"]["paint"]
    expect(np.array_equal(paint["paint"], results["quick"]["paint"]["paint"]) and np.array_equal(paint["classes"], results["quick"]["paint"]["classes"]),
           "the paint is the same in quick and release (it reads the constraints, not the solve)")
    sb.build(inputs, "release", 2, lambda m: None)
    again = sb.paint_layers(sb.ctx.fork_context(), 2, lambda m: None)
    expect(np.array_equal(again["paint"], paint["paint"]) and np.array_equal(again["classes"], paint["classes"]), "the paint is the same bytes again")
    west_p, south_p, east_p, north_p = paint["cells"]

    def paint_at(x, y, channel):
        i = int(round((x - west_p + 0.5) * FINE - 0.5))
        j = int(round((north_p + 0.5 - y) * FINE - 0.5))
        return int(paint["paint"][j, i, channel])
    expect(all(paint_at(float(r["x"]), float(r["y"]), 0) >= 250 for r in rooms), "paint: every plate's centre is its floor (R 255): %s" % [paint_at(float(r["x"]), float(r["y"]), 0) for r in rooms])
    walk = [min(paint_at(20.0 + 0.125 * k, 5.0 + 0.0625 * m, 1) for m in range(-4, 5)) for k in range(0, 9)]
    expect(max(walk) < 100, "paint: the path between two walked hill rooms runs from centre to centre (G within 1.5 half widths at the nearest point): %s" % walk)
    expect(paint_at(30.5, 3.0, 1) == 255, "paint: no path where nothing is walked")
    held = paint_at(5.0, 6.5 + 0.25 / 16.0, 0)
    expect(held == 0, "paint: a plate is held off the cell line between a hill room and a mountain room (R %d at a quarter unit)" % held)
    expect(paint["stats"]["plate_affinity"] < 1.5, "paint: the plates' edges have no liking for the cell lines (%.2f of uniform)" % paint["stats"]["plate_affinity"])
    # the ways (paint_ways.bin): every walked route one line; read bilinear as the land reads it, its offsets put each route's own centre line
    # at its centre (within 0.3 units at every sample but a free end's last unit: the distance read from G was up to a unit out between two
    # rows of points), the same
    # in both modes and again
    ways = paint["ways"].astype(np.float64)
    expect(np.array_equal(paint["ways"], results["quick"]["paint"]["ways"]) and np.array_equal(again["ways"], paint["ways"]), "the ways are the same in both modes and again")
    j0_p, _j1_p, i0_p, _i1_p = paint["area"]

    def way_distance(px, py):
        x, y = px - i0_p, py - j0_p
        xi, yi = int(math.floor(x)), int(math.floor(y))
        fx, fy = x - xi, y - yi
        w = sum(ways[yi + dy, xi + dx] * (fx if dx else 1 - fx) * (fy if dy else 1 - fy) for dy in (0, 1) for dx in (0, 1))
        return math.hypot((w[0] - 128.0) / sb.WAY_SCALE, (w[1] - 128.0) / sb.WAY_SCALE) if w[3] > 127 else float("inf")
    routes = sb.paint_paths(sb.ctx.fork_context())
    # (a free end's last unit is round, its offsets radial: up to half a unit at the tip)
    off_line = max((way_distance(float(x), float(y)) for r in routes for x, y in r["line"][2:-2]), default=0.0)
    expect(routes and off_line < 0.3, "paint: every walked route's centre line reads as its centre from the ways (%.2f units at most, %d routes)" % (off_line, len(routes)))
    saved = (sb.ctx.CORE, sb.ctx.OVERLAP)  # the tile size every module reads (bake/ctx.py)
    try:
        sb.ctx.CORE, sb.ctx.OVERLAP = 96, 24
        other = sb.build(sb.synthetic(box, rooms, land=51.0, rivers=[river]), "release", 2, lambda m: None)
    finally:
        sb.ctx.CORE, sb.ctx.OVERLAP = saved
    seam = float(np.abs(other["fine"].astype(np.float32) - fine).max())
    expect(seam < 2.5, "the tiles meet: the same map solved with two tile sizes differs by %.2f at most" % seam)


def check_settle(expect):
    """The port of settle_surface() on made-up rooms (--check): a built group stands flat at the land of its way in from the
    open; a river under a bridge lies RIVER_DIP under the water either side, the bridge BRIDGE_CLEARANCE over it, the banks
    rise by BANK_SHARE of the lift; a vessel lies AFLOAT_DECK over its river; a bridge over a gorge stands between its
    banks; a bridge in its river's own cell stands over the water at its banks."""
    def room(x, y, terrain, exits=()):
        return {"name": "r", "terrain": terrain, "x": x, "y": y, "z": 0, "exits": [(d, [t], []) for d, t in exits], "desc": ""}

    # A street of three CITY rooms (a, b, c) with a field room d to its west and e to its east: doors d and e.
    rooms = {"a": room(1, 0, "CITY", [("west", "d"), ("east", "b")]), "b": room(2, 0, "CITY", [("west", "a"), ("east", "c")]),
             "c": room(3, 0, "CITY", [("west", "b"), ("east", "e")]), "d": room(0, 0, "FIELD", [("east", "a")]),
             "e": room(4, 0, "FIELD", [("west", "c")])}
    land = {(0, 0): 10.0, (1, 0): 30.0, (2, 0): 50.0, (3, 0): 70.0, (4, 0): 20.0}
    cell = {k: (v["x"], v["y"], 0) for k, v in rooms.items()}
    facts = {"surface_ids": list(rooms)}
    result = settle_surface(Settling(rooms, cell, facts, lambda x, y: land.get((x, y), 0.0)))
    expect(all(abs(result["surface"][k] - 15.0) < 1e-9 for k in "abc") and result["surface"]["d"] == 10.0,
           "a built group stands flat at the mean of the land of its doors: %s" % result["surface"])
    # A river room r2 between banks r1 and r3 (water either side), a bridge b over its cell; the banks u and v of the road.
    rooms = {"u": room(0, 0, "FIELD", [("east", "b")]), "b": room(1, 0, "ROAD", [("west", "u"), ("east", "v")]),
             "v": room(2, 0, "FIELD", [("west", "b")]), "r1": room(1, 1, "WATER", [("south", "r2")]),
             "r2": room(1, 0, "WATER", [("north", "r1"), ("south", "r3")]), "r3": room(1, -1, "WATER", [("north", "r2")])}
    land = {(0, 0): 4.0, (2, 0): 4.0, (1, 0): 3.0, (1, 1): 2.0, (1, -1): 2.0}
    cell = {k: (v["x"], v["y"], 0) for k, v in rooms.items()}
    facts = {"surface_ids": list(rooms), "under": [["r2", "b", "r1", "r3"]], "bridges": ["b"]}
    result = settle_surface(Settling(rooms, cell, facts, lambda x, y: land.get((x, y), 0.0)))
    surface = result["surface"]
    expect(abs(surface["r2"] - (2.0 - RIVER_DIP)) < 1e-9, "a river under a bridge lies RIVER_DIP under the water either side: %s" % surface["r2"])
    expect(abs(surface["r1"] - (2.0 - RIVER_DIP * 0.75)) < 1e-9 and abs(surface["r3"] - (2.0 - RIVER_DIP * 0.75)) < 1e-9,
           "and the water on its course is let down less: %s %s" % (surface["r1"], surface["r3"]))
    expect(abs(surface["b"] - max(4.0, 2.0 + BRIDGE_CLEARANCE_MIN)) < 1e-9, "the bridge stands at its banks' level, over the water by BRIDGE_CLEARANCE_MIN at least: %s" % surface["b"])
    expect(abs(surface["u"] - 4.0) < 1e-9 and abs(surface["v"] - 4.0) < 1e-9, "and the banks of the road stay (the ramp of their bands rises): %s %s" % (surface["u"], surface["v"]))
    land = {(0, 0): 1.0, (2, 0): 1.5, (1, 0): 3.0, (1, 1): 2.0, (1, -1): 2.0}
    low = settle_surface(Settling(rooms, cell, facts, lambda x, y: land.get((x, y), 0.0)))["surface"]
    expect(abs(low["b"] - (2.0 + BRIDGE_CLEARANCE_MIN)) < 1e-9, "over low banks the deck keeps its minimum clearance over the water: %s" % low["b"])
    expect(low["v"] == 1.5 and abs(low["u"] - max(1.0, low["b"] - STEP_MAX)) < 1e-9,
           "and a bank further than a step under the deck rises to the step (FIX.798 step 5, settle.deck_ends()): %s %s" % (low["u"], low["v"]))
    # A vessel afloat on the river, and a bridge over a gorge (a stream beside it, no river under it).
    facts = {"surface_ids": list(rooms), "under": [["r2", "b", "r1", "r3"]], "bridges": ["b"], "afloat": ["b"]}
    afloat = settle_surface(Settling(rooms, cell, facts, lambda x, y: land.get((x, y), 0.0)))["surface"]
    expect(abs(afloat["b"] - (afloat["r2"] + AFLOAT_DECK)) < 1e-9 and afloat["r1"] == 2.0, "a vessel lies AFLOAT_DECK over its river, which is not let down: %s" % afloat["b"])
    gorge = {"u": room(0, 0, "FIELD", [("east", "g")]), "g": room(1, 0, "ROAD", [("west", "u"), ("east", "v")]), "v": room(2, 0, "FIELD", [("west", "g")])}
    land = {(0, 0): 10.0, (1, 0): 0.0, (2, 0): 14.0}
    cell = {k: (v["x"], v["y"], 0) for k, v in gorge.items()}
    surface = settle_surface(Settling(gorge, cell, {"surface_ids": list(gorge), "bridges": ["g"]}, lambda x, y: land.get((x, y), 0.0)))["surface"]
    expect(surface["g"] == 10.0, "a bridge over a gorge stands at the nearer bank's land, never under both: %s" % surface["g"])
    # A bridge in its river's own cell: at the higher bank's floor, over the water by BRIDGE_CLEARANCE_MIN at least.
    deck = {"u": room(0, 0, "FIELD", [("east", "g")]), "g": room(1, 0, "WATER", [("west", "u"), ("east", "v")]), "v": room(2, 0, "FIELD", [("west", "g")])}
    land = {(0, 0): 12.0, (1, 0): 2.0, (2, 0): 14.0}
    surface = settle_surface(Settling(deck, cell, {"surface_ids": list(deck), "decks": {"g": [["u", "v", 1]]}, "bridges": ["g"]},
                                      lambda x, y: land.get((x, y), 0.0)))["surface"]
    expect(abs(surface["g"] - 14.0) < 1e-9, "a deck in its river's own cell stands at the higher bank's floor: %s" % surface["g"])


def check_layer(expect):
    """Checks the knowledge layer on made-up cases (--check; tests/test_world_bake.py): the sign rule, a surface
    area solved from its facts with the rooms round it held, and an area's land."""
    # --- The sign rule on one exit.
    item = lambda rank, value, name: {"rank": rank, "value": value, "name": name}
    kept, lost, verdict, rank = exit_verdict([item(4, 2.3, "slope"), item(5, -2.0, "cue")])
    expect([i["name"] for i in kept] == ["slope"] and [(i["name"], why) for i, why in lost] == [("cue", "outranked")]
           and verdict == 1 and rank == 4, "two sources against each other on one exit: the higher rank wins, the lower is dropped")
    kept, lost, verdict, _ = exit_verdict([item(4, 2.3, "slope"), item(5, 2.0, "cue")])
    expect(len(kept) == 2 and not lost and verdict == 1, "two sources leaning one way are both kept")
    kept, lost, verdict, _ = exit_verdict([item(4, 0.0, "level"), item(5, -2.0, "cue")])
    expect(len(kept) == 2 and not lost and verdict == -1, "an exit drawn level takes no side and is averaged in")
    kept, lost, verdict, _ = exit_verdict([item(5, 2.0, "a"), item(5, -2.0, "b"), item(5, 0.0, "c"), item(4, 0.0, "level")])
    expect([i["name"] for i in kept] == ["level"] and len(lost) == 3 and verdict == 0, "a rank that says both ways is silent, all of it")
    kept, lost, verdict, rank = exit_verdict([item(2, -0.3, "FLOW"), item(4, 2.3, "slope"), item(5, -2.0, "cue"), item(1, 1.0, "hand peak")])
    expect(sorted(i["name"] for i in kept) == ["hand peak", "slope"] and verdict == 1 and rank == 1
           and sorted(i["name"] for i, _ in lost) == ["FLOW", "cue"], "the hand outranks the map's flags, and they the slope and the words")
    # --- A made-up map: 8 by 8 rooms of field on a slope, the middle 6 by 6 an area; a river along one row.
    size = 8
    rooms = {}
    at = lambda x, y: str(100 + y * size + x)
    for y in range(size):
        for x in range(size):
            exits = []
            for direction, (dx, dy) in COMPASS_STEP.items():
                if 0 <= x + dx < size and 0 <= y + dy < size:
                    flags = ["FLOW"] if y == 2 and direction == "east" else []
                    exits.append((direction, [at(x + dx, y + dy)], flags))
            rooms[at(x, y)] = {"name": "Summit" if (x, y) == (4, 5) else "River" if y == 2 else "Field", "server": "",
                               "terrain": "WATER" if y == 2 else "MOUNTAINS" if (x, y) == (4, 5) else "FIELD",
                               "x": x, "y": y, "z": 0, "area": "", "exits": exits, "desc": ""}
    # A way up between two rooms side by side (the client raises such a pair; here the land takes the step).
    rooms[at(1, 6)]["exits"].append(("up", [at(2, 6)], []))
    rooms[at(2, 6)]["exits"].append(("down", [at(1, 6)], []))
    settings = {"prior_weight": 0.12, "step_max": 2.4, "rough_step_max": 4.6, "climb_max": 6.9, "terrain_lift": {},
                "water_below": 0.6, "water_drop": 8.0}
    # The heightmap: a rise in the middle, which the river, flowing east, would have to climb, falling a little
    # to the east over all, so that the river can run down between the rooms held outside the area.
    prior_of = lambda x, y: 14.0 - 0.5 * x + 0.4 * y + 1.5 * min(x, size - 1 - x)
    body = set(rooms)
    mask = {at(x, y) for x in range(1, 7) for y in range(1, 7)}
    key_of = {i: "mume:" + i for i in rooms}

    def fact(fact_id, kind, a, b, value, source, sigma):
        return {"id": fact_id, "kind": kind, "a": a, "b": b, "value": value, "sigma": sigma, "source": source,
                "rank": SOURCE_RANK[source]}

    facts = [
        fact("xd:1", "rise", at(1, 4), at(2, 4), -2.3, "exit_desc", 1.0),          # the exit's words: down to the east
        fact("rd:cue:1", "rise", at(1, 4), at(2, 4), 2.0, "room_desc", 1.5),      # the words: up to the east
        fact("xd:2", "rise", at(3, 4), at(4, 4), 2.3, "exit_desc", 1.0),
        fact("rd:cue:2", "rise", at(4, 4), at(3, 4), -2.0, "room_desc", 1.5),     # the same way, said from the other end
        fact("xd:3", "rise", at(5, 3), at(5, 4), 2.3, "exit_desc", 1.0),            # vetoed below
        fact("xd:4", "storey", at(5, 5), at(6, 5), 4.6, "exit_desc", 1.0),
        fact("xd:5", "rise", at(3, 2), at(4, 2), 2.3, "exit_desc", 1.0),            # against the river's FLOW
        fact("xd:6", "rise", at(0, 4), at(1, 4), 0.0, "exit_desc", 1.0),            # level, across the seam
        fact("me:1", "rise", at(1, 6), at(2, 6), 2.5, "room_desc", 1.5),          # a word step on the way up
        fact("rd:peak:1", "peak", at(4, 5), None, 0.5, "room_desc", 1.5),
        fact("rd:valley:1", "valley", at(2, 3), None, 0.0, "room_desc", 1.5),
        fact("hand:rise", "rise", at(5, 6), at(6, 6), 1.25, "hand", 1.0),
    ] + [fact("rd:river:%d" % x, "river", at(x, 2), None, 0.0, "room_desc", 1.5) for x in range(1, 7)]
    area = {"name": "made-up", "kind": "surface", "draft": False, "title": "", "mask": mask, "border": set(),
            "facts": facts, "pins": {at(3, 6): 21.5}, "veto": {"xd:3"}, "settings": dict(LAYER_DEFAULTS)}
    layer = {"areas": [area], "surface": [area], "absent": set(), "key_of": key_of, "report": {}}
    plain, _, plain_report, _ = room_heights(rooms, settings, prior_of, body)
    height, _, report, solve = room_heights(rooms, settings, prior_of, body, frozenset(), layer)
    made = solve["areas"]["made-up"]
    off = {"settings": readings_settings({}), "facts": [{"id": "rr:x", "kind": "rise", "a": at(0, 0), "b": at(1, 0),
                                                       "value": 1.5, "sigma": 0.8, "basis": "stated", "rise": None}]}
    expect(room_heights(rooms, settings, prior_of, body, frozenset(), layer, off)[0] == height,
           "the readings' first-solve pass, off, leaves every height as it was (TODO Y.1)")
    outside = [i for i in rooms if i not in mask]
    expect(all(repr(height[i]) == repr(plain[i]) for i in outside), "every room outside the area stands where it stood without the layer")
    expect(report["table"]["outside"]["md5"] != report["table"]["md5"] and report["table"]["outside"]["rooms"] == len(outside)
           and plain_report["table"]["md5"] == plain_report["table"]["outside"]["md5"], "and the table's md5 outside the area says so")
    expect(any(abs(height[i] - plain[i]) > 0.01 for i in mask), "the area's rooms are solved again")
    expect(abs(height[at(3, 6)] - 21.5) < 1e-9 and abs((height[at(6, 6)] - height[at(5, 6)]) - 1.25) < 1e-9
           and made["hand"] == {"pins": 1, "ties": 1, "residual": 0.0}, "the hand's height and the hand's rise are exact: %s" % made["hand"])
    conflicts = {tuple(c["exit"]): c for c in made["sign_conflicts"]}
    first = conflicts.get(("mume:" + at(1, 4), "mume:" + at(2, 4)))
    expect(first is not None and any(d.startswith("rd:cue:1") for d in first["dropped"]) and any(k.startswith("xd:1") for k in first["kept"]),
           "the exit's words against the room's words on one exit: the words are dropped, and logged: %s" % first)
    expect(height[at(2, 4)] < height[at(1, 4)], "and the ground falls the way the exit's words say")
    expect(("mume:" + at(3, 4), "mume:" + at(4, 4)) not in conflicts and height[at(4, 4)] > height[at(3, 4)],
           "the two kinds of words agreeing are both kept")
    river = conflicts.get(("mume:" + at(3, 2), "mume:" + at(4, 2)))
    expect(river is not None and any(d.startswith("xd:5") for d in river["dropped"]), "the map's FLOW outranks the exit's words, logged: %s" % river)
    expect(made["facts"]["vetoed"] == ["xd:3"] and made["facts"]["not_the_lands"] == {"storey": 1}, "the veto and the storey are said")
    expect(all(height[at(x + 1, 2)] <= height[at(x, 2)] + 1e-6 for x in range(0, 7) if at(x, 2) in mask or at(x + 1, 2) in mask),
           "no river rises downstream in the area: %s" % [round(height[at(x, 2)], 2) for x in range(size)])
    expect(all(height[at(x, 2)] <= height[at(x, y)] + 1e-6 for x in range(1, 7) for y in (1, 3)), "the river lies no higher than its banks")
    summit = at(4, 5)
    expect(all(height[summit] >= height[at(4 + dx, 5 + dy)] + 0.5 - 1e-6 for dx, dy in COMPASS_STEP.values()),
           "the peak stands over its neighbours: %.2f over %s" % (height[summit], [round(height[at(4 + dx, 5 + dy)], 2) for dx, dy in COMPASS_STEP.values()]))
    valley = at(2, 3)
    expect(all(height[valley] <= height[at(2 + dx, 3 + dy)] + 1e-6 for dx, dy in COMPASS_STEP.values() if rooms[at(2 + dx, 3 + dy)]["terrain"] != "WATER"),
           "the valley stands no higher than its neighbours, the river beside it apart, which lies under it")
    steps = made["steps"]
    # A step from the water up to its bank may break its limit by the water's own drop (the first solve's water
    # steps, which the area runs last): every other step of the area keeps its limit.
    wet = lambda key: rooms[key.split(":", 1)[1]]["terrain"] in WATERY
    bank_step = lambda a, b: (rooms[a]["terrain"] in WATERY) != (rooms[b]["terrain"] in WATERY)
    expect(not [o for o in steps["over_limit"] if not any(o["held"]) and wet(o["exit"][0]) == wet(o["exit"][1])],
           "no step between two rooms of the area is over its limit but the water's to its bank: %s" % steps["over_limit"])
    expect(all(o["step"] <= o["limit"] + settings["water_drop"] + 1e-6 for o in steps["over_limit"] if wet(o["exit"][0]) != wet(o["exit"][1])),
           "and the water's by its drop at the most: %s" % steps["over_limit"])
    expect(steps["given_at_a_held_room"] == 1 and any(o["held"][0] != o["held"][1] for o in steps["over_limit"]),
           "the step that gives where the hand's pin stands too high for its neighbours is the pin's own, and it is listed: %s" % steps["over_limit"])
    pinned = at(3, 6)
    worst = max(abs(height[b] - height[a]) - limit for a, b, limit in solve["limits"] if a in mask and b in mask and pinned not in (a, b)
                and {a, b} != {at(5, 6), at(6, 6)} and {a, b} != {at(1, 6), at(2, 6)} and not bank_step(a, b))
    expect(worst <= 1e-6, "checked on the heights themselves: the worst step is %.6f over its limit" % worst)
    expect(not made["inequalities"]["broken"], "no peak, valley, river or FLOW is broken: %s" % made["inequalities"]["broken"])
    expect(report["table"]["rooms"] == size * size and len(made["height_src"]) == len(mask), "every room of the area has its source")
    sources = {key: row[1] for key, row in made["height_src"].items()}
    expect(sources["mume:" + at(3, 6)] == "hand" and sources["mume:" + at(1, 4)] == "exit_desc" and sources["mume:" + at(5, 1)] == "dem",
           "a pinned room's source is the hand, a room on an exit's slope its words, a room no fact speaks of the heightmap")
    expect(made["height_src"]["mume:" + at(3, 6)][2] == 0.0, "and the hand's residual is 0")
    taken = made["consumed_exits"]
    expect(len(taken) == 1 and taken[0]["rooms"] == [at(1, 6), at(2, 6)] and taken[0]["facts"] == ["me:1"]
           and height[at(2, 6)] >= height[at(1, 6)] + 2.5 - 1e-6 and abs(taken[0]["land"] - (height[at(2, 6)] - height[at(1, 6)])) < 0.001,
           "the word step on the way up is in the land, all of it, and listed for the client: %s" % taken)
    again, _, _, _ = room_heights(rooms, settings, prior_of, body, frozenset(), layer)
    expect(all(repr(again[i]) == repr(height[i]) for i in rooms), "the same inputs give the same heights")
    # A room of a local-space area takes no height, and its cell is the land's.
    gone = frozenset({at(0, 0)})
    without, _, gone_report, _ = room_heights(rooms, settings, prior_of, body, gone)
    expect(at(0, 0) not in without and gone_report["rooms"] == size * size - 1 and gone_report["rooms_of_local_space_areas"] == 1,
           "a room of a local-space area has no height on the land")
    # --- An area's land: a flat heightmap with a fin on it, two rooms 12 texels apart, the old land as it was.
    width = rows = 60
    prior = [5.0 + (30.0 if x == 30 and 20 <= y < 40 else 0.0) for y in range(rows) for x in range(width)]
    old = list(prior)
    fixed = {30 * width + 24: 8.0, 30 * width + 36: 12.0}
    options = dict(LAYER_DEFAULTS, land_blur=2.0)
    land, region, change = area_land(old, prior, fixed, set(fixed), width, rows, 2, options)
    inside = set(region)
    expect(region and all(land[i] == old[i] for i in range(width * rows) if i not in inside), "outside an area's region the land is the old land, texel for texel")
    expect(all(land[i] == value for i, value in fixed.items()), "the rooms' texels keep the rooms' heights")
    fin = land[30 * width + 30]
    expect(fin < 5.0 + 30.0 * 0.6 and fin > 8.0, "the heightmap's fin between two rooms is cut down to the rooms' own ground: %.2f of 35" % fin)
    rim = max(abs(land[i] - land[j]) for i in region for j in (i - 1, i + 1, i - width, i + width)
              if 0 <= j < width * rows and j not in inside and (i % width, j % width) not in ((0, width - 1), (width - 1, 0)) and i % width != 30 and j % width != 30)
    expect(rim < 1.0, "and the land runs on into the old land at the region's rim: the largest step there is %.3f" % rim)
    again_land, _, _ = area_land(old, prior, fixed, set(fixed), width, rows, 2, options)
    expect(again_land == land, "the same inputs give the same land")
    expect(texel_runs([(1, 2), (2, 2), (4, 2), (1, 1)]) == {"2": [[1, 2], [4, 4]], "1": [[1, 1]]}, "the report's rows of cells")


def check_pits(expect):
    """Pits (bake/pits.py, bake/mountain.py unpit(), gap_open(); 2026-10-22, the user: "rooms are pressed in") on made-up land: a round pit
    where four room cells meet is a closed hollow, a gully running out and a pond are not; a stand ringed by land rising all round it sits
    in a hollow, one on a slope or below a higher neighbour does not; a wall the words raise toward a hollow justifies it; unpit() fills a pocket the relief dug among the rooms to its spill level and keeps a
    gully that drains; the mountains' field over a ring of mountain rooms round a gap cell leaves no closed hollow among them, and digs no
    slot in a cell row between two rows of rooms."""
    from bake import pits
    from bake.mountain import MID, PIT_KEEP, MountainField, unpit
    box = {"west": 0, "east": 9, "south": 0, "north": 9}
    n = 10 * FINE
    xs = (np.arange(n) + 0.5) / FINE - 0.5
    ys = 9.5 - (np.arange(n) + 0.5) / FINE
    X, Y = np.meshgrid(xs, ys)
    land = 40.0 + 0.1 * 16.0 * X                                   # a gentle slope, up eastward
    land -= 6.0 * np.clip(1.0 - np.hypot(X - 3.5, Y - 3.5) * 16.0 / 5.0, 0.0, 1.0)     # a round pit where cells (3..4, 3..4) meet
    r = np.hypot(X - 6.0, Y - 6.0) * 16.0
    land += 6.0 * np.clip((r - 3.0) / 2.0, 0.0, 1.0) * np.clip((14.0 - r) / 3.0, 0.0, 1.0)  # a ring 6 high round room (6, 6)'s stand
    groove = np.abs(Y - 2.0) * 16.0 < 3.0
    land[groove] -= 6.0                                            # a gully along y = 2, out of the box both ways (it drains)
    pond = np.hypot(X - 6.5, Y - 3.5) * 16.0 < 5.0
    land[pond] -= 6.0                                              # a pond where cells (6..7, 3..4) meet
    cells = {(x, y) for x in range(2, 8) for y in range(2, 8)}
    found = pits.hollows(land.astype(np.float32), box, cells, held=pond)
    near = lambda x, y: any(math.hypot(a - x, b - y) < 0.3 for a, b, _d in found)
    expect(near(3.5, 3.5) and not any(abs(b - 2.0) < 0.2 for _a, b, _d in found) and not near(6.5, 3.5),
           "pits: a pit where four room cells meet is a closed hollow, a gully running out and a pond are not: %s"
           % [(round(a, 2), round(b, 2), round(d, 1)) for a, b, d in found])
    # the stands: room (6, 6) ringed; room (3, 6) on the slope (its plane tilting with it: the land rising behind it is asked); room (4, 6)
    # beside a room standing 8 higher east of it (the climb toward it is asked), sunk 3.5 under the land on its other sides
    land2 = land.copy()
    land2 += 8.0 * np.clip((X - 4.0) * 16.0 / 16.0, 0.0, 1.0) * (np.abs(Y - 7.0) < 0.6)
    sink = np.hypot(X - 4.0, Y - 7.0) * 16.0 < 3.0
    plate = lambda x, y, f, tilt=(0.0, 0.0): {"c": [x, y], "f": f, "tilt": list(tilt), "rim": [2.0] * 32}
    at = lambda x, y: float(pits.sample(land2, box, x, y))
    stands = {"ring": plate(6.0, 6.0, at(6.0, 6.0)), "slope": plate(3.0, 6.0, at(3.0, 6.0), (0.1, 0.0)),
              "low": plate(4.0, 7.0, at(4.0, 7.0) - 3.5), "high": plate(5.0, 7.0, at(5.0, 7.0))}
    land2[sink] = stands["low"]["f"]
    ring = pits.ringed(land2.astype(np.float32), box, stands)
    expect([r[0] for r in ring] == ["ring"],
           "pits: the stand ringed by rising land sits in a hollow; one on a slope its plane carries and one below a higher neighbour do "
           "not: %s" % [(r[0], round(r[1], 2)) for r in ring])
    plates = {"r": {"c": [6.0, 7.0]}, "q": {"c": [3.0, 3.0]}, "ring": stands["ring"]}
    rows = pits.judged([(6.0, 6.25, 5.0), (3.5, 3.5, 6.0)], ring, plates, [{"room": "r", "side": "s", "way": "up"}])
    expect([r["justified"] for r in rows] == [True, False, False],
           "pits: a hollow toward a side the words raise is justified, one with no such words and the ringed stand not: %s" % rows)
    rows = pits.judged([(3.5, 3.5, 6.0)], ring, plates, canyon={"q", "ring"})
    expect([r["justified"] for r in rows] == [True, True],
           "pits: a hollow at a canyon member is its bed and a member ringed by its walls is the canyon, both said by its words: %s" % rows)
    # unpit(): a pocket the relief dug, closed by land it left alone, is filled to its spill level (less PIT_KEEP); a gully that drains stays
    flat = np.full((20, 20), 50.0, np.float32)
    low = flat.copy()
    low[8:11, 8:11] -= 20.0                                        # a pocket
    low[15, 2:20] -= np.linspace(1.0, 9.0, 18)                     # a gully falling to the edge
    out, lifted = unpit(flat, low, np.zeros(flat.shape, bool))
    expect(abs(float(out[9, 9]) - (50.0 - PIT_KEEP)) < 1e-3 and np.array_equal(out[15], low[15]) and (out <= flat + 1e-6).all() and lifted == 9,
           "pits: unpit() fills a pocket to its spill (%.2f), keeps a draining gully, never rises over the land (%d lifted)" % (out[9, 9], lifted))
    # the water: a lake with a wandering shore in a closed hollow among rooms is no pit; unpit() and fill() leave its bed and its bank as
    # they are (its shore keeps its wander: no lake shows its rooms' cells)
    from bake.noise import value_noise
    yy, xx = np.mgrid[0:40, 0:40].astype(np.float64)
    shore = 9.0 + 3.0 * (value_noise(xx / 6.0 + 1.3, yy / 6.0 + 4.1) - 0.5) * 2.0
    lake = np.hypot(xx - 20.0, yy - 20.0) < shore
    land_m = np.full((40, 40), 50.0, np.float32)
    dug = np.where(lake, 42.0, 50.0 - 2.0 * np.clip(1.0 - (np.hypot(xx - 20.0, yy - 20.0) - shore) / 3.0, 0.0, 1.0)).astype(np.float32)
    bank_m = _grow(lake, 2)
    kept_m, _n = unpit(land_m, dug, bank_m)
    filled_m, _n2 = unpit(land_m, dug, np.zeros_like(lake))
    # ... and a pond (about two thirds of a cell across, wandering) among the rooms on the fine grid
    pond_f = np.pad(np.hypot(xx - 20.0, yy - 20.0) < shore * 0.3, 20)
    fine_l = np.where(pond_f, 42.0, 50.0).astype(np.float32)
    box_l = {"west": 0, "east": 9, "south": 0, "north": 9}
    plates_l = {"a": {"c": [4.0, 4.0], "f": 50.0, "tilt": [0.0, 0.0], "rim": [3.0] * 32}}
    dry_l = fine_l.copy()
    dry_report = pits.fill(dry_l, box_l, plates_l, [], None, [])
    wet_l = fine_l.copy()
    pits.fill(wet_l, box_l, plates_l, [], pond_f, [])
    expect(np.array_equal(kept_m[bank_m], dug[bank_m]) and float(filled_m[20, 20]) > 45.0 and np.array_equal(wet_l, fine_l)
           and dry_report["filled"] > 0,
           "pits: a lake in a closed hollow is no pit: unpit() keeps its bed and bank (%.1f; filled %.1f were it dry), fill() moves no "
           "point of a pond (dry, it fills it: %s)" % (float(kept_m[20, 20]), float(filled_m[20, 20]), dry_report))
    # lake_reach(): the land beside a room of water that lies under its level is the lake's (never filled), the land over it is not
    from bake.mountain import lake_reach
    low_l = np.full((10 * MID, 10 * MID), 45.0, np.float32)
    low_l[4 * MID:6 * MID, 6 * MID:7 * MID] = 35.0                 # dug beside the room of water (cells 5, 4..5), under its level 40
    reach_l = lake_reach(box, 0, 0, low_l, [((4.5, 4.5, 1.0, 1.0), 40.0)])
    expect(bool(reach_l[int((9.5 - 4.6) * MID), int(5.0 * MID)]) and bool(reach_l[int((9.5 - 4.6) * MID), int(6.6 * MID)])
           and not reach_l[int((9.5 - 4.6) * MID), int(7.6 * MID)] and not reach_l[int((9.5 - 7.0) * MID), int(5.0 * MID)],
           "pits: a hollow beside a lake under its level is the lake's (kept), the land over the level is not")
    # gap_open(): a cell row between two rows of rooms takes no lowering (no straight slot along its middle), the land beyond them does
    from bake.mountain import gap_open, walked_clearance
    rows_ = [((x - 0.5, y - 0.5, 1.0, 1.0), "MOUNTAINS", 40.0) for x in range(1, 9) for y in (3, 5)]
    flat_m = np.full((10 * MID, 10 * MID), 40.0, np.float32)
    _ds, _dw, d_room_, _fall = walked_clearance(box, 0, 0, 10 * MID, 10 * MID, rows_, [], flat_m)
    opened = gap_open(d_room_, np.zeros_like(d_room_))
    gap_row, beyond = int(round((9.5 - 4.0) * MID - 0.5)), int(round((9.5 - 7.5) * MID - 0.5))
    expect(float(opened[gap_row, 2 * MID:8 * MID].max()) < 0.05 and float(opened[beyond, 2 * MID:8 * MID].min()) > 0.95,
           "pits: the relief digs no slot in a cell row between two rows of rooms (open %.2f at most), and digs beyond them (%.2f at least)"
           % (float(opened[gap_row, 2 * MID:8 * MID].max()), float(opened[beyond, 2 * MID:8 * MID].min())))
    # the field over mountain rooms round a gap cell (5, 5), on a dome, their floors 4 over the land (the cliffs fall beside them): no closed
    # hollow among them (without unpit() the gap cell holds one 6 deep)
    T = 2
    yt = 9.5 - (np.arange(10 * T) + 0.5) / T
    xt = (np.arange(10 * T) + 0.5) / T - 0.5
    coarse = (20.0 + 70.0 * np.exp(-((yt[:, None] - 5.0) ** 2 + (xt[None, :] - 5.0) ** 2) / 10.0)).astype(np.float32)
    ring_cells = [(x, y) for x in (4, 5, 6) for y in (4, 5, 6) if (x, y) != (5, 5)]
    rooms = [((x - 0.5, y - 0.5, 1.0, 1.0), "MOUNTAINS", float(coarse[int((9.5 - y) * T), int((x + 0.5) * T)]) + 4.0) for x, y in ring_cells]
    walks = [((x, y), (x + 1, y)) for x, y in ring_cells if (x + 1, y) in ring_cells] + [((x, y), (x, y + 1)) for x, y in ring_cells
                                                                                      if (x, y + 1) in ring_cells]
    field, report = MountainField.build(box, coarse, None, rooms, T, say=lambda *_: None, walks=walks)
    from bake.mountain import _resample
    mid_land = _resample(coarse, MID // T) + field.relief
    holes = pits.hollows(mid_land, box, set(ring_cells) | {(5, 5)}, per_cell=MID)
    expect(not holes and float(field.relief.min()) < -3.0,
           "pits: the mountains' field round a gap cell among mountain rooms digs (least %.1f) but leaves no closed hollow among them: %s "
           "(%s points unpitted)" % (float(field.relief.min()), holes, report.get("points_unpitted")))


def _grow(mask, n):
    """mask grown n points 4 ways (check_pits(): a lake's bank)."""
    out = np.asarray(mask, bool).copy()
    for _ in range(n):
        g = out.copy()
        g[1:, :] |= out[:-1, :]
        g[:-1, :] |= out[1:, :]
        g[:, 1:] |= out[:, :-1]
        g[:, :-1] |= out[:, 1:]
        out = g
    return out


class BakeRules(unittest.TestCase):
    def run_suite(self, suite):
        def expect(condition, message):
            self.assertTrue(condition, message)
        suite(expect)

    def test_rects(self):
        self.run_suite(check_rects)

    def test_layer(self):
        self.run_suite(check_layer)

    def test_fine(self):
        self.run_suite(check_fine)

    def test_surface(self):
        self.run_suite(check_surface)

    def test_story(self):
        self.run_suite(check_story)

    def test_settle(self):
        self.run_suite(check_settle)

    def test_keep_statements(self):
        self.run_suite(check_keep_statements)

    def test_mountain(self):
        self.run_suite(check_mountain)

    def test_doors(self):
        self.run_suite(check_doors)

    def test_pits(self):
        self.run_suite(check_pits)

    def test_ledges(self):
        self.run_suite(check_ledges)


if __name__ == "__main__":
    unittest.main()
