import unittest
import numpy as np

from bake.side_pieces import frame_land as fl
from bake.side_pieces import shell_rock


def make_row(west, south, storey=0, floor=0.0, sky="underground", terrain="CAVERN"):
    return [float(west), float(south), 1.0, 1.0, int(storey), float(floor), 1.0, "kkkk", sky, terrain, "", ""]


class CornerTieShellRock(unittest.TestCase):
    def test_nearer_gives_diagonal_tie_to_shell_and_keeps_other_side(self):
        rects = {"shell": (0.0, 0.0, 1.0, 1.0), "kept": (1.0, 1.0, 2.0, 2.0)}
        px, py = fl.point_axes(0, 1, 2, 2)
        got = shell_rock.nearer(rects, ["shell"], ["kept"], px, py)
        for k in range(fl.PER):
            offset = (k + 0.5) / fl.PER
            ix_nw = int(np.argmin(np.abs(px - (1.0 - offset))))
            iy_nw = int(np.argmin(np.abs(py - (1.0 + offset))))
            self.assertTrue(got[iy_nw, ix_nw], f"NW diagonal tie at offset {offset} went to kept")
            ix_se = int(np.argmin(np.abs(px - (1.0 + offset))))
            iy_se = int(np.argmin(np.abs(py - (1.0 - offset))))
            self.assertTrue(got[iy_se, ix_se], f"SE diagonal tie at offset {offset} went to kept")
        in_kept = np.ix_((py >= 1.0) & (py <= 2.0), (px >= 1.0) & (px <= 2.0))
        self.assertFalse(got[in_kept].any(), "kept room interior went to shell")
        ix_k = int(np.argmin(np.abs(px - (1.0 - 0.5 / fl.PER))))
        iy_k = int(np.argmin(np.abs(py - (1.0 + 1.5 / fl.PER))))
        self.assertFalse(got[iy_k, ix_k], "point strictly nearer kept went to shell")

    def test_shell_plane_corner_touching_keeps_full_band_along_shell_sides(self):
        rows = {
            "shell": make_row(0, 0, storey=0, sky="underground", terrain="INDOORS"),
            "kept": make_row(1, 1, storey=0, sky="underground", terrain="CAVERN"),
        }
        plane = fl.shell_plane(rows, {"shell"})
        px, py = fl.point_axes(plane.west, plane.north, plane.wide, plane.deep)
        sx0, sy0, sx1, sy1 = shell_rock.lattice_rect(rows["shell"])
        kx0, ky0, kx1, ky1 = shell_rock.lattice_rect(rows["kept"])
        step = 0.5 / fl.PER
        north_band = np.ix_(np.abs(py - (sy1 + step)) < 1e-6, (px >= sx0) & (px <= sx1))
        east_band = np.ix_((py >= sy0) & (py <= sy1), np.abs(px - (sx1 + step)) < 1e-6)
        self.assertTrue(plane.planes[0][north_band].all(), "shell closed north side lost its corner tie cell")
        self.assertTrue(plane.planes[0][east_band].all(), "shell closed east side lost its corner tie cell")
        in_kept = np.ix_((py >= ky0) & (py <= ky1), (px >= kx0) & (px <= kx1))
        self.assertFalse(plane.planes[0][in_kept].any(), "kept room interior went to shell")

    def test_frame_land_corner_tie_marks_shell_band_and_preserves_kept_room(self):
        rows = {
            "shell": make_row(0, 0, storey=0, sky="underground", terrain="CAVERN"),
            "kept": make_row(1, 1, storey=0, sky="open", terrain="FIELD"),
            "upper": make_row(1, 1, storey=1, floor=fl.LEVEL_HEIGHT, sky="open", terrain="FIELD"),
        }
        land = fl.make(rows, shelled={"shell"})
        self.assertIsNotNone(land)
        px, py = fl.point_axes(land.west, land.north, land.wide, land.deep)
        sx0, sy0, sx1, sy1 = shell_rock.lattice_rect(rows["shell"])
        kx0, ky0, kx1, ky1 = shell_rock.lattice_rect(rows["kept"])
        step = 0.5 / fl.PER
        ix = int(np.argmin(np.abs(px - (sx1 - step))))
        iy = int(np.argmin(np.abs(py - (sy1 + step))))
        self.assertEqual(int(land.kind[iy, ix]), fl.SHELL, "corner tie beside shell closed side was not SHELL in land")
        in_kept = np.ix_((py >= ky0) & (py <= ky1), (px >= kx0) & (px <= kx1))
        self.assertTrue(np.all(land.kind[in_kept] == fl.ROOM), "kept room floor was overwritten by shell")

    def test_beside_other_rooms_the_shell_owns_only_what_it_draws(self):
        for sky in ("open", "underground"):
            rows = {
                "shell": make_row(0, 0),
                "far": make_row(12, 0, sky=sky),
            }
            plane = fl.shell_plane(rows, {"shell"})
            px, py = fl.point_axes(plane.west, plane.north, plane.wide, plane.deep)
            x0, y0, x1, y1 = shell_rock.lattice_rect(rows["shell"])
            apart = shell_rock.distance({"shell": (x0, y0, x1, y1)}, ["shell"], px, py)
            own = plane.planes[0]
            self.assertTrue(own[apart <= shell_rock.DRAWN_REACH].all(), "the rock the shell draws is not its own")
            self.assertFalse(bool(own[apart > shell_rock.DRAWN_REACH].any()), "rock neither the shell nor the surround draws: " + sky)

    def test_alone_underground_the_shell_owns_the_whole_window(self):
        rows = {"one": make_row(0, 0), "two": make_row(12, 0)}
        plane = fl.shell_plane(rows, {"one", "two"})
        self.assertTrue(bool(plane.planes[0].all()))


if __name__ == "__main__":
    unittest.main()
