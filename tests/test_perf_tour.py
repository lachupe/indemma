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

COUNTED = "draw=0 draw_long=0 draw_ms=0 surface=0 surface_long=0 surface_ms=0 canvas=0 running=1 unheld=0"


def tour_file(folder: str, text: str) -> str:
    path = os.path.join(folder, "asked.json")
    plans = [line.partition(" ")[2] for line in text.splitlines() if line.startswith("TOUR_PLAN ")]
    with open(path, "w") as file:
        file.write(plans[0] if plans else '{"legs": []}')
    return path


def run_text(label: str, stay: list[float], warm: str = COUNTED, still: bool = False) -> str:
    lines = ["STAMP %s start temp_c=50 cpu_mhz=2000 ac=on load=1.0" % label]
    steps = 0 if still else 1
    legs = [{"name": "leg%d" % index, "start": "1", "rooms": steps} for index in range(len(stay))]
    lines.append("TOUR_PLAN " + json.dumps({"legs": legs, "stay_s": 12}))
    for index, value in enumerate(stay):
        if steps:
            lines.append("TOUR_STEP %s leg=leg%d step=1 frame=453 route_usec=3 move_usec=915 output_usec=77 "
                         "route_own_usec=3 move_own_usec=12 output_own_usec=54" % (label, index))
        lines.append("TOUR %s leg=leg%d requested=1 start=1 local=local:1 server=mume:2 rooms=%d steps=%d walking_fps=%d walk_frames=%d walk_s=%d "
                     "settle_frames=30 stay_fps=20.7 stay_s=12.1 stay_frames=250 stay_filling=120 stay_median=%.1f gpu_ms=10 owners=draw:100"
                     % (label, index, 1 + steps, steps, 30 * steps, 60 * steps, 2 * steps, value))
    n = len(stay)
    lines.append("TOUR %s leg=total start=- rooms=%d steps=%d walking_fps=%d walk_frames=%d walk_s=%d settle_frames=%d "
                 "stay_fps=20.7 stay_s=%.1f stay_frames=%d stay_filling=%d stay_median=%.1f gpu_ms=10 owners=draw:500"
                 % (label, n * (1 + steps), n * steps, 30 * steps, 60 * n * steps, 2 * n * steps, 30 * n, 12.1 * n, 250 * n, 120 * n, sum(stay) / n))
    if warm:
        lines.append("TOUR_WARM %s %s" % (label, warm))
    lines.append("MODELS_LATE %s read_after_play=0 ready=true" % label)
    lines.append("STAMP %s end temp_c=60 cpu_mhz=2000 ac=on load=1.0" % label)
    return "\n".join(lines) + "\n"


PROOF_WARM = "draw=0 draw_long=0 draw_ms=0 surface=0 surface_long=0 surface_ms=0 canvas=0 running=1 unheld=0 rise_before=0 proof_held=249 proof_reached=240"
PROOF_LEGS = ("PROOF_LEG run leg=p_kizdin start=1 kinds=spawn,city reached_new=120 reached=120/249\n"
              "PROOF_LEG run leg=p_lava start=96690 kinds=lava reached_new=3 reached=123/249\n")
PROOF_LEFT = "PROOF_UNREACHED run shader=hover_rim.gdshader kind=a\nPROOF_UNREACHED run shader=hover_rim.gdshader kind=b\n"
SURFACE_RISE = ("SURFACE_RISE run place=p_lava:96690 cause=added frame=9 after_look=0 look_ms=1.0 frame_ms=80.0 mesh=0 pipelines=2 long=1 "
                "new=3 late_kinds=0 added_kinds=1 res://src/runtime/world/shaders/lava.gdshader#0#4#0 by lava_pool.gd\n")
DRAW_RISE = "DRAW_RISE run place=p_views:117089 frame=9 after_look=1 look_ms=1.0 frame_ms=60.0 mesh=0 pipelines=1 new=0 no kind the warm-up lacks\n"


class PerfTourProof(unittest.TestCase):
    def prove(self, body: str, warm: str = PROOF_WARM, mode: str = "gpu", legs: str = PROOF_LEGS,
              asked: tuple[str, ...] = ("p_kizdin", "p_lava"), total: bool = True) -> tuple[int, str, str]:
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "tour.txt")
            tour = os.path.join(folder, "tour.json")
            def proof_leg(name: str) -> dict:
                return {"name": name, "start": "1", "rooms": 1, "proof": True}
            with open(tour, "w") as file:
                json.dump({"legs": [{"name": "road", "start": "1"}] + [proof_leg(name) for name in asked], "stay_s": 12}, file)
            with open(path, "w") as file:
                report = run_text("run", [20, 20], warm).replace("leg0", "p_kizdin").replace("leg1", "p_lava")
                ran = json.dumps({"legs": [proof_leg("p_kizdin"), proof_leg("p_lava")], "stay_s": 12})
                report = "\n".join("TOUR_PLAN " + ran if line.startswith("TOUR_PLAN ") else line for line in report.splitlines()) + "\n"
                if not total:
                    report = report.replace("TOUR run leg=total", "cut")
                if body.startswith("MODELS_LATE "):
                    report = report.replace("MODELS_LATE run read_after_play=0 ready=true", body.strip())
                    body = ""
                file.write("RISES_START run ended=1\n" + legs + PROOF_LEFT + body + report)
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

    def test_a_duplicate_proof_leg_cannot_replace_a_missing_leg(self) -> None:
        code, _, err = self.prove("", legs=PROOF_LEGS.replace("p_lava", "p_kizdin"))
        self.assertEqual(code, 1)
        self.assertIn("missing: p_lava", err)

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
            tour_file(tools, run_text("run", [20.0]))
            os.rename(os.path.join(tools, "asked.json"), os.path.join(tools, "perf_tour.json"))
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
        args = SimpleNamespace(run=path, tour=tour_file(self.dir.name, run_text(label, stay)), legs="", commit=commit, machine="m", mode="gpu", preset="laptop", caches="warm",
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

    def record(self, text: str, asked: str = "") -> int:
        path = perf_tour.Path(self.dir.name) / "tour.txt"
        path.write_text(text)
        args = SimpleNamespace(run=path, tour=tour_file(self.dir.name, asked or text), legs="", commit="c", machine="m", mode="gpu", preset="laptop", caches="warm",
                               method="mobile", display="cage", table=self.table)
        with redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            return perf_tour.add(args)

    def test_room_numbers_are_local_even_when_another_room_has_that_server_id(self) -> None:
        text = run_text("rooms", [20, 20, 20])
        text = text.replace('"leg1", "start": "1"', '"leg1", "start": "mume:1"')
        text = text.replace("leg1 requested=1 start=1 local=local:1 server=mume:2", "leg1 requested=mume:1 start=2 local=local:2 server=mume:1")
        text = text.replace('"leg2", "start": "1"', '"leg2", "start": "local:1"')
        text = text.replace("leg2 requested=1", "leg2 requested=local:1")
        for bad in [text.replace("start=1 local=local:1 server=mume:2", "start=2 local=local:2 server=mume:1", 1),
                    text.replace("server=mume:1", "server=mume:2"),
                    text.replace("leg2 requested=local:1 start=1", "leg2 requested=local:1 start=2"),
                    text.replace('"start": "1"', '"start": "999"').replace("requested=1 ", "requested=999 ")]:
            self.assertEqual(self.record(bad), 1)
            self.assertFalse(os.path.exists(self.table))
        self.assertEqual(self.record(text), 0)
        rows = perf_tour.rows(perf_tour.Path(self.table))
        self.assertEqual([(r["requested"], r["start"]) for r in rows[:-1]], [("1", "1"), ("mume:1", "2"), ("local:1", "1")])

    def test_missing_failed_duplicate_or_unverified_legs_never_add_a_partial_run(self) -> None:
        text = run_text("missing", [20, 20])
        for bad in [text.replace("TOUR missing leg=leg0", "ignored"), text.replace("leg=leg1", "leg=leg0"),
                    text.replace("TOUR_PLAN ", "ignored "), text.replace("leg=total", "leg=other"),
                    text + "TOUR_FAIL missing leg=leg1 no room 999\n"]:
            self.assertEqual(self.record(bad), 1)
            self.assertFalse(os.path.exists(self.table))

    def test_leg_duration_overrides_global_and_proof_defaults_and_keeps_filling_evidence(self) -> None:
        text = run_text("stay", [20, 20, 20])
        text = text.replace('"leg0",', '"leg0", "stay_s": 60,').replace('"leg1",', '"leg1", "proof": true,')
        text = text.replace('"stay_s": 12', '"stay_s": 12, "proof": {"stay_s": 3}')
        self.assertEqual(self.record(text), 1)
        asked = text
        text = text.replace("stay_fps=20.7 stay_s=12.1", "stay_fps=4.2 stay_s=60.023", 1).replace("stay_fps=20.7 stay_s=12.1", "stay_fps=83.3 stay_s=3", 1)
        text = text.replace("stay_fps=20.7 stay_s=36.3", "stay_fps=10.0 stay_s=75.123")
        self.assertEqual(self.record(text.replace("stay_fps=20.7 stay_s=12.1", "stay_fps=25.0 stay_s=10").replace("10.0 stay_s=75.123", "10.3 stay_s=73.023"), asked), 1)
        self.assertEqual(self.record(text.replace("stay_fps=83.3 stay_s=3", "stay_fps=125.0 stay_s=2").replace("10.0 stay_s=75.123", "10.1 stay_s=74.123"), asked), 1)
        self.assertEqual(self.record(text, asked), 0)
        rows = perf_tour.rows(perf_tour.Path(self.table))
        self.assertEqual([r["stay_s"] for r in rows[:-1]], ["60.023", "3", "12.1"])
        self.assertEqual(rows[0]["stay_filling"], "120")

    def test_walk_fps_excludes_settling_even_when_there_was_no_walk(self) -> None:
        text = run_text("windows", [20])
        self.assertEqual(self.record(text.replace("walking_fps=30", "walking_fps=45", 1)), 1)
        self.assertEqual(self.record(text.replace("walk_frames=60", "walk_frames=90")), 1)
        still = run_text("windows", [20], still=True)
        self.assertEqual(self.record(still.replace(', "rooms": 0', "")), 1)
        self.assertEqual(self.record(still), 0)
        self.assertEqual(perf_tour.rows(perf_tour.Path(self.table))[0]["settle_frames"], "30")

    def test_a_shortened_plan_lost_stay_frames_and_a_wrong_total_stay_are_refused(self) -> None:
        asked = run_text("cut", [20, 20]).replace('"stay_s": 12', '"stay_s": 60')
        long = asked.replace("stay_fps=20.7 stay_s=12.1", "stay_fps=4.2 stay_s=60.0").replace("stay_fps=20.7 stay_s=24.2", "stay_fps=4.2 stay_s=120.0")
        long = long.replace("stay_frames=250", "stay_frames=252").replace("stay_frames=500", "stay_frames=504")
        self.assertEqual(self.record(long, asked), 0)
        os.remove(self.table)
        shortened = run_text("cut", [20, 20]).replace('"stay_s": 12', '"stay_s": 1')
        lost = long.replace("stay_frames=252", "stay_frames=9", 1).replace("stay_frames=504", "stay_frames=261")
        total = long.replace("stay_fps=4.2 stay_s=120.0", "stay_fps=100.8 stay_s=5.0")
        for bad in (shortened, lost, total):
            self.assertEqual(self.record(bad, asked), 1)
            self.assertFalse(os.path.exists(self.table))

    def test_the_tour_file_and_the_asked_legs_decide_the_plan(self) -> None:
        text = run_text("asked", [20, 20])
        path = perf_tour.Path(tour_file(self.dir.name, text))
        tour = json.loads(path.read_text())
        tour["legs"].append({"name": "town", "start": "1", "extra": True})
        path.write_text(json.dumps(tour))
        self.assertEqual([leg["name"] for leg in perf_tour.asked_tour(path)["legs"]], ["leg0", "leg1"])
        self.assertEqual([leg["name"] for leg in perf_tour.asked_tour(path, "town,leg0")["legs"]], ["leg0", "town"])
        with self.assertRaises(ValueError):
            perf_tour.asked_tour(path, "nowhere")

    def test_a_road_leg_ends_in_the_room_it_goes_to(self) -> None:
        text = run_text("road", [20]).replace('"rooms": 1', '"to": "7"').replace("leg0 requested=1", "leg0 end=7 end_server=mume:9 requested=1")
        for bad in (text.replace("end=7", "end=8"), text.replace("end=7 end_server=mume:9 ", "")):
            self.assertEqual(self.record(bad), 1)
        self.assertEqual(self.record(text), 0)
        self.assertEqual(perf_tour.rows(perf_tour.Path(self.table))[0]["end"], "7")

    def test_old_walk_fps_is_not_compared_with_walking_fps(self) -> None:
        self.add("after", [20], "bbb")
        table = perf_tour.Path(self.table)
        new = perf_tour.rows(table)
        old = [dict(row, label="before", walk_fps="90.0", walking_fps="", commit="aaa") for row in new]
        table.write_text(table.read_text() + "".join("| " + " | ".join(row[column] for column in perf_tour.COLUMNS) + " |\n" for row in old))
        out = io.StringIO()
        with redirect_stdout(out):
            perf_tour.compare(SimpleNamespace(before="before", after="after", machine="", noise=5.0, table=self.table))
        self.assertIn("walk FPS     not compared", out.getvalue())
        self.assertNotIn("walking_fps ", out.getvalue().replace("walking_fps does not", ""))
        self.assertNotIn("worse", out.getvalue())

    def test_step_spans_survive_extraction_with_frame_and_exclusive_times(self) -> None:
        folder = perf_tour.Path(self.dir.name)
        step = ("TOUR_STEP run leg=leg0 step=1 frame=453 route_usec=3 move_usec=915 output_usec=77 "
                "route_own_usec=3 move_own_usec=12 output_own_usec=54\n")
        log, out = folder / "log", folder / "tour"
        log.write_text("noise\n" + run_text("run", [20]))
        perf_tour.extract(SimpleNamespace(log=log, out=out))
        self.assertIn(step, out.read_text())
        self.assertEqual(self.record(out.read_text()), 0)

    def test_a_tour_that_read_models_after_play_fails(self) -> None:
        path = os.path.join(self.dir.name, "late.txt")
        with open(path, "w") as file:
            file.write(run_text("late", [20.0]).replace("read_after_play=0", "read_after_play=2"))
        args = SimpleNamespace(run=path, tour=tour_file(self.dir.name, run_text("late", [20.0])), legs="", commit="c", machine="m",
                               mode="gpu", preset="laptop", caches="warm", method="forward_plus", display="cage", table=self.table)
        with redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(perf_tour.add(args), 1)
        self.assertFalse(os.path.exists(self.table))

    def run_the_script(self, read_after_play: int, code: int = 0, cut: bool = False, flags: tuple = ()) -> tuple[int, str]:
        root = tempfile.mkdtemp(dir=self.dir.name)
        tools = os.path.join(root, "tools")
        os.makedirs(tools)
        for name in ("perf_tour.sh", "perf_tour.py"):
            shutil.copy(os.path.join(ROOT, "tools", name), tools)
        log = os.path.join(root, "game.log")
        os.rename(tour_file(tools, run_text("late", [20.0])), os.path.join(tools, "perf_tour.json"))
        with open(log, "w") as file:
            text = run_text("late", [20.0]).replace("read_after_play=0", "read_after_play=%d" % read_after_play)
            file.write(text.partition("STAMP late end")[0] if cut else text)
        stubs = {"job.sh": "exit 0", "game_renderer.sh": "echo mobile",
                 "store_paths.py": "#!/usr/bin/env python3\nimport os, sys\nprint(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'store'))",
                 "godot_slot.sh": 'cat "%s"\nexit %d' % (log, code)}
        for name, body in stubs.items():
            with open(os.path.join(tools, name), "w") as file:
                file.write(body if body.startswith("#!") else "#!/bin/bash\n" + body + "\n")
            os.chmod(os.path.join(tools, name), 0o755)
        done = subprocess.run(["bash", os.path.join(tools, "perf_tour.sh"), "--mode=headless", *flags], capture_output=True, text=True,
                              timeout=60, stdin=subprocess.DEVNULL)
        return done.returncode, os.path.join(root, "docs", "perf", "tour-results.md")

    def test_incomplete_or_failed_runner_never_succeeds_even_without_table(self) -> None:
        for flags in ((), ("--no-table",), ("--rises",)):
            for status, cut in ((3, False), (0, True)):
                code, table = self.run_the_script(0, status, cut, flags)
                self.assertEqual(code, 1)
                self.assertFalse(os.path.exists(table))

    def test_completion_requires_model_result_and_matching_stamp(self) -> None:
        text = run_text("run", [20])
        for bad in (text.partition("MODELS_LATE")[0], text.replace("MODELS_LATE", "ignored"),
                    text.replace("STAMP run end", "STAMP other end")):
            self.assertEqual(self.record(bad), 1)
            self.assertFalse(os.path.exists(self.table))

    def test_wrong_totals_and_missing_or_impossible_counts_are_rejected(self) -> None:
        text = run_text("run", [20])
        legs, total = text.split("TOUR run leg=total")
        for bad in (total.replace("walking_fps=30 walk_frames=60", "walking_fps=45 walk_frames=90"),
                    total.replace("walking_fps=30 walk_frames=60 walk_s=2", "walking_fps=20 walk_frames=60 walk_s=3")):
            self.assertEqual(self.record(legs + "TOUR run leg=total" + bad), 1)
        for key in ("stay_filling", "settle_frames"):
            self.assertEqual(self.record(text.replace(key, "absent")), 1)
        self.assertEqual(self.record(text.replace("stay_filling=120", "stay_filling=251")), 1)

    def test_overrun_must_include_final_step_frame_and_matching_span(self) -> None:
        text = run_text("slow", [20]).replace('"rooms": 1', '"rooms": 1, "step_s": 0.0001')
        text = text.replace("move_usec=915", "move_usec=300000")
        text = text.replace("walking_fps=30 walk_frames=60 walk_s=2", "walking_fps=2.5 walk_frames=1 walk_s=0.4")
        for bad in (text.replace("walking_fps=2.5 walk_frames=1", "walking_fps=0 walk_frames=0"),
                    text.replace("TOUR_STEP slow leg=leg0", "TOUR_STEP slow leg=other"),
                    text.replace("TOUR_STEP", "ignored"), text.replace("step=1 ", "step=2 "),
                    text.replace("move_own_usec=12", "move_own_usec=400000")):
            self.assertEqual(self.record(bad), 1)
        self.assertEqual(self.record(text), 0)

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
        args = SimpleNamespace(run=path, tour=tour_file(self.dir.name, run_text(label, [20.0], warm)), legs="", commit="c",
                               machine="m", mode="gpu", preset="laptop", caches=caches,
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

    def test_a_rise_from_zero_is_worse(self) -> None:
        self.add("nothing", [0, 0, 0], "aaa")
        self.add("still_nothing", [0, 0, 0], "bbb")
        self.add("something", [5, 5, 5], "ccc")
        self.assertEqual(self.verdicts("nothing", "something")["stay_median"], "worse")
        self.assertEqual(self.verdicts("nothing", "still_nothing")["stay_median"], "no matter")
        self.assertEqual(self.verdicts("something", "nothing")["stay_median"], "better")
        out = io.StringIO()
        with redirect_stdout(out):
            perf_tour.compare(SimpleNamespace(before="nothing", after="something", machine="", noise=5.0, table=self.table))
        line = next(line for line in out.getvalue().splitlines() if line.split()[0] == "stay_median")
        self.assertIn("0.00 ->       5.00  from zero", line)
        self.assertNotIn("%", line)

    def test_a_rise_from_zero_in_one_leg_asks_for_a_rerun(self) -> None:
        self.add("nothing", [0, 0, 0, 0, 0], "aaa")
        self.add("one_leg", [0, 0, 0, 0, 5], "bbb")
        self.assertEqual(self.verdicts("nothing", "one_leg")["stay_median"], "rerun")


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
                file.write(run_text("after", [9]).replace("owners=draw:500", "held_median=4.0 held_p99=20.0 held_worst=120.0 held_over15=3 held_over33=2 held_over100=1 owners=-"))
            args = SimpleNamespace(run=run, table=table, tour=tour_file(folder, run_text("after", [9])), legs="", commit="bbb",
                                   machine="m", mode="gpu", preset="full",
                                   caches="warm", method="forward_plus", display="cage")
            with redirect_stdout(io.StringIO()):
                self.assertEqual(perf_tour.add(args), 0)
            read = perf_tour.rows(perf_tour.Path(table))
            self.assertEqual(len(read), 3)
            self.assertEqual(read[0]["held_over100"], "")
            self.assertEqual(read[-1]["held_over100"], "1")
            with open(table) as file:
                self.assertEqual(file.read().count("| date |"), 1)
            self.assertIn("held_over100 |", perf_tour.Path(table).read_text().splitlines()[len(perf_tour.HEADER.splitlines())])


class PerfTourSteps(unittest.TestCase):
    def test_a_leg_without_its_row_is_refused(self) -> None:
        legs = [{"name": "a", "rooms": 0}, {"name": "b", "rooms": 0}]
        row = {"leg": "a", "steps": "0", "walk_frames": "0", "walk_s": "0"}
        total = dict(row, leg="total")
        with self.assertRaises(ValueError):
            perf_tour.check_steps([], legs, [row, total])


class PerfTourDelay(unittest.TestCase):
    def test_a_run_s_delay_columns_reach_the_table(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            table = os.path.join(folder, "results.md")
            run = os.path.join(folder, "after.txt")
            with open(run, "w") as file:
                file.write(run_text("after", [9]).replace("owners=draw:500", "send_n=4 send_median=0.2 send_p95=0.9 send_worst=1.5 send_late=0 show_n=30 show_median=6.0 show_p95=14.0 show_worst=41.0 owners=-"))
            args = SimpleNamespace(run=run, table=table, tour=tour_file(folder, run_text("after", [9])), legs="", commit="bbb",
                                   machine="m", mode="gpu", preset="full",
                                   caches="warm", method="forward_plus", display="cage")
            with redirect_stdout(io.StringIO()):
                self.assertEqual(perf_tour.add(args), 0)
            read = perf_tour.rows(perf_tour.Path(table))
            self.assertEqual((read[-1]["send_p95"], read[-1]["show_p95"], read[-1]["send_late"]), ("0.9", "14.0", "0"))


if __name__ == "__main__":
    unittest.main()
