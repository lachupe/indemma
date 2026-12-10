# tier: fast
import glob
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

from bake import land_inputs, land_table  # noqa: E402
import shader_inputs  # noqa: E402

BINDER = "src/shared/map/land_bind.gd"
HARNESS = "bake/steps/far_tiles.gd"
PRODUCER = "src/runtime/world/shaders/world_terrain_bake.gdshader"
RING = {"spacing", "coarse", "ring_half", "skirt_depth", "split_on"}
OTHERS = {
    "src/shared/map/world_surface.gd": "WorldSurface.bind and bind_faces, which LandBind.surface and LandBind.land call",
    "src/runtime/world/horizon_view.gd": "the horizon's own shader, its own base",
    "src/runtime/world/instance_surround.gd": "the instances' land shift of their own origin",
    "tools/slope_light_probe.gd": "a light probe on synthetic flat inputs, no shipped land",
}
SETS = re.compile(r'set_shader_parameter\(\s*"(\w+)"')


def text(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return handle.read()


def binder_names():
    block = re.search(r"const NAMES: PackedStringArray = \[(.*?)\]", text(BINDER), re.S).group(1)
    return set(re.findall(r'"(\w+)"', block))


def shader_inputs_reach():
    from bake import manifest
    return manifest.shader_reach(PRODUCER)


def producer_uniforms():
    code = shader_inputs.preprocess(PRODUCER, {}, "rd")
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
    def test_the_binder_names_what_it_binds(self):
        self.assertEqual(sorted(binder_names() ^ (set(SETS.findall(text(BINDER))) | {"world_height", "world_box", "world_faces", "faces_on"}
                                                  | {"gs_albedo_map", "gs_normal_map"})), [])

    def test_the_harness_sets_only_per_tile_names_itself(self):
        self.assertEqual(sorted(set(SETS.findall(text(HARNESS))) - set(land_table.FAR_TILE)), [])

    def test_every_producer_input_is_bound_pinned_or_left(self):
        known = (binder_names() | set(land_table.FAR_SET) | set(land_table.BAKE_SET) | set(land_table.FAR_TILE)
                 | set(land_table.FAR_UNBOUND) | set(land_table.FAR_GLOBALS) | set(land_inputs.PALETTE) | {"bake_pass"})
        self.assertEqual(sorted(producer_uniforms() - known), [])

    def test_no_pin_overrides_a_bound_input(self):
        data = binder_names() - RING
        self.assertEqual(sorted(data & (set(land_table.FAR_SET) | set(land_table.BAKE_SET))), [])

    def test_only_the_binder_binds_the_land_inputs(self):
        data = binder_names() - RING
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

    def test_the_far_key_holds_the_ground_pictures_the_binder_loads(self):
        loaded = set(re.findall(r'(?<!pre)load\("res://([^"]+)"\)', text(BINDER)))
        self.assertEqual(sorted(loaded), sorted(land_table.GROUND_PICTURES))

    def test_the_exceptions_still_exist(self):
        for rel in OTHERS:
            self.assertTrue(os.path.exists(os.path.join(ROOT, rel)), rel)


if __name__ == "__main__":
    unittest.main()
