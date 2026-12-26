# tier: fast
import glob
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

from bake.land_inputs import land_inputs
from bake.surface import land_table  # noqa: E402
import shader_inputs  # noqa: E402

BINDER = "src/shared/map/land_bind.gd"
SURFACE = "src/shared/map/world_surface.gd"
PRODUCER = "bake/land_painter/world_terrain_bake.gdshader"
PAINTER = "bake/steps/land_painter_bind.gd"
RING = {"spacing", "coarse", "ring_half", "skirt_depth", "split_on"}
WINDOW = {"world_near", "near_rect", "near_cuts_on"}
OTHERS = {
    "bake/steps/land_painter_bind.gd": "the bake painter's own binder, for the painter in bake/land_painter/",
    "src/shared/map/world_surface.gd": "WorldSurface.bind and bind_faces, which LandBind.surface and LandBind.land call",
    "src/runtime/world/horizon_view.gd": "the horizon's own shader, its own base",
    "src/runtime/world/instance_surround.gd": "the instances' land shift of their own origin",
}
SETS = re.compile(r'set_shader_parameter\(\s*"(\w+)"')


def text(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return handle.read()


def binder_names():
    return set(SETS.findall(text(BINDER))) | set(SETS.findall(text(SURFACE))) | set(SETS.findall(text(PAINTER))) | set(land_table.GROUND_MAPS)


def shader_inputs_reach():
    from bake.shared import manifest
    return manifest.shader_reach(PRODUCER)


def producer_uniforms(shader=PRODUCER):
    code = shader_inputs.preprocess(shader, {}, "rd")
    functions = shader_inputs.functions_of(code)
    words = set()
    for name in shader_inputs.reachable(functions):
        words.update(re.findall(r"[A-Za-z_]\w*", functions[name]))
    found = set()
    for head, body in shader_inputs.top_level(code):
        match = re.search(r"\buniform\s+\w+\s+(\w+)", " ".join(head.split())) if body is None else None
        if match and match.group(1) in words:
            found.add(match.group(1))
    return found


class LandBindRules(unittest.TestCase):
    def test_every_producer_input_is_bound_pinned_or_left(self):
        known = (binder_names() | set(land_table.FAR_SET) | set(land_table.BAKE_SET) | set(land_table.FAR_TILE)
                 | set(land_table.FAR_UNBOUND) | set(land_table.FAR_GLOBALS) | set(land_inputs.PALETTE) | {"bake_pass"})
        self.assertEqual(sorted(producer_uniforms() - known), [])

    def test_no_pin_overrides_a_bound_input(self):
        data = binder_names() - RING - WINDOW
        self.assertEqual(sorted(data & (set(land_table.FAR_SET) | set(land_table.BAKE_SET))), [])

    def test_only_the_binder_binds_the_land_inputs(self):
        data = binder_names() - RING - WINDOW
        found = []
        for folder in ("src", "bake", "tools"):
            for path in glob.glob(os.path.join(ROOT, folder, "**", "*.gd"), recursive=True):
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                if rel == BINDER or rel in OTHERS:
                    continue
                found += ["%s: %s" % (rel, name) for name in sorted(set(SETS.findall(text(rel))) & data)]
        self.assertEqual(found, [])

    def test_the_producer_reads_no_clock_of_its_own(self):
        found = [rel for rel in shader_inputs_reach() if re.search(r"\bTIME\b", shader_inputs.strip_comments(text(rel)))]
        self.assertEqual(found, [])

    def test_house_detail_writes_the_observed_level_to_the_renderer(self):
        body = text("src/runtime/render/map_lighting.gd").split("func set_house_detail(", 1)[1].split("\nfunc ", 1)[0]
        self.assertRegex(body, r'(?m)^\s*RenderingServer\.global_shader_parameter_set\(&"house_detail", level\)$')
        self.assertRegex(body, r'(?m)^\s*house_detail_hand\.call\(&"house_detail", level\)$')

    def test_the_game_sets_no_land_clock(self):
        unnamed = re.compile(r"""\bglobal_shader_parameter_set\w*\b(?!\s*\(\s*[&^]?(["'])\w+\1\s*,)""")
        named = {"src/shared/map/land_table.gd": 1}
        found = []
        for folder in ("src", "tools"):
            for path in glob.glob(os.path.join(ROOT, folder, "**", "*.gd"), recursive=True):
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                body = text(rel)
                if len(re.findall(r"\bland_clock\b", body)) > named.get(rel, 0):
                    found.append("%s: names land_clock beside the far pin" % rel)
                if unnamed.search(body):
                    found.append("%s: a shader global set by a name not written out" % rel)
                if "shader_globals/" in body:
                    found.append("%s: a shader global set through the project settings" % rel)
        self.assertEqual(found, [])

    def test_the_exceptions_still_exist(self):
        for rel in OTHERS:
            self.assertTrue(os.path.exists(os.path.join(ROOT, rel)), rel)


if __name__ == "__main__":
    unittest.main()
