"""A crest laid in a planes tile (FEAT.227 Ridges B, bake/planes/crest_planes.py crest_step(); Fable R4, R6, R7): on made-up land round a
line of crest rooms, the crest never raises the land, its strip along the line stands at the members' floors (a walk along it walkable,
as wide as the path), a side its words say falls is a face at the asked angle down to the lower land, a side whose land is not lower is
no face, a pass top's crossing never narrows the road, and where a crest and a canyon both hold a point the lower wins."""
import math
import os
import sys
import types
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import abrupt_face, canyon_planes, crest_planes
from bake.land import face_line  # noqa: E402
from bake.shared.grid import FINE, UNIT, east_cells, north_cells  # noqa: E402

BOX = {'west': 0, 'north': 6}
N = 7 * FINE


def ctx_for(crests=(), saddles=(), west_low=True, floor=50.0, fall=0.6, below=None):
    """A window of 7 x 7 cells: three crest rooms at x 3, y 2..4 (floor `floor`), the land a ridge falling 1 unit a unit to the east
    and (west_low) to the west, else rising to the west."""
    ex = east_cells(BOX, np.arange(N))
    ny = north_cells(BOX, np.arange(N))
    px, py = np.meshgrid(ex, ny)
    off = (px - 3.0) * 16.0
    land = floor - np.where(off > 0, off * fall, (-off * fall if west_low else off * fall))
    ctx = types.SimpleNamespace()
    ctx.H = ctx.W = N
    ctx.box, ctx.i0, ctx.i1, ctx.j0, ctx.j1 = BOX, 0, N, 0, N
    ctx.cellx = np.rint(px).astype(int)
    ctx.celly = np.rint(py).astype(int)
    ctx.B = land
    ids = ['1', '2', '3']
    ctx.rooms = {i: {'cx': 3.0, 'cy': 2.0 + k, 'rect': (2.5, 1.5 + k, 1.0, 1.0)} for k, i in enumerate(ids)}
    ctx.planes = {i: (floor, 0.0, 0.0) for i in ids}
    if below is not None:           # (a room across to the east, its floor the rim the face falls to)
        ctx.rooms['4'] = {'cx': 4.0, 'cy': 3.0, 'rect': (3.5, 2.5, 1.0, 1.0)}
        ctx.planes['4'] = (below, 0.0, 0.0)
    ctx.owner = np.full((N, N), -1)
    ctx.core_all = np.zeros((N, N), bool)
    ctx.core_room = {}
    ctx.is_bridge = np.zeros((N, N), bool)
    ctx.C = types.SimpleNamespace(plate_index={})
    ctx.pc = types.SimpleNamespace(crests=list(crests), saddles=list(saddles), canyons=[])
    return ctx, px, py


def crest(angle=84.0, sides=None, half=0.0):
    sides = sides or {'e': 'face', 'w': 'face', 'n': 'along', 's': 'along'}
    return {'line': ['1', '2', '3'], 'rooms': {i: {'half': half, 'angle': angle, 'sides': dict(sides)} for i in ('1', '2', '3')}}


class Crest(unittest.TestCase):
    def test_never_raises_the_land_off_the_path(self):
        for west_low in (True, False):
            ctx, _px, _py = ctx_for([crest()], west_low=west_low)
            crest_planes.crest_step(ctx)
            held = (ctx.crest_part > abrupt_face.FREE) & (ctx.crest_part != abrupt_face.BED)
            self.assertTrue(held.any())
            self.assertTrue((ctx.crest_v[held] <= ctx.B[held] + 1e-9).all())

    def test_the_strip_is_the_walk_at_the_floor(self):
        ctx, px, py = ctx_for([crest()])
        crest_planes.crest_step(ctx)
        strip = (np.abs(px - 3.0) * 16.0 <= crest_planes.TUBE_HALF) & (py >= 2.0) & (py <= 4.0)
        self.assertTrue((ctx.crest_part[strip] == abrupt_face.BED).all())
        self.assertTrue(np.allclose(ctx.crest_v[strip], 50.0))      # (no cross slope on the path: walkable as wide as it is)

    def test_a_falling_side_is_a_face_at_its_angle_ending_off_the_cell_line(self):
        """A face falls at its words' angle where the cell holds it; one that would run past the side line (a gentle face, a wide strip)
        steepens to end SIDE_FOOT_IN short of it: the points nearer the side line than that are at the rim, nothing on the cell line."""
        for angle in (84.0, 74.0, 52.0):
            ctx, px, py = ctx_for([crest(angle)], below=20.0)
            crest_planes.crest_step(ctx)
            rows = (py > 2.5) & (py < 3.5)
            wall = (ctx.crest_part == abrupt_face.WALL) & rows
            self.assertTrue(wall.any(), angle)
            o = np.abs(px[wall] - 3.0) * 16.0 - crest_planes.TUBE_HALF
            got = np.degrees(np.arctan((50.0 - ctx.crest_v[wall]) / o))
            fits = crest_planes.TUBE_HALF + 30.0 / math.tan(math.radians(angle)) <= 8.0 - crest_planes.SIDE_FOOT_IN
            self.assertTrue((got > angle - 10.0).all() and (not fits or (np.abs(got - angle) < 10.0).all()), (angle, got))
            near = rows & (px > 3.0 + (8.0 - crest_planes.SIDE_FOOT_IN) / 16.0) & (px < 3.5)
            self.assertTrue(np.allclose(ctx.crest_v[near], 20.0), (angle, ctx.crest_v[near]))

    def test_a_cliff_the_room_across_names_drops_near_the_side_line_never_on_it(self):
        """The room across the east face says a cliff rears up to its west: the face's foot stands on the side's natural face line
        folded into the crest's cell (never farther in than the knife's own face, never on the cell line: the point just inside the side
        line stays at the rim, nothing natural on a cell line). The west face keeps the knife's shape either way."""
        got = {}
        at_least = lambda px, py, letter: np.full(np.shape(px), crest_planes.SIDE_FOOT_IN)      # (the foot line at its nearest: cliff_foot() below)
        for said in ({'w': 84.0}, {}):
            ctx, px, py = ctx_for([crest(angle=84.0)], below=40.0)
            ctx.words = {'4': (said, [], None, [], {})}
            with mock.patch.object(crest_planes, 'cliff_foot', at_least):
                crest_planes.crest_step(ctx)
            cell = (py > 2.5) & (py < 3.5)
            face = cell & (px > 3.0) & (px < 3.5) & (ctx.crest_v > 40.5) & (ctx.crest_part >= abrupt_face.BED)
            last = cell & (px < 3.5) & (px > 3.5 - 1.0 / FINE)            # the points just inside the side line
            got[bool(said)] = (face, ctx.crest_v[last], ctx.crest_part[cell & (px < 3.0)], ctx.crest_report['cliff_sides'])
        cliff, knife = got[True], got[False]
        self.assertTrue((knife[0] <= cliff[0]).all() and cliff[0].sum() > knife[0].sum(), "the cliff's face reaches nearer the side")
        self.assertTrue(np.allclose(cliff[1], 40.0), "the point just inside the side line stays at the rim: no face on the cell line")
        self.assertTrue((cliff[2] == knife[2]).all())
        self.assertEqual((cliff[3], knife[3]), (1, 0))

    def test_a_wide_strip_over_a_named_cliff_ends_at_the_foot_line(self):
        """A wide strip (half 4: its bed 7 units out) whose room across names a cliff: the strip narrows back to the cliff's foot
        line, the points nearer the side line than SIDE_FOOT_IN stand at the rim, nothing natural on the cell line."""
        for said in ({'w': 84.0}, {}):
            ctx, px, py = ctx_for([crest(half=4.0)], below=20.0)
            ctx.words = {'4': (said, [], None, [], {})}
            crest_planes.crest_step(ctx)
            near = (py > 2.5) & (py < 3.5) & (px > 3.0 + (8.0 - crest_planes.SIDE_FOOT_IN) / 16.0) & (px < 3.5)
            self.assertTrue(near.any())
            laid = ctx.crest_part[near] > abrupt_face.FREE          # (past the lip the crest lays nothing: the tile's land)
            self.assertTrue(np.allclose(ctx.crest_v[near][laid], 20.0) and not (ctx.crest_part[near] == abrupt_face.BED).any(),
                            (said, ctx.crest_part[near], ctx.crest_v[near]))
            tube = (py > 2.5) & (py < 3.5) & (np.abs(px - 3.0) * 16.0 <= crest_planes.TUBE_HALF)
            self.assertTrue((ctx.crest_part[tube] == abrupt_face.BED).all(), "the walk's tube stays the strip")

    def test_a_cliff_foot_wanders_off_the_cell_line(self):
        """Along a long side the cliff's foot follows the natural face line folded into the cell: never within SIDE_FOOT_IN of the side
        line, at most the line's two bays in, and it wanders (no straight face along the cell line)."""
        ys = np.arange(0.0, 20.0, 1.0 / FINE)
        for letter in ('e', 'n'):
            px, py = (np.full_like(ys, 3.0), ys) if letter == 'e' else (ys, np.full_like(ys, 3.0))
            foot = crest_planes.cliff_foot(px, py, letter)
            self.assertGreaterEqual(float(foot.min()), crest_planes.SIDE_FOOT_IN - 1e-9)
            self.assertLessEqual(float(foot.max()), crest_planes.SIDE_FOOT_IN + 2.0 * crest_planes.SIDE_SHARE * face_line.WANDER + 1e-9)
            self.assertGreater(float(foot.max() - foot.min()), face_line.WANDER)

    def test_a_gentle_side_keeps_the_strip_to_the_walk_and_lays_no_face(self):
        """A side whose words say a gentle slope (land_crest `gentle`): no face there, and a wide strip keeps to the walk's tube on it,
        so the land falls off the crest over the rest of the cell (no step on the side line)."""
        sides = {'e': 'gentle', 'w': 'face', 'n': 'along', 's': 'along'}
        ctx, px, py = ctx_for([crest(sides=sides, half=4.0)], below=20.0)
        crest_planes.crest_step(ctx)
        rows = (py > 2.5) & (py < 3.5)
        east = rows & (px > 3.0)
        self.assertFalse((ctx.crest_part[east] == abrupt_face.WALL).any())
        off = (px - 3.0) * 16.0
        self.assertFalse((ctx.crest_part[east & (off > crest_planes.TUBE_HALF + 0.5)] == abrupt_face.BED).any())

    def test_nothing_is_laid_inside_another_rooms_drawn_rectangle(self):
        """Route A (2026-11-29): a member squeezed into half its cell beside another narrow room drawn in the same cell lays its faces on
        its own rectangle and the free land only: the other room's rectangle keeps its land (the Crack valley trial's knife faces dug
        22-31 units beside the strips' floors)."""
        ctx, px, py = ctx_for([crest()], below=20.0)
        ctx.rooms['2'] = {'cx': 2.75, 'cy': 3.0, 'rect': (2.5, 2.5, 0.5, 1.0)}
        ctx.rooms['5'] = {'cx': 3.25, 'cy': 3.0, 'rect': (3.0, 2.5, 0.5, 1.0)}
        ctx.planes['5'] = (49.0, 0.0, 0.0)
        crest_planes.crest_step(ctx)
        other = (px >= 3.0) & (px < 3.5) & (py >= 2.5) & (py < 3.5)
        self.assertTrue(other.any())
        self.assertTrue((ctx.crest_part[other] == abrupt_face.FREE).all())
        self.assertTrue((ctx.crest_part[(px < 3.0) & (py >= 2.5) & (py < 3.5)] > abrupt_face.FREE).any())   # (its own side still laid)

    def test_no_face_down_to_a_room_of_water(self):
        """The room across a face is water (a river): water bounds itself, no face down to its floor (its bed under the sheet)."""
        for klass, walled in (('water', False), ('natural', True)):
            ctx, px, py = ctx_for([crest()], below=20.0)
            ctx.klass = {'4': klass}
            crest_planes.crest_step(ctx)
            east = (py > 2.5) & (py < 3.5) & (px > 3.0)
            self.assertEqual(bool((ctx.crest_part[east] == abrupt_face.WALL).any()), walled, klass)

    def test_a_side_not_lower_is_no_face(self):
        ctx, px, _py = ctx_for([crest()], west_low=False)
        crest_planes.crest_step(ctx)
        west = px < 3.0 - 0.3
        self.assertFalse(((ctx.crest_part == abrupt_face.WALL) & west).any())

    def test_a_pass_top_never_narrows_the_road(self):
        ctx, _px, _py = ctx_for(saddles=[{'crossing': '2', 'top': '2', 'up': ['e'], 'seat': 'shelf'}])
        ctx.C.plate_index = {'2': 5}
        ctx.owner[(ctx.cellx == 3) & (ctx.celly == 3)] = 5
        before = ctx.owner.copy()
        crest_planes.crest_step(ctx)
        self.assertTrue((ctx.owner == before).all())
        self.assertEqual(ctx.crest_report['saddles'], 1)

    def test_no_held_point_lies_on_a_footprints_cell(self):
        laid = {}
        for name, foot in (('none', set()), ('east', {(4, 3)})):
            ctx, _px, _py = ctx_for(saddles=[{'crossing': '2', 'top': '2', 'up': ['e'], 'seat': 'shelf'}])
            ctx.pc.footprint_cells = foot
            crest_planes.crest_step(ctx)
            on = ctx.crest_part > abrupt_face.FREE
            east = (ctx.cellx == 4) & (ctx.celly == 3)
            laid[name] = (bool((on & east).any()), on & ~east)
        self.assertEqual((laid['none'][0], laid['east'][0]), (True, False))
        self.assertTrue(np.array_equal(laid['none'][1], laid['east'][1]), "the rest of the pass top as before")

    def test_a_pass_top_up_on_every_side_keeps_one_ridge(self):
        """A pass top whose words put the land up on all four sides lays its stubs on one axis only (the ridge whose land rises most;
        here the ridge runs north-south): the other axis stays the road's way down, so the stand is never ringed by held land."""
        held = {}
        for up in (['e', 'n', 's', 'w'], ['e', 'w']):
            ctx, px, py = ctx_for(saddles=[{'crossing': '2', 'top': '2', 'up': list(up), 'seat': 'shelf'}])
            crest_planes.crest_step(ctx)
            on = ctx.crest_part > abrupt_face.FREE
            held[len(up)] = (on & (np.abs(py - 3.0) < 0.2) & (np.abs(px - 3.0) * 16.0 > crest_planes.TUBE_HALF + 2.0)).any(), \
                (on & (np.abs(px - 3.0) < 0.2) & (np.abs(py - 3.0) * 16.0 > crest_planes.TUBE_HALF + 2.0)).any()
        self.assertEqual(held[4], (False, True), "all four up: the north-south ridge only")
        self.assertEqual(held[2], (True, False), "east and west up: their stubs as said")
        self.assertEqual(crest_planes.one_ridge(None, ['n', 'e'], 0.0, 0.0, 0.0), ['n', 'e'])

    def test_a_walk_along_a_crest_is_one_body(self):
        ctx, _px, _py = ctx_for([crest()], saddles=[{'crossing': '9', 'top': '9', 'up': []}])
        got = crest_planes.bodies(ctx.pc)
        self.assertEqual(got['1'], got['3'])
        self.assertNotEqual(got['1'], got['9'])


class Owners(unittest.TestCase):
    def test_where_a_crest_and_a_canyon_both_hold_the_lower_wins(self):
        ctx, _px, _py = ctx_for()
        part = np.zeros((N, N), np.int8)
        value = np.zeros((N, N))
        part[0, 0], value[0, 0] = abrupt_face.WALL, 30.0
        part[0, 1], value[0, 1] = abrupt_face.WALL, 10.0
        jj, ii = np.array([0, 0]), np.array([0, 1])
        canyon_planes._take(ctx, jj, ii, np.array([20.0, 20.0]), np.array([abrupt_face.BED] * 2, np.int8), np.zeros(2, bool), {},
                            part, value, np.zeros((N, N), bool))
        self.assertEqual((value[0, 0], value[0, 1]), (20.0, 10.0))


if __name__ == '__main__':
    unittest.main()
