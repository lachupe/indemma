"""FEAT.223 J3: release stage 1 (--lean-land) leaves out the paint and the side pieces after the planes; stage 2 and every other bake keep them
and the release still stops on their checks. Stage 1 still writes sides.json (fine_field_stage), stage 2 composes its own."""
import os
import subprocess
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "bake"))
import recipe  # noqa: E402
import world_bake  # noqa: E402

MAP = "/nowhere/map.xml"


def context(lean, finished=None):
    args = world_bake.argument_parser().parse_args(["--map", MAP, "--out", "/nowhere/out", "--edges", "/nowhere/edges.json.gz", "--people", "/nowhere/people.json",
                                                      "--front-stairs", "/nowhere/front_stairs.json", "--readings", "/nowhere/reading_facts.json", "--planes-faces", "off",
                                                      "--pandora-match", "/nowhere/pandora_match.json", "--facts", "/nowhere/terrain_facts.json", "--relief", "/nowhere/relief.json"]
                                                   + (["--lean-land"] if lean else []))
    return SimpleNamespace(args=args, planes_dump="/dump", fine_extra={"surface": True}, rooms={}, spaces={}, solve={}, finished=finished)


class AfterPlanes(unittest.TestCase):
    def run_stage(self, lean, side=None, finished=None):
        with mock.patch.object(world_bake.os.path, "exists", return_value=True), \
                mock.patch.object(world_bake, "paint_after_planes") as paint, \
                mock.patch.object(world_bake, "vertical_ways_after_planes"), mock.patch.object(world_bake, "ways_export"), \
                mock.patch.object(world_bake.side_pieces, "after_planes", side or mock.Mock()) as sides, \
                mock.patch.object(world_bake.cave_shell, "in_bake"), \
                mock.patch("bake.surface.cover_stage.run") as cover, \
                mock.patch.object(world_bake, "log"), \
                mock.patch("bake.planes.sites.write"), \
                mock.patch("bake.cave_shell.rooms.floor_rooms"), mock.patch("bake.rooms.room_floors.write"), \
                mock.patch("bake.cave_shell.shell_members.put_step"), mock.patch("bake.play_zones.write"):
            try:
                world_bake.planes_stage(context(lean, finished))
            finally:
                pass
        self.cover = cover
        return paint, sides

    def test_lean_land_skips_both(self):
        paint, sides = self.run_stage(True)
        paint.assert_not_called()
        sides.assert_not_called()
        self.cover.assert_not_called()

    def test_stage_two_and_every_other_bake_run_both(self):
        paint, sides = self.run_stage(False)
        paint.assert_called_once()
        sides.assert_called_once()
        self.cover.assert_called_once()

    def test_the_side_stage_answers_in_the_storys_receipt_book(self):
        book = {}
        with mock.patch.object(world_bake.hand_receipts, "write") as write:
            paint, sides = self.run_stage(False, finished={"receipts": book})
        self.assertIs(sides.call_args.args[4], book)          # FIX.832 slice c: the one book, passed in, no second record
        write.assert_called_once_with("/nowhere/out", book)
        with mock.patch.object(world_bake.hand_receipts, "write") as write:
            self.run_stage(True, finished={"receipts": book})
        write.assert_not_called()                             # lean stage 1: the story's write stands, the side stage did not run

    def test_stage_two_stops_the_release_on_the_side_checks(self):
        failing = mock.Mock(side_effect=SystemExit("side pieces: 1 rule failures (T0/T1/T3/T7/T8/T9), 0 in frames"))
        with self.assertRaises(SystemExit):
            self.run_stage(False, failing)
        with mock.patch.object(world_bake.os.path, "exists", return_value=True), mock.patch.object(world_bake, "paint_after_planes"), mock.patch.object(world_bake, "vertical_ways_after_planes"), mock.patch.object(world_bake, "ways_export"), \
                mock.patch.object(world_bake, "log"), mock.patch.object(world_bake.side_pieces, "extras", side_effect=SystemExit("T7")), \
                mock.patch("bake.surface.cover_stage.run"), mock.patch.object(world_bake.cave_shell, "in_bake"), \
                mock.patch("bake.planes.sites.write"), mock.patch("bake.play_zones.write"), mock.patch("bake.cave_shell.rooms.floor_rooms"), mock.patch("bake.rooms.room_floors.write"), \
                mock.patch("bake.cave_shell.shell_members.put_step"):
            with self.assertRaises(SystemExit):
                world_bake.planes_stage(context(False))


class Recipe(unittest.TestCase):
    def test_only_stage_one_is_lean(self):
        common = dict(arda="/a", settle="/s", census="/c", edges="/e", front_stairs="/f", people="/p", keep="/k", pandora_match="/m", facts="/t", relief="/l")
        self.assertIn("--lean-land", recipe.command("release-land", MAP, "/o", readings="/r", **common))
        for tier in ("release-world", "baseline-full", "quick"):
            self.assertNotIn("--lean-land", recipe.command(tier, MAP, "/o", snapshot_run="/r", workers=1, dump="/d", readings="/r", **common))

    def test_release_sh_passes_it_to_stage_one_only(self):
        done = subprocess.run(["bash", os.path.join(ROOT, "bake/release.sh"), "--dry-run", "--no-found", "--no-push", "--map=" + MAP],
                              cwd=ROOT, capture_output=True, text=True, check=True)
        runs = {}
        tag = None
        for line in done.stdout.splitlines():
            if line.startswith("["):
                tag = line[1:line.index("]")]
            elif line.startswith("    nice -n") and "world_bake.py" in line:
                runs[tag] = line.split()
        self.assertIn("--lean-land", runs["5"])
        self.assertNotIn("--lean-land", runs["7"])


class StageTwoReplay(unittest.TestCase):
    def test_a_dry_run_with_nothing_kept_replays_no_tile(self):
        """A dry run keeps no release, so stage 2 has no touched file and solves every tile (the replay itself is test_bake_touched's)."""
        done = subprocess.run(["bash", os.path.join(ROOT, "bake/release.sh"), "--dry-run", "--no-found", "--no-push", "--map=" + MAP],
                              cwd=ROOT, capture_output=True, text=True, check=True)
        self.assertNotIn("touched2.json", done.stdout)        # (nothing kept: stage 2 solves every tile)


if __name__ == "__main__":
    unittest.main()
