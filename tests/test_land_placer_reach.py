# tier: fast
"""The land drawn from LandBake's levels decides nothing the patch already decided (PERF.15, the user 2026-12-07: "I
expected the complexity of the shader and esp. its branching to be reduced drastically"; 2026-12-08: near detail taken
from the patch, "Yes"). No function of the cover decision, the roads' surface and wear or the land's paint is reachable
from the fragment stage of a variant that places the levels: the producer writes what they decide into the levels once a
patch. Reachability is read as tools/shader_inputs.py reads a shader (includes and defines followed, Forward+ and
Compatibility).

    python3 -m pytest tests/test_land_placer_reach.py
"""
# guards: src/*.gdshader src/*.gdshaderinc tools/shader_inputs.py
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import shader_inputs as si  # noqa: E402
import gen_cover_codecs as gen  # noqa: E402

SHADERS = 'src/runtime/world/shaders/'
SHARED = 'src/shared/world/shaders/'
PLACERS = (SHADERS + 'world_terrain_sampled.gdshader', SHADERS + 'world_terrain_sampled_lit.gdshader')
DECIDERS = ('cover_ground.gdshaderinc', 'road_surface.gdshaderinc', 'road_wear.gdshaderinc', 'land_paint.gdshaderinc')


def reached_deciders(shader, family):
    code = si.preprocess(os.path.join(ROOT, shader), {}, family)
    reach = si.reachable(si.functions_of(code), ('fragment',))
    found = []
    for name in DECIDERS:
        for function in sorted(reach & si.defined_in(os.path.join(ROOT, SHARED + name))):
            found.append('%s (%s) reaches %s() of %s' % (shader, family, function, name))
    return found


def table_rows_read(shader, family):
    code = si.preprocess(os.path.join(ROOT, shader), {}, family)
    functions = si.functions_of(code)
    rows = set()
    for name in si.reachable(functions):
        rows.update(re.findall(r'cover_table\(\s*COVER_(\w+)_ROW\b', functions[name]))
        if re.search(r'cover_table\(\s*(?!COVER_\w+_ROW\b)', functions[name]):
            rows.add('a row not named by its constant, in %s()' % name)
    return rows


class ReachIsReadTheEngineWay(unittest.TestCase):
    def test_reach_follows_calls_and_not_unused_definitions(self):
        functions = si.functions_of(si.strip_comments(
            'float a() { return 1.0; }\nfloat b() { return a(); }\nfloat c() { return 2.0; }\n'
            'void fragment() { ALBEDO = vec3(b()); }'))
        self.assertEqual(si.reachable(functions, ('fragment',)), {'fragment', 'b', 'a'})

    def test_a_file_defines_its_functions_under_every_branch(self):
        path = os.path.join(ROOT, SHARED + 'land_near_codec.gdshaderinc')
        self.assertIn('land_near_read', si.defined_in(path))


class ThePlacerDecidesNothing(unittest.TestCase):
    def test_no_decision_of_the_patch_is_reachable_from_a_placer(self):
        found = []
        for shader in PLACERS:
            for family in si.FAMILIES:
                found.extend(reached_deciders(shader, family))
        self.assertEqual(found, [], '\n'.join(found))


class ThePlacerHoldsTheTablesItReads(unittest.TestCase):
    def test_a_placer_reads_only_the_tables_it_holds(self):
        found = []
        for shader in PLACERS:
            for family in si.FAMILIES:
                for row in sorted(table_rows_read(shader, family) - set(gen.HELD)):
                    found.append('%s (%s) reads the table %s, which the placer does not hold (tools/gen_cover_codecs.py HELD)'
                        % (shader, family, row))
        self.assertEqual(found, [], '\n'.join(found))


if __name__ == '__main__':
    unittest.main()
