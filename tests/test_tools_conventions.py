"""Tools conventions (ARCH.21): one command-line reader, one set of waits, one JSON reader, no map env var of its own."""
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT / "tools"
BAKE = ROOT / "bake"     # the bake's code (ARCH.22b: the package and the Godot steps moved there out of tools/), held to the same conventions


# The two map loaders of the steps came from src/map, not tools/ (BakeLoad reads the command line for the steps): the tools'
# conventions held for the four steps that were tools before, and still do; these two never were tools.
FROM_SRC = ("bake_answer.gd", "bake_load.gd", "bake_step.gd")


def sources(pattern):
    return [p for folder in (TOOLS, BAKE / "steps") for p in sorted(folder.glob(pattern)) if p.is_file() and p.name not in FROM_SRC]


def everywhere(pattern):
    return [p for folder in (TOOLS, BAKE) for p in sorted(folder.rglob(pattern)) if p.name not in FROM_SRC]


class ToolsConventionsTest(unittest.TestCase):
    def test_argument_is_headless_worlds_alone(self):
        found = [p.name for p in sources("*.gd") if re.search(r"^\s*(static )?func argument\(", p.read_text(encoding="utf-8"), re.M)]
        self.assertEqual(found, [])

    def test_no_tool_keeps_its_own_option_reader(self):
        found = [p.name for p in sources("*.gd") if re.search(r"^func option\(name: String, otherwise: String\)", p.read_text(encoding="utf-8"), re.M)]
        self.assertEqual(found, [])

    def test_no_tool_loops_over_the_command_line_by_hand(self):
        found = [str(p.relative_to(ROOT)) for p in everywhere("*.gd")
                 if p.name != "headless_world.gd"
                 and re.search(r"^\s*for \w+: String in OS\.get_cmdline_user_args\(\):", p.read_text(encoding="utf-8"), re.M)]
        self.assertEqual(found, [])

    def test_no_tool_extends_or_preloads_from_the_tests_folder(self):
        # a tool reads a fixture under tests/fixtures by path; its code and its test base are its own (tools/lib)
        found = [str(p.relative_to(ROOT)) for p in everywhere("*.gd")
                 if re.search(r"(extends|preload\()\s*\"res://tests/", p.read_text(encoding="utf-8"))]
        self.assertEqual(found, [])

    def test_the_world_scene_opens_through_headless_world(self):
        owner = TOOLS / "lib" / "headless_world.gd"
        found = [str(p.relative_to(ROOT)) for p in everywhere("*.gd")
                 if p != owner
                 and any(re.search(r"scenes/world\.tscn", line) for line in p.read_text(encoding="utf-8").splitlines()
                         if not line.lstrip().startswith("#"))]
        self.assertEqual(found, [])

    def test_python_tools_take_the_repo_root_from_store_paths(self):
        # the bake code list's files (planes_faces*, room_planes, world_bake, surface_bake) are BAKE.11's, untouched here
        bake = ("planes_faces", "room_planes", "world_bake", "surface_bake")
        found = [p.name for p in sources("*.py")
                 if not p.name.startswith(bake)
                 and re.search(r"^(ROOT|REPO|root) = (os\.path\.dirname\(os\.path\.dirname\(os\.path\.abspath\(__file__\)\)\)"
                               r"|Path\(__file__\)\.resolve\(\)\.parents\[1\])", p.read_text(encoding="utf-8"), re.M)]
        self.assertEqual(found, [])

    def test_subfolder_python_tools_take_the_repo_root_from_store_paths(self):
        found = [str(p.relative_to(ROOT)) for p in TOOLS.glob("*/*.py") if p.parent.name != "bake"  # the bake code list is BAKE.11/ARCH.26
                 if re.search(r"^ROOT = (os\.path\.dirname\(os\.path\.dirname\(os\.path\.dirname\(os\.path\.abspath\(__file__\)\)\)\)"
                              r"|os\.path\.normpath\(os\.path\.join\(os\.path\.dirname\(os\.path\.abspath\(__file__\)\), \"\.\.\", \"\.\.\"\)\)"
                              r"|pathlib\.Path\(__file__\)\.resolve\(\)\.parents\[2\])", p.read_text(encoding="utf-8"), re.M)]
        self.assertEqual(found, [])

    def test_load_average_and_the_window_wait_are_headless_worlds(self):
        found = [p.name for p in sources("*.gd") if re.search(r"^func load_average\(", p.read_text(encoding="utf-8"), re.M)]
        self.assertEqual(found, [])
        found = [p.name for p in sources("*.gd") if re.search(r"^func settle\(most: int\)", p.read_text(encoding="utf-8"), re.M)]
        self.assertEqual(found, [])

    def test_no_map_env_var_of_its_own(self):
        found = [str(p.relative_to(ROOT)) for p in everywhere("*.py") if "INDEMMA_MAP" in p.read_text(encoding="utf-8")]
        self.assertEqual(found, [])

    def test_no_literal_overlay_schema(self):
        found = [str(p.relative_to(ROOT)) for p in everywhere("*.py")
                 if p.name != "overlay_layer.py" and re.search(r"['\"]schema['\"]: 3\b", p.read_text(encoding="utf-8"))]
        self.assertEqual(found, [])

    def test_read_json_has_one_owner(self):
        found = [str(p.relative_to(ROOT)) for p in everywhere("*.py")
                 if re.search(r"^def read_json\(", p.read_text(encoding="utf-8"), re.M)]
        self.assertEqual(found, ["bake/shared/paths.py"])

    def test_a_script_that_names_its_client_to_a_server_holds_no_email_address(self):
        address = re.compile(r"[\w.%+-]+@[\w-]+(\.[\w-]+)*\.[a-z]{2,}", re.I)
        found = [str(p.relative_to(ROOT)) for pattern in ("*.py", "*.sh", "*.gd") for p in everywhere(pattern)
                 if re.search(r"user[-_ ]?agent", text := p.read_text(encoding="utf-8"), re.I) and address.search(text)]
        self.assertEqual(found, [])

    def test_json_loaders_named_load_json_do_not_swallow(self):
        # a local load_json wraps store_paths.read_json; none catches a bad file itself
        for p in everywhere("*.py"):
            text = p.read_text(encoding="utf-8")
            for body in re.findall(r"^def load_json\(.*?(?=^\S)", text, re.M | re.S):
                self.assertNotIn("except (OSError, ValueError)", body, p.name)


if __name__ == "__main__":
    unittest.main()


class MeasuringToolsRendererTest(unittest.TestCase):
    """PERF.46: a measuring tool measures the renderer players run: its default comes from tools/game_renderer.sh
    (project.godot), never a copy; --method= / --renderer= flags stay for a deliberate choice."""

    METHODS = r"(forward_plus|mobile|gl_compatibility|fp|gl)"
    MEASURING = ("perf_quick.sh", "perf_tour.sh", "batch_captures.sh")

    def test_no_measuring_tool_hard_codes_a_renderer_default(self):
        found = []
        for name in self.MEASURING:
            text = (TOOLS / name).read_text(encoding="utf-8")
            if re.search(r"^\s*(method|renderer)=\"" + self.METHODS + r"\"", text, re.M) or re.search(
                    r"\b(method|renderer)=\"" + self.METHODS + r"\"\s*(window|size|label|$)", text, re.M):
                found.append(name)
            if re.search(r"\bmethod=\"" + self.METHODS + r"\"", text):
                found.append(name)
        self.assertEqual(sorted(set(found)), [])

    def test_they_read_the_game_renderer(self):
        for name in self.MEASURING:
            self.assertIn("game_renderer.sh", (TOOLS / name).read_text(encoding="utf-8"), name)

    def test_game_renderer_reads_project_godot(self):
        import subprocess
        got = subprocess.run([str(TOOLS / "game_renderer.sh")], capture_output=True, text=True, check=True).stdout.strip()
        setting = re.search(r'^renderer/rendering_method="(.*)"$', (ROOT / "project.godot").read_text(encoding="utf-8"), re.M)
        self.assertEqual(got, setting.group(1))

    def test_perf_tour_names_its_renderer_on_the_first_line(self):
        text = (TOOLS / "perf_tour.sh").read_text(encoding="utf-8")
        self.assertRegex(text, r'echo "perf_tour: renderer ')
