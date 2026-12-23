# tier: fast
"""No shader variant declares more than 16 texture inputs on any renderer (ADR 0293, PERF.60; hardening plan S6:
macOS OpenGL lets a fragment shader read 16 textures on every Mac). tools/shader_inputs.py counts every `.gdshader` under src/
with its includes and defines, as Forward+ and as Compatibility, and for the variants code makes (tests/shader_inputs_ratchet.json
"variants"); the land's variants are shader files of their own, each with its saved material in data/render/shader_materials. The shaders over the rule today are exempt by name with their present count as a ceiling that may
only fall: the test fails when one rises, when an unlisted variant goes over, and when a ceiling stands above the present count.
Shaders under the limit are not recorded.

    python3 -m pytest tests/test_shader_inputs.py
    python3 tools/shader_inputs.py --lower-ratchet     # after lowering a count: writes the lower ceilings in
"""
# guards: src/*.gdshader src/*.gdshaderinc tools/shader_inputs.py tests/shader_inputs_ratchet.json data/render/shader_inputs.json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import shader_inputs as si  # noqa: E402

LIMIT_DATA = {'limit': 16, 'ceilings': {'a.gdshader::base::rd': 20}}


def row(shader, declared, variant='base', renderer='rd'):
    return {'shader': shader, 'variant': variant, 'renderer': renderer, 'declared': declared, 'used': declared}


class TheRule(unittest.TestCase):
    def test_a_new_shader_over_the_limit_fails_with_its_name_and_count(self):
        got = si.check([row('b.gdshader', 17), row('a.gdshader', 20)], LIMIT_DATA)
        self.assertEqual(len(got), 1)
        self.assertIn('b.gdshader::base::rd', got[0])
        self.assertIn('17', got[0])

    def test_a_listed_variant_that_gains_an_input_fails(self):
        self.assertEqual(len(si.check([row('a.gdshader', 21)], LIMIT_DATA)), 1)

    def test_a_listed_variant_that_loses_inputs_fails_until_its_ceiling_is_lowered(self):
        got = si.check([row('a.gdshader', 18)], LIMIT_DATA)
        self.assertEqual(len(got), 1)
        self.assertIn('lower it', got[0])

    def test_a_ceiling_for_a_variant_within_the_limit_or_gone_fails(self):
        self.assertEqual(len(si.check([row('a.gdshader', 12)], LIMIT_DATA)), 1)
        self.assertEqual(len(si.check([], LIMIT_DATA)), 1)

    def test_shaders_within_the_limit_pass_unrecorded(self):
        self.assertEqual(si.check([row('c.gdshader', 16), row('d.gdshader', 3)], {'limit': 16, 'ceilings': {}}), [])


class CountingReadsTheEngineWay(unittest.TestCase):
    def count(self, text, family='rd', defines=()):
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), '_shader_inputs_probe.gdshader')
        return si.analyse(si.preprocess_text(si.strip_comments(text), path, {name: '1' for name in defines}, family))

    def test_a_comment_hides_a_uniform_and_an_include_path_is_not_a_comment(self):
        self.assertEqual(si.strip_comments('// uniform sampler2D a;\nuniform sampler2D b;').strip(), 'uniform sampler2D b;')
        self.assertIn('res://x/y.gdshaderinc', si.strip_comments('#include "res://x/y.gdshaderinc" // note'))

    def test_defines_and_renderer_choose_the_declarations(self):
        text = ('#if CURRENT_RENDERER != RENDERER_COMPATIBILITY\nuniform sampler2D a;\n#else\nuniform sampler2D b;\n#endif\n'
                '#ifdef X\nuniform sampler2D arr[3];\n#endif\nvoid fragment() { COLOR = texture(a, UV); }')
        self.assertEqual(self.count(text, 'rd'), (1, 1))
        self.assertEqual(self.count(text, 'rd', ['X']), (4, 1))
        self.assertEqual(self.count(text, 'compatibility'), (1, 0))

    def test_used_follows_calls_from_the_entry_points(self):
        text = ('uniform sampler2D a;\nuniform sampler2D b;\nvec4 read() { return texture(a, vec2(0.0)); }\n'
                'vec4 dead() { return texture(b, vec2(0.0)); }\nvoid fragment() { ALBEDO = read().rgb; }')
        self.assertEqual(self.count(text), (2, 1))


class TheTree(unittest.TestCase):
    def test_every_shader_variant_holds_the_rule(self):
        data = si.load_data()
        problems = si.check(si.count_all(data), data)
        self.assertEqual(problems, [], '\n'.join(problems))

    def test_every_saved_shader_material_draws_a_counted_shader(self):
        counted = {row['shader'] for row in si.count_all(si.load_data())}
        drawn = set()
        for folder, _dirs, files in os.walk(os.path.join(ROOT, 'data', 'render', 'shader_materials')):
            for name in sorted(files):
                if name.endswith('.tres'):
                    with open(os.path.join(folder, name), encoding='utf-8') as handle:
                        drawn.update(re.findall(r'path="res://([^"]+\.gdshader)"', handle.read()))
        self.assertTrue(drawn)
        for shader in sorted(drawn):
            self.assertIn(shader, counted, '%s has a saved material; tools/shader_inputs.py must count it' % shader)

    def test_the_report_matches_the_present_base_counts(self):
        data = si.load_data()
        with open(si.REPORT, encoding='utf-8') as handle:
            present = handle.read()
        self.assertEqual(present, si.report_text(si.count_all(data)),
                         'data/render/shader_inputs.json is stale: run python3 tools/shader_inputs.py --write-report')

if __name__ == '__main__':
    unittest.main()
