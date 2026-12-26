"""The load test tour's table (tools/perf_tour.py, PERF.1): a run's TOUR lines become one row a leg and its total, and
compare applies the rule decided by Fable (2026-11-21): a deciding number counts beyond max(2 x noise, 5 %) with the legs
agreeing in sign, a rerun between 1x and 2x noise, no matter under 1x.

    python3 -m unittest tests.test_perf_tour
"""
import contextlib
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from types import SimpleNamespace

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import perf_tour  # noqa: E402
import perf_tour_shaders  # noqa: E402

COUNTED = "draw=0 draw_long=0 draw_ms=0 surface=0 surface_long=0 surface_ms=0 canvas=0 running=1 unheld=0"


def run_text(label: str, stay: list[float], warm: str = COUNTED) -> str:
    lines = ["STAMP %s start temp_c=50 cpu_mhz=2000 ac=on load=1.0" % label]
    for index, value in enumerate(stay):
        lines.append("TOUR %s leg=leg%d start=1 rooms=20 walk_fps=30 stay_median=%.1f gpu_ms=10 owners=draw:100" % (label, index, value))
    lines.append("TOUR %s leg=total start=- rooms=100 walk_fps=30 stay_median=%.1f gpu_ms=10 owners=draw:500" % (label, sum(stay) / len(stay)))
    lines.append("STAMP %s end temp_c=60 cpu_mhz=2000 ac=on load=1.0" % label)
    if warm:
        lines.append("TOUR_WARM %s %s" % (label, warm))
    return "\n".join(lines) + "\n"


PROOF_WARM = "draw=0 draw_long=0 draw_ms=0 surface=0 surface_long=0 surface_ms=0 canvas=0 running=1 unheld=0 rise_before=0 proof_held=249 proof_reached=240"
PROOF_LEGS = ("PROOF_LEG run leg=p_kizdin start=1 kinds=spawn,city reached_new=120 reached=120/249\n"
              "PROOF_LEG run leg=p_lava start=96690 kinds=lava reached_new=3 reached=123/249\n")
PROOF_LEFT = "PROOF_UNREACHED run shader=hover_rim.gdshader kind=a\nPROOF_UNREACHED run shader=hover_rim.gdshader kind=b\n"
SURFACE_RISE = ("SURFACE_RISE run place=p_lava:96690 cause=added frame=9 after_look=0 look_ms=1.0 frame_ms=80.0 mesh=0 pipelines=2 long=1 "
                "new=3 late_kinds=0 added_kinds=1 res://src/runtime/world/shaders/lava.gdshader#0#4#0 by lava_pool.gd\n")
DRAW_RISE = "DRAW_RISE run place=p_views:117089 frame=9 after_look=1 look_ms=1.0 frame_ms=60.0 mesh=0 pipelines=1 new=0 no kind the warm-up lacks\n"
TOTAL = "TOUR run leg=total start=-\n"


class PerfTourProof(unittest.TestCase):
    def prove(self, body: str, warm: str = PROOF_WARM, mode: str = "gpu", legs: str = PROOF_LEGS,
              asked: tuple[str, ...] = ("p_kizdin", "p_lava"), total: bool = True) -> tuple[int, str, str]:
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "tour.txt")
            tour = os.path.join(folder, "tour.json")
            with open(tour, "w") as file:
                json.dump({"legs": [{"name": "road", "start": "1"}] + [{"name": name, "start": "1", "proof": True} for name in asked]}, file)
            with open(path, "w") as file:
                file.write("RISES_START run ended=1\n" + (TOTAL if total else "") + legs + PROOF_LEFT + body + "TOUR_WARM run %s\n" % warm)
            out, err = io.StringIO(), io.StringIO()
            with redirect_stdout(out), contextlib.redirect_stderr(err):
                code = perf_tour.proof(SimpleNamespace(run=path, mode=mode, method="forward_plus", tour=tour))
            return code, out.getvalue(), err.getvalue()

    def test_a_tour_with_no_held_kind_is_red(self) -> None:
        code, out, err = self.prove("", PROOF_WARM.replace("proof_held=249", "proof_held=0").replace("proof_reached=240", "proof_reached=0"))
        self.assertEqual(code, 1)
        self.assertIn("no held kind was counted", err)
        self.assertNotIn("green", out)

    def test_the_last_line_says_how_many_held_kinds_were_seen(self) -> None:
        code, out, _ = self.prove("")
        self.assertEqual(code, 0)
        self.assertIn("green for 240 of 249 held kinds", out)

    def test_a_leg_that_never_left_its_start_is_red_and_a_note_is_shown(self) -> None:
        legs = PROOF_LEGS.replace("reached_new=120", "steps=5 rooms=1 reached_new=120", 1)
        code, out, err = self.prove("TOUR_NOTE run leg=p_lava not_quiet=after_walk\n", legs=legs)
        self.assertEqual(code, 1)
        self.assertIn("leg p_kizdin never left its start room", err)
        self.assertIn("note: leg=p_lava not_quiet=after_walk", out)

    def test_a_run_without_its_total_line_is_red(self) -> None:
        code, _, err = self.prove("", total=False)
        self.assertEqual(code, 1)
        self.assertIn("ended before its total line", err)

    def test_a_draw_compile_between_start_and_first_leg_is_red_with_its_label(self) -> None:
        between = DRAW_RISE.replace("p_views:117089", "between_start_and_first_leg:117089")
        code, out, err = self.prove(between, PROOF_WARM.replace("draw=0", "draw=1"))
        self.assertEqual(code, 1)
        self.assertIn("place=between start and first leg:117089", out)
        self.assertIn("compiled between the start and the first leg", err)

    def test_a_quiet_tour_is_green_and_names_what_it_did_not_draw(self) -> None:
        code, out, err = self.prove("")
        self.assertEqual((code, err), (0, ""))
        self.assertIn("240 of 249", out)
        self.assertIn("not seen hover_rim.gdshader: 2", out)
        self.assertIn("leg p_lava", out)

    def test_a_surface_compile_is_red_and_listed_with_place_kind_and_cause(self) -> None:
        code, out, err = self.prove(SURFACE_RISE, PROOF_WARM.replace("surface=0", "surface=2"))
        self.assertEqual(code, 1)
        self.assertIn("place=p_lava:96690 kind=lava.gdshader by lava_pool.gd cause=added", out)
        self.assertIn("SURFACE pipelines compiled in play: 2", err)

    def test_a_draw_compile_is_red_and_listed(self) -> None:
        code, out, err = self.prove(DRAW_RISE, PROOF_WARM.replace("draw=0", "draw=1"))
        self.assertEqual(code, 1)
        self.assertIn("compile DRAW place=p_views:117089", out)
        self.assertIn("cause=draw", out)
        self.assertIn("DRAW pipelines compiled in play: 1", err)

    def test_a_short_surface_frame_is_red_too(self) -> None:
        code, _, err = self.prove("", PROOF_WARM.replace("surface=0", "surface=1"))
        self.assertEqual(code, 1)
        self.assertIn("SURFACE", err)

    def test_what_the_proof_cannot_measure_is_red(self) -> None:
        self.assertEqual(self.prove("", mode="headless")[0], 1)
        self.assertEqual(self.prove("", PROOF_WARM.replace("running=1", "running=0"))[0], 1)
        self.assertEqual(self.prove("", legs="")[0], 1)
        self.assertEqual(self.prove("", PROOF_WARM.replace("unheld=0", "unheld=1"))[0], 1)
        self.assertEqual(self.prove("", PROOF_WARM.replace("rise_before=0", "rise_before=3"))[0], 1)

    def test_a_tour_that_finished_fewer_legs_than_asked_is_red_and_names_them(self) -> None:
        code, _, err = self.prove("", asked=("p_kizdin", "p_lava", "p_bridge", "p_mine"))
        self.assertEqual(code, 1)
        self.assertIn("2 of 4 proof legs finished; missing: p_bridge, p_mine", err)

    def test_a_leg_the_tour_does_not_ask_for_is_red(self) -> None:
        code, _, err = self.prove("", asked=("p_kizdin",))
        self.assertEqual(code, 1)
        self.assertIn("p_lava", err)

    def test_a_failed_leg_is_red_with_its_name_and_reason(self) -> None:
        code, _, err = self.prove("PROOF_FAIL run leg=p_lava reason=never_arrived:_the_body_is_in_5,_not_1\n")
        self.assertEqual(code, 1)
        self.assertIn("leg failed: leg=p_lava reason=never_arrived", err)

    def test_no_room_and_no_way_are_red(self) -> None:
        self.assertEqual(self.prove("TOUR run leg=p_lava: no room 99\n")[0], 1)
        self.assertEqual(self.prove("TOUR run leg=p_lava: no way from 1 to 2\n")[0], 1)

    def test_a_refused_or_untaken_state_is_red(self) -> None:
        code, _, err = self.prove("TOUR_STATE run leg=p_lava refused #hour_99: no_hour\n")
        self.assertEqual(code, 1)
        self.assertIn("state not applied", err)
        self.assertEqual(self.prove("TOUR_STATE run leg=p_lava did_not_take #cam_first: the_camera_is_high\n")[0], 1)

    def test_a_script_error_in_the_log_is_red(self) -> None:
        code, _, err = self.prove("SCRIPT ERROR: Invalid call. Nonexistent function 'x' in base 'Nil'.\n")
        self.assertEqual(code, 1)
        self.assertIn("script error", err)

    def test_the_classes_it_cannot_prove_are_named(self) -> None:
        out = self.prove("")[1]
        for word in ("fx_beam", "cast_ring", "body_shell", "hover_rim", "3D previews", "stand_in",
                     "canvas", "figure and equipment", "secret ways", "moons and stars"):
            self.assertIn(word, out)
        for word in ("corpses", "open doors"):
            self.assertNotIn(word, out)

    def test_the_result_says_only_what_it_proves(self) -> None:
        out = self.prove("")[1]
        self.assertIn("visible, with something to draw, in the camera's view", out)
        self.assertIn("not observed", out)

    def test_every_source_compiled_in_play_is_red(self) -> None:
        for source in ("canvas", "mesh", "specialization"):
            warm = PROOF_WARM.replace("canvas=0", "canvas=0 mesh=0 specialization=0").replace("%s=0" % source, "%s=2" % source)
            code, _, err = self.prove("", warm)
            self.assertEqual(code, 1)
            self.assertIn("%s pipelines compiled in play: 2" % source.upper(), err)

    def test_the_catalogue_lists_each_compile_by_source_and_kind(self) -> None:
        line = ("SHADER phase=play_compile ms=1 frame=2 room=p_lava:%d frame_ms=20.0 canvas=0 mesh=0 surface=%d draw=0 specialization=1 "
                "fog=1 vfog=0 shadows=high arrived=1 kinds=res://a/lava.gdshader#3#3#0[new=0,by=lava_pool.gd]\n")
        code, out, err = self.prove(line % (1, 2) + line % (2, 3))
        self.assertEqual(code, 1)
        self.assertIn("catalogue surface=5 specialization=2 places=p_lava:1,p_lava:2 kinds=lava.gdshader#3#3#0", out)
        self.assertIn("compiled after the warm-up", err)

    def test_mesh_canvas_and_specialization_rises_are_listed_by_place(self) -> None:
        rise = "OTHER_RISE run place=p_lava:96690 mesh=2 canvas=1 specialization=3\n"
        code, out, err = self.prove(rise + "OTHER_RISE run place=between_start_and_first_leg:1 mesh=1 canvas=0 specialization=0\n",
                                    PROOF_WARM + " rise_mesh=3 rise_canvas=1 rise_specialization=3")
        self.assertEqual((code, err), (0, ""))
        self.assertIn("rise place=p_lava:96690 mesh=2 canvas=1 specialization=3", out)
        self.assertIn("rise_specialization=3", out)
        self.assertIn("rise place=between start and first leg:1", out)

    def test_a_compile_between_start_and_first_leg_is_named_so(self) -> None:
        rise = SURFACE_RISE.replace("p_lava:96690", "between_start_and_first_leg:1")
        out = self.prove(rise, PROOF_WARM.replace("surface=0", "surface=2"))[1]
        self.assertIn("place=between start and first leg:1", out)

    def test_a_late_model_read_is_said_not_red_in_the_proof(self) -> None:
        code, out, _ = self.prove("MODELS_LATE run read_after_play=2 ready=True\n")
        self.assertEqual(code, 0)
        self.assertIn("read after Play opened: 2", out)

    def test_the_proof_lines_reach_the_extract_whole(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            log, out = os.path.join(folder, "godot.log"), os.path.join(folder, "tour.txt")
            with open(log, "w") as file:
                file.write("SHADER phase=play_compile ms=1\nSHADER phase=bind ms=1\n"
                           "PROOF_FAIL run leg=a reason=x\nOTHER_RISE run place=a:1 mesh=1 canvas=0 specialization=0\nSCRIPT ERROR: bad\nnoise\n")
            perf_tour.extract(SimpleNamespace(log=log, out=out))
            with open(out) as file:
                self.assertEqual(len(file.read().splitlines()), 4)

    def test_the_script_refuses_legs_with_every_place(self) -> None:
        done = subprocess.run(["bash", os.path.join(ROOT, "tools", "perf_tour.sh"), "--mode=gpu", "--every-place", "--legs=p_lava"],
                              capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
        self.assertEqual(done.returncode, 2)
        self.assertIn("--legs cannot be combined with --every-place", done.stderr)

    def test_the_run_lines_reach_the_extract(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            log, out = os.path.join(folder, "godot.log"), os.path.join(folder, "tour.txt")
            with open(log, "w") as file:
                file.write("noise\n" + SURFACE_RISE + DRAW_RISE + PROOF_LEGS + PROOF_LEFT)
            perf_tour.extract(SimpleNamespace(log=log, out=out))
            with open(out) as file:
                kept = file.read()
        self.assertEqual(len(kept.splitlines()), 6)
        self.assertEqual(len(perf_tour.compiles_of(kept.splitlines())), 2)

    def test_an_unreadable_tour_is_red(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "tour.txt")
            with open(path, "w") as file:
                file.write("RISES_START run ended=1\n" + PROOF_LEGS + "TOUR_WARM run %s\n" % PROOF_WARM)
            with redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                code = perf_tour.proof(SimpleNamespace(run=path, mode="gpu", method="forward_plus", tour=os.path.join(folder, "none.json")))
        self.assertEqual(code, 1)

    def test_the_script_is_red_for_a_headless_proof(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            tools = os.path.join(folder, "tools")
            os.makedirs(tools)
            for name in ("perf_tour.sh", "perf_tour.py"):
                shutil.copy(os.path.join(ROOT, "tools", name), tools)
            log = os.path.join(folder, "game.log")
            with open(log, "w") as file:
                file.write(run_text("run", [20.0]) + PROOF_LEGS + "TOUR_WARM run %s\n" % PROOF_WARM)
            stubs = {"job.sh": "exit 0", "game_renderer.sh": "echo mobile",
                     "store_paths.py": "#!/usr/bin/env python3\nimport os\nprint(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'store'))",
                     "godot_slot.sh": 'cat "%s"' % log}
            for name, body in stubs.items():
                with open(os.path.join(tools, name), "w") as file:
                    file.write(body if body.startswith("#!") else "#!/bin/bash\n" + body + "\n")
                os.chmod(os.path.join(tools, name), 0o755)
            done = subprocess.run(["bash", os.path.join(tools, "perf_tour.sh"), "--mode=headless", "--every-place"], capture_output=True,
                                  text=True, timeout=60, stdin=subprocess.DEVNULL)
        self.assertEqual(done.returncode, 1)
        self.assertIn("every-place proof: RED", done.stdout)


class PerfTourNoSlot(unittest.TestCase):
    def test_a_refused_slot_is_neither_pass_nor_failure(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            tools = os.path.join(folder, "tools")
            os.makedirs(tools)
            for name in ("perf_tour.sh", "perf_tour.py"):
                shutil.copy(os.path.join(ROOT, "tools", name), tools)
            stubs = {"job.sh": "exit 0", "game_renderer.sh": "echo mobile", "class_cache.sh": "exit 0", "godot_slot.sh": "exit 75",
                     "store_paths.py": "#!/usr/bin/env python3\nimport os\nprint(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'store'))"}
            for name, body in stubs.items():
                with open(os.path.join(tools, name), "w") as file:
                    file.write(body if body.startswith("#!") else "#!/bin/bash\n" + body + "\n")
                os.chmod(os.path.join(tools, name), 0o755)
            for words in (["--mode=headless"], ["--mode=headless", "--every-place"], ["--mode=gpu"]):
                done = subprocess.run(["bash", os.path.join(tools, "perf_tour.sh"), *words], capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
                self.assertEqual(done.returncode, 75, done.stdout + done.stderr)
                self.assertIn("NO SLOT", done.stderr)


class PerfTourCutRun(unittest.TestCase):
    def test_a_run_cut_before_its_total_still_reports_its_legs(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            tools = os.path.join(folder, "tools")
            os.makedirs(tools)
            for name in ("perf_tour.sh", "perf_tour.py"):
                shutil.copy(os.path.join(ROOT, "tools", name), tools)
            shutil.copy(os.path.join(ROOT, "tools", "perf_tour.json"), tools)
            log = os.path.join(folder, "game.log")
            with open(log, "w") as file:
                file.write("RISES_START run ended=1\n" + PROOF_LEGS)
            stubs = {"job.sh": "exit 0", "game_renderer.sh": "echo mobile",
                     "store_paths.py": "#!/usr/bin/env python3\nimport os\nprint(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'store'))",
                     "godot_slot.sh": 'cat "%s"' % log}
            for name, body in stubs.items():
                with open(os.path.join(tools, name), "w") as file:
                    file.write(body if body.startswith("#!") else "#!/bin/bash\n" + body + "\n")
                os.chmod(os.path.join(tools, name), 0o755)
            done = subprocess.run(["bash", os.path.join(tools, "perf_tour.sh"), "--mode=headless", "--every-place"], capture_output=True,
                                  text=True, timeout=60, stdin=subprocess.DEVNULL)
        self.assertEqual(done.returncode, 1)
        self.assertIn("every-place proof: RED", done.stdout)
        self.assertIn("leg p_kizdin", done.stdout)
        self.assertIn("ended before its total line", done.stderr)


class PerfTourLegs(unittest.TestCase):
    STEPS_NEAR = 3

    @classmethod
    def setUpClass(cls) -> None:
        with open(os.path.join(ROOT, "tools", "perf_tour.json")) as file:
            cls.tour = json.load(file)
        cls.legs = [leg for leg in cls.tour["legs"] if leg.get("proof")]
        cls.rooms: dict[str, dict] = {}
        folder = os.path.join(ROOT, "data", "map", "rooms")
        for name in sorted(os.listdir(folder)):
            room: dict = {}
            with open(os.path.join(folder, name), errors="replace") as file:
                for line in file:
                    if line.startswith("room "):
                        room = {"to": []}
                    elif line.startswith("id ") and room:
                        cls.rooms[line.split()[1]] = room
                    elif line.startswith("terrain ") and room:
                        room["terrain"] = line.split()[1]
                    elif line.startswith("  to ") and room:
                        room["to"].append(line.split()[1])
        with open(os.path.join(ROOT, "data", "world", "room_floors.json")) as file:
            cls.floors: dict[str, str] = json.load(file)["rooms"]

    def near(self, start: str) -> set[str]:
        seen, edge = {start}, [start]
        for _ in range(self.STEPS_NEAR):
            edge = [other for each in edge for other in self.rooms[each]["to"] if other in self.rooms and other not in seen]
            seen.update(edge)
        return seen

    def test_the_legs_are_named_once_and_start_in_the_map(self) -> None:
        names = [leg["name"] for leg in self.legs]
        self.assertEqual(len(names), len(set(names)))
        self.assertGreater(len(names), 20)
        for leg in self.legs:
            self.assertIn(leg["start"], self.rooms, leg["name"])
            self.assertTrue(leg["kinds"], leg["name"])
            self.assertTrue(leg.get("extra"), leg["name"])

    def test_the_legs_reach_every_terrain_and_floor_the_map_draws(self) -> None:
        near = set().union(*(self.near(leg["start"]) for leg in self.legs))
        terrains = {room["terrain"] for room in self.rooms.values() if "terrain" in room}
        self.assertEqual(terrains - {self.rooms[each]["terrain"] for each in near if "terrain" in self.rooms[each]}, set())
        floors = set(self.floors.values())
        self.assertEqual(floors - {self.floors[each] for each in near if each in self.floors}, set())

    def test_the_reset_starts_from_the_live_clock_and_weather(self) -> None:
        reset = self.tour["reset"]
        self.assertEqual(reset[0], "#live")
        self.assertFalse([line for line in reset if line.startswith(("#hour", "#weather"))])

    def test_the_proof_legs_are_those_the_result_asks_for(self) -> None:
        asked = perf_tour.proof_legs(perf_tour.TOUR_JSON)
        self.assertEqual(asked, [leg["name"] for leg in self.legs])
        self.assertGreater(len(asked), 30)

    def test_the_states_are_lines_the_capture_console_knows(self) -> None:
        with open(os.path.join(ROOT, "tools", "lib", "capture_console.gd")) as file:
            console = file.read()
        lines = [command for leg in self.legs for variant in leg.get("states", []) for command in variant] + self.tour["reset"]
        for command in lines:
            self.assertTrue(command.startswith("#"), command)
            self.assertIn('"%s":' % command[1:].split()[0], console, command)

    def test_the_proof_legs_stay_out_of_the_other_tours(self) -> None:
        self.assertTrue(all(leg.get("extra") for leg in self.legs))
        self.assertTrue(set(self.tour["proof"]) <= {"arrive_s", "settle_s", "stay_s"})


class PerfTourTable(unittest.TestCase):
    def setUp(self) -> None:
        self.dir = tempfile.TemporaryDirectory()
        self.table = os.path.join(self.dir.name, "results.md")

    def tearDown(self) -> None:
        self.dir.cleanup()

    def add(self, label: str, stay: list[float], commit: str, method: str = "forward_plus", display: str = "cage") -> None:
        path = os.path.join(self.dir.name, label + ".txt")
        with open(path, "w") as file:
            file.write(run_text(label, stay))
        args = SimpleNamespace(run=path, commit=commit, machine="m", mode="gpu", preset="laptop", caches="warm",
                               method=method, display=display, table=self.table)
        with redirect_stdout(io.StringIO()):
            self.assertEqual(perf_tour.add(args), 0)

    def verdicts(self, before: str, after: str) -> dict[str, str]:
        out = io.StringIO()
        with redirect_stdout(out):
            perf_tour.compare(SimpleNamespace(before=before, after=after, machine="", noise=5.0, table=self.table))
        found = {}
        for line in out.getvalue().splitlines()[1:]:
            words = line.split()
            found[words[0]] = words[-1] if words[-1] != "matter" else "no matter"
        return found

    def test_a_tour_that_read_models_after_play_fails(self) -> None:
        path = os.path.join(self.dir.name, "late.txt")
        with open(path, "w") as file:
            file.write(run_text("late", [20.0]) + "MODELS_LATE late read_after_play=2 ready=true\n")
        args = SimpleNamespace(run=path, commit="c", machine="m", mode="gpu", preset="laptop", caches="warm",
                               method="forward_plus", display="cage", table=self.table)
        with redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(perf_tour.add(args), 1)
        self.assertFalse(os.path.exists(self.table))

    def run_the_script(self, read_after_play: int) -> tuple[int, str]:
        root = os.path.join(self.dir.name, "root")
        tools = os.path.join(root, "tools")
        os.makedirs(tools)
        for name in ("perf_tour.sh", "perf_tour.py"):
            shutil.copy(os.path.join(ROOT, "tools", name), tools)
        log = os.path.join(root, "game.log")
        with open(log, "w") as file:
            file.write("Godot Engine v4\n" + run_text("late", [20.0])
                       + "MODELS_LATE late read_after_play=%d ready=true\nWARNING: noise\n" % read_after_play)
        stubs = {"job.sh": "exit 0", "game_renderer.sh": "echo mobile",
                 "store_paths.py": "#!/usr/bin/env python3\nimport os, sys\nprint(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'store'))",
                 "godot_slot.sh": 'cat "%s"' % log}
        for name, body in stubs.items():
            with open(os.path.join(tools, name), "w") as file:
                file.write(body if body.startswith("#!") else "#!/bin/bash\n" + body + "\n")
            os.chmod(os.path.join(tools, name), 0o755)
        done = subprocess.run(["bash", os.path.join(tools, "perf_tour.sh"), "--mode=headless"], capture_output=True, text=True,
                              timeout=60, stdin=subprocess.DEVNULL)
        return done.returncode, os.path.join(root, "docs", "perf", "tour-results.md")

    def test_the_script_refuses_a_late_model_read(self) -> None:
        code, table = self.run_the_script(2)
        self.assertEqual(code, 1)
        self.assertFalse(os.path.exists(table))

    def test_the_script_keeps_a_run_without_a_late_model_read(self) -> None:
        code, table = self.run_the_script(0)
        self.assertEqual(code, 0)
        with open(table) as file:
            self.assertEqual(sum(1 for line in file if line.startswith("| 20")), 2)

    def add_warm(self, label: str, warm: str, caches: str, method: str = "mobile") -> tuple[int, str]:
        path = os.path.join(self.dir.name, label + ".txt")
        with open(path, "w") as file:
            file.write(run_text(label, [20.0], warm))
        args = SimpleNamespace(run=path, commit="c", machine="m", mode="gpu", preset="laptop", caches=caches,
                               method=method, display="cage", table=self.table)
        err = io.StringIO()
        with redirect_stdout(io.StringIO()), contextlib.redirect_stderr(err):
            code = perf_tour.add(args)
        return code, err.getvalue()

    def test_a_draw_compile_in_play_is_red_in_every_tour(self) -> None:
        for caches in ("cold", "warm"):
            code, err = self.add_warm("draw-" + caches, "draw=2 draw_long=1 draw_ms=180 surface=0 surface_long=0 surface_ms=0 canvas=0 running=1 unheld=0", caches)
            self.assertEqual(code, 1)
            self.assertIn("DRAW", err)
            self.assertIn(": 2,", err)
            self.assertIn("180 ms", err)
        self.assertFalse(os.path.exists(self.table))

    def test_the_warm_tour_is_red_on_long_surface_or_unheld_kinds(self) -> None:
        code, err = self.add_warm("surface", "draw=0 draw_long=0 draw_ms=0 surface=5 surface_long=3 surface_ms=64 canvas=4 running=1 unheld=0", "warm")
        self.assertEqual(code, 1)
        self.assertIn("SURFACE", err)
        self.assertIn(": 3,", err)
        self.assertIn("64 ms", err)
        code, err = self.add_warm("unheld", "draw=0 draw_long=0 draw_ms=0 surface=0 surface_long=0 surface_ms=0 canvas=0 running=1 unheld=2", "warm")
        self.assertEqual(code, 1)
        self.assertIn("not held: 2", err)
        self.assertFalse(os.path.exists(self.table))

    def test_short_surface_frames_canvas_and_a_cold_tour_stay_green(self) -> None:
        code, _ = self.add_warm("short", "draw=0 draw_long=0 draw_ms=0 surface=5 surface_long=0 surface_ms=12 canvas=4 running=1 unheld=0", "warm")
        self.assertEqual(code, 0)
        code, _ = self.add_warm("cold", "draw=0 draw_long=0 draw_ms=0 surface=5 surface_long=3 surface_ms=64 canvas=0 running=1 unheld=2", "cold")
        self.assertEqual(code, 0)

    def test_an_rd_tour_whose_counter_never_ran_is_red(self) -> None:
        for method in perf_tour.RD_METHODS:
            code, err = self.add_warm("idle-" + method, COUNTED.replace("running=1", "running=0"), "cold", method)
            self.assertEqual(code, 1)
            self.assertIn(perf_tour.UNMEASURED, err)
            code, err = self.add_warm("missing-" + method, "", "cold", method)
            self.assertEqual(code, 1)
            self.assertIn(perf_tour.UNMEASURED, err)
        self.assertFalse(os.path.exists(self.table))

    def test_a_compatibility_tour_is_said_unmeasured_not_red(self) -> None:
        code, err = self.add_warm("gl", "", "warm", "gl_compatibility")
        self.assertEqual(code, 0)
        self.assertIn(perf_tour.UNMEASURED, err)

    def test_a_counted_tour_says_nothing_of_measuring(self) -> None:
        code, err = self.add_warm("counted", COUNTED, "warm", "forward_plus")
        self.assertEqual(code, 0)
        self.assertNotIn(perf_tour.UNMEASURED, err)

    def test_one_row_a_leg_and_the_total(self) -> None:
        self.add("PERF.9-before", [20, 20, 20, 20, 20], "aaa")
        rows = perf_tour.rows(perf_tour.Path(self.table))
        self.assertEqual([row["leg"] for row in rows], ["leg0", "leg1", "leg2", "leg3", "leg4", "total"])
        self.assertEqual(rows[-1]["stamp"], "50>60 ac=on")
        self.assertEqual(rows[0]["owners"], "draw:100")

    def test_a_clear_move_counts_and_a_small_one_does_not(self) -> None:
        self.add("before", [20, 20, 20, 20, 20], "aaa")
        self.add("after", [15, 15, 15, 15, 21], "bbb")
        self.assertEqual(self.verdicts("before", "after")["stay_median"], "better")
        self.add("same", [20.2, 20.2, 20.2, 20.2, 20.2], "ccc")
        self.assertEqual(self.verdicts("before", "same")["stay_median"], "no matter")

    def test_two_renderers_are_not_compared(self) -> None:
        # PERF.50: a Mobile run against a Forward+ one measures the renderer, not the change.
        self.add("before", [20, 20, 20, 20, 20], "aaa", method="mobile")
        self.add("after", [15, 15, 15, 15, 15], "bbb")
        self.assertEqual(self.verdicts("before", "after"), {})
        self.assertEqual(perf_tour.rows(perf_tour.Path(self.table))[-1]["method"], "forward_plus")
        self.assertEqual(perf_tour.method_of({"method": ""}), "mobile")   # a row from before the column

    def test_two_displays_are_not_compared(self) -> None:
        self.add("before", [20, 20, 20, 20, 20], "aaa", display="xvfb")
        self.add("after", [15, 15, 15, 15, 15], "bbb")
        self.assertEqual(self.verdicts("before", "after"), {})
        self.assertEqual(perf_tour.rows(perf_tour.Path(self.table))[-1]["display"], "cage")

    def test_legs_that_disagree_ask_for_a_rerun(self) -> None:
        self.add("before", [20, 20, 20, 20, 20], "aaa")
        self.add("after", [5, 5, 5, 25, 25], "bbb")
        self.assertEqual(self.verdicts("before", "after")["stay_median"], "rerun")


class PerfTourHeld(unittest.TestCase):
    """PERF.50: the held columns are added at the end; a table written before them keeps its rows, gains the header,
    and its old rows read with those cells empty."""

    def test_an_older_table_gains_the_held_columns(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            table = os.path.join(folder, "results.md")
            old = perf_tour.COLUMNS[:perf_tour.COLUMNS.index("held_median")]
            row = ["2026-11-21", "aaa", "before", "m", "gpu", "full", "warm", "total"] + ["1"] * (len(old) - 8)
            with open(table, "w") as file:
                file.write(perf_tour.HEADER + "| " + " | ".join(old) + " |\n|" + "---|" * len(old) + "\n"
                           + "| " + " | ".join(row) + " |\n")
            run = os.path.join(folder, "after.txt")
            with open(run, "w") as file:
                file.write("TOUR after leg=total start=- rooms=10 stay_median=9 held_median=4.0 held_p99=20.0 "
                           "held_worst=120.0 held_over15=3 held_over33=2 held_over100=1 owners=-\n"
                           "TOUR_WARM after %s\n" % COUNTED)
            args = SimpleNamespace(run=run, table=table, commit="bbb", machine="m", mode="gpu", preset="full",
                                   caches="warm", method="forward_plus", display="cage")
            with redirect_stdout(io.StringIO()):
                self.assertEqual(perf_tour.add(args), 0)
            read = perf_tour.rows(perf_tour.Path(table))
            self.assertEqual(len(read), 2)
            self.assertEqual(read[0]["held_over100"], "")
            self.assertEqual(read[1]["held_over100"], "1")
            with open(table) as file:
                self.assertEqual(file.read().count("| date |"), 1)
            self.assertIn("held_over100 |", open(table).read().splitlines()[len(perf_tour.HEADER.splitlines())])


class PerfTourDelay(unittest.TestCase):
    def test_a_run_s_delay_columns_reach_the_table(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            table = os.path.join(folder, "results.md")
            run = os.path.join(folder, "after.txt")
            with open(run, "w") as file:
                file.write("TOUR after leg=total start=- rooms=10 stay_median=9 send_n=4 send_median=0.2 send_p95=0.9 "
                           "send_worst=1.5 send_late=0 show_n=30 show_median=6.0 show_p95=14.0 show_worst=41.0 owners=-\n"
                           "TOUR_WARM after %s\n" % COUNTED)
            args = SimpleNamespace(run=run, table=table, commit="bbb", machine="m", mode="gpu", preset="full",
                                   caches="warm", method="forward_plus", display="cage")
            with redirect_stdout(io.StringIO()):
                self.assertEqual(perf_tour.add(args), 0)
            read = perf_tour.rows(perf_tour.Path(table))
            self.assertEqual((read[0]["send_p95"], read[0]["show_p95"], read[0]["send_late"]), ("0.9", "14.0", "0"))


def shader_row(ms: int, frame: int, **counts: int) -> str:
    sources = " ".join("%s=%d" % (source, counts.get(source, 0)) for source in perf_tour_shaders.SOURCES)
    return "SHADER phase=play_compile ms=%d frame=%d room=a:1 frame_ms=20.0 %s fog=1 arrived=0 kinds=none" % (ms, frame, sources)


def shader_log(warm: str = "draw=0 surface=7 canvas=0 mesh=9 specialization=30 running=1") -> list[str]:
    return [
        "Godot Engine v4",
        "SHADER phase=view_shown ms=100 frame=10 pipelines=5 shown=0",
        shader_row(110, 11, surface=4, specialization=2),
        shader_row(120, 12, surface=3, mesh=1),
        "SHADER phase=tail ms=120 frame=12 pipelines=8 kinds=3",
        shader_row(120, 12, specialization=1),
        "SHADER phase=wait_end ms=150 frame=20 pipelines=9 next=x marker_ms=30 quiet_ms=5 kinds=a",
        "SHADER phase=pass_end ms=170 frame=21 pipelines=9 pass=tail",
        "START label=run loading_ms=1 settled_ms=2",
        shader_row(200, 30, specialization=4),
        "TOUR run leg=a start=1",
        "TOUR_WARM run " + warm,
    ]


class PerfTourShaders(unittest.TestCase):
    def read(self, lines: list[str], end: str = "\n") -> tuple[bool, str]:
        complete, said = perf_tour_shaders.report_of("\n".join(lines) + end)
        return complete, "\n".join(said)

    def assert_partial(self, lines: list[str], reason: str, end: str = "\n") -> str:
        complete, said = self.read(lines, end)
        self.assertFalse(complete, said)
        self.assertIn("shader evidence: partial", said)
        self.assertNotIn("shader evidence: complete", said)
        self.assertIn(reason, said)
        return said

    def test_rows_are_placed_by_their_order_not_their_time(self) -> None:
        complete, said = self.read(shader_log())
        self.assertTrue(complete, said)
        self.assertIn("phase early_view rows=2 canvas=0 mesh=1 surface=7 draw=0 specialization=2", said)
        self.assertIn("phase tail rows=1 canvas=0 mesh=0 surface=0 draw=0 specialization=1", said)
        self.assertIn("phase settled_tour rows=1 canvas=0 mesh=0 surface=0 draw=0 specialization=4", said)
        self.assertIn("total rows=4 canvas=0 mesh=1 surface=7 draw=0 specialization=7", said)

    def test_background_requests_without_a_row_are_reported_apart(self) -> None:
        said = self.read(shader_log())[1]
        self.assertIn("source=mesh rows=1 tour_warm=9 unrowed=8", said)
        self.assertIn("source=specialization rows=7 tour_warm=30 unrowed=23", said)

    def test_a_late_tail_leaves_the_early_view_until_it_comes(self) -> None:
        lines = shader_log()
        lines.insert(8, lines.pop(4))
        said = self.read(lines)[1]
        self.assertIn("phase early_view rows=3", said)
        self.assertIn("phase tail rows=0", said)

    def test_a_row_before_the_view_is_its_own_phase(self) -> None:
        lines = shader_log()
        lines.insert(1, shader_row(90, 9, canvas=2))
        self.assertIn("phase before_view rows=1 canvas=2", self.read(lines)[1])

    def test_a_trace_cut_short_keeps_its_counts_and_does_not_pass(self) -> None:
        said = self.assert_partial(shader_log()[:6], "no START line")
        self.assertIn("phase unknown rows=1", said)
        self.assertIn("total rows=3 canvas=0 mesh=1 surface=7", said)
        self.assert_partial(shader_log(), "last line is cut", end="")

    def test_with_no_later_boundary_the_phase_after_the_view_is_unknown(self) -> None:
        said = self.assert_partial(shader_log()[:4], "no START line")
        self.assertIn("phase early_view rows=0", said)
        self.assertIn("phase unknown rows=2", said)

    def test_a_missing_trace_cannot_pass(self) -> None:
        self.assert_partial([], "no SHADER phase rows")
        self.assert_partial(["Godot Engine v4", "Shader warm-up: 3 of 3 kinds shown, 0 pipelines in 0.0 s"], "no SHADER phase rows")
        for prefix in ("Godot", "SHADER phase=view_shown", "START", "TOUR_WARM"):
            self.assert_partial([line for line in shader_log() if not line.startswith(prefix)], "partial")

    def test_a_malformed_row_is_said(self) -> None:
        lines = shader_log()
        lines[2] = lines[2].replace("surface=4", "surface=x")
        self.assert_partial(lines, "lacks surface")
        lines = shader_log()
        lines[3] = "noise " + lines[3]
        self.assert_partial(lines, "inside line 4")

    def test_a_reset_and_a_second_run_are_said(self) -> None:
        lines = shader_log()
        lines[7] = lines[7].replace("pipelines=9", "pipelines=1")
        self.assert_partial(lines, "reset: pipelines")
        self.assert_partial(shader_log() + shader_log(), "multi-run")

    def test_totals_that_rows_cannot_explain_are_said(self) -> None:
        self.assert_partial(shader_log("draw=0 surface=9 canvas=0 mesh=9 specialization=30 running=1"), "no row holds")
        self.assert_partial(shader_log("draw=0 surface=7 canvas=0 mesh=0 specialization=30 running=1"), "inconsistent: mesh")
        self.assert_partial(shader_log("draw=0 surface=5 canvas=0 mesh=9 specialization=30 running=1"), "inconsistent: surface")
        self.assert_partial(shader_log("draw=0 surface=7 canvas=0 mesh=9 specialization=30 running=0"), "unmeasured")

    def test_surface_explained_in_a_draw_row_is_suppression_not_a_gap(self) -> None:
        lines = shader_log("draw=1 surface=7 canvas=0 mesh=9 specialization=30 running=1")
        lines.insert(6, shader_row(130, 13, surface=2, draw=1))
        complete, said = self.read(lines)
        self.assertTrue(complete, said)
        self.assertIn("source=surface rows=9 tour_warm=7 unrowed=0 suppressed=2", said)

    def test_intervals_need_both_ends_and_waits_stand_apart(self) -> None:
        said = self.read(shader_log())[1]
        self.assertIn("interval view_shown..tail elapsed_ms=20", said)
        self.assertIn("interval tail..pass_end_tail elapsed_ms=50", said)
        self.assertIn("wait marker_ms n=1 sum=30 max=30", said)
        said = self.read([line for line in shader_log() if "phase=tail" not in line])[1]
        self.assertNotIn("interval tail", said)

    def test_the_command_exits_by_the_completeness_of_the_log(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            log = os.path.join(folder, "godot.log")
            for lines, code in ((shader_log(), 0), (shader_log()[:6], 1)):
                with open(log, "w") as file:
                    file.write("\n".join(lines) + "\n")
                done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "perf_tour.py"), "shaders", log],
                                      capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
                self.assertEqual(done.returncode, code, done.stdout + done.stderr)


if __name__ == "__main__":
    unittest.main()
