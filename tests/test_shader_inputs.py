# tier: fast
"""No shader variant declares more than 16 texture inputs on any renderer (ADR 0293, PERF.60; hardening plan S6:
macOS OpenGL lets a fragment shader read 16 textures on every Mac). tools/shader_inputs.py counts every `.gdshader` under src/
with its includes and defines, as Forward+ and as Compatibility, and for the variants code makes (tests/shader_inputs_ratchet.json
"variants"); the land's variants are shader files of their own, each with its saved material in data/render/shader_materials. The shaders over the rule today are exempt by name with their present count as a ceiling that may
only fall: the test fails when one rises, when an unlisted variant goes over, and when a ceiling stands above the present count.
Shaders under the limit are not recorded.

An update compiles anew every entry whose text or includes changed, and it follows an #include also inside a false #ifdef (ADR 0561).
So an entry reaches no include that none of its variants and renderers reads (PERF.254): the entry that sets a switch
includes the code behind it. "idle_includes" of the data file names the edges left, include by include; the list only shrinks.

    python3 -m pytest tests/test_shader_inputs.py
    python3 tools/shader_inputs.py --lower-ratchet     # after lowering a count: writes the lower ceilings in
"""
# guards: src/*.gdshader src/*.gdshaderinc tools/shader_inputs.py tests/shader_inputs_ratchet.json data/render/shader_inputs.json
import os
import re
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import shader_inputs as si  # noqa: E402

LIMIT_DATA = {'limit': 16, 'ceilings': {'a.gdshader::base::rd': 20}}


def row(shader, declared, variant='base', renderer='rd'):
    return {'shader': shader, 'variant': variant, 'renderer': renderer, 'declared': declared, 'used': declared}


CONDITION = re.compile(r'\s*#\s*(?:if|ifdef|ifndef|elif|else|endif)\b')


def included_by(path):
    """Every file `path` includes, whatever its conditions say."""
    with open(os.path.join(si.ROOT, path), encoding='utf-8') as handle:
        text = '\n'.join(line for line in handle.read().split('\n') if not CONDITION.match(line))
    with mock.patch.object(si, 'preprocess', return_value='') as read:
        si.preprocess_text(text, path, {}, 'rd')
    return {os.path.relpath(call.args[0], si.ROOT) for call in read.call_args_list}


def followed(entry, graph):
    reach, todo = set(), [entry]
    while todo:
        path = todo.pop()
        if path not in graph:
            graph[path] = included_by(path)
        todo.extend(graph[path] - reach)
        reach |= graph[path]
    return reach


def read_by(entry, variants):
    """Every file the preprocessor opens for `entry` in any variant on any renderer."""
    reach = set()
    for defines in [[]] + [variant['defines'] for variant in variants]:
        for family in si.FAMILIES:
            with mock.patch.object(si, 'preprocess', wraps=si.preprocess) as read:
                si.preprocess(os.path.join(si.ROOT, entry), {name: '1' for name in defines}, family)
            reach.update(os.path.relpath(call.args[0], si.ROOT) for call in read.call_args_list[1:])
    return reach


def include_edges(entries, variants):
    """(idle, missed): the (include, entry) pairs followed but never read, and read but not followed."""
    graph, idle, missed = {}, set(), set()
    for entry in entries:
        follows, reads = followed(entry, graph), read_by(entry, variants.get(entry, []))
        idle.update((include, entry) for include in follows - reads)
        missed.update((include, entry) for include in reads - follows)
    return idle, missed


def idle_problems(idle, allowed):
    listed = {(include, entry) for include, entries in allowed.items() for entry in entries}
    return (['%s reaches %s, which no variant or renderer of it reads: include it from the entries that set its switch' % (entry, include)
             for include, entry in sorted(idle - listed)]
            + ['idle_includes lists %s for %s, which is no longer idle: remove it' % (include, entry)
               for include, entry in sorted(listed - idle)])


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


class IdleIncludes(unittest.TestCase):
    ENTRY = 'src/a.gdshader'

    def edges(self, files, variants=()):
        with tempfile.TemporaryDirectory() as root, mock.patch.object(si, 'ROOT', root):
            os.mkdir(os.path.join(root, 'src'))
            for name, text in files.items():
                with open(os.path.join(root, 'src', name), 'w', encoding='utf-8') as handle:
                    handle.write(re.sub(r'<(\w+)>', r'#include "res://src/\1.gdshaderinc"', text))
            idle, missed = include_edges(['src/' + name for name in files if name.endswith('.gdshader')], {self.ENTRY: list(variants)})
        self.assertEqual(missed, set())
        return {(os.path.basename(include).split('.')[0], os.path.basename(entry).split('.')[0]) for include, entry in idle}

    def test_a_disabled_include_is_idle_with_all_it_brings(self):
        files = {'a.gdshader': '<body>', 'body.gdshaderinc': '#ifdef X\n<extra>\n#endif', 'extra.gdshaderinc': '<deep>', 'deep.gdshaderinc': ''}
        self.assertEqual(self.edges(files), {('extra', 'a'), ('deep', 'a')})

    def test_a_shared_body_is_idle_only_for_the_entry_without_the_switch(self):
        files = {'a.gdshader': '#define X\n<body>', 'b.gdshader': '<body>', 'body.gdshaderinc': '#ifdef X\n<extra>\n#endif', 'extra.gdshaderinc': ''}
        self.assertEqual(self.edges(files), {('extra', 'b')})

    def test_moving_the_include_to_the_entry_that_sets_the_switch_clears_it(self):
        files = {'a.gdshader': '#define X\n<extra>\n<body>', 'b.gdshader': '<body>', 'body.gdshaderinc': '', 'extra.gdshaderinc': ''}
        self.assertEqual(self.edges(files), set())

    def test_an_include_also_read_another_way_is_not_idle(self):
        files = {'a.gdshader': '<body>\n<extra>', 'body.gdshaderinc': '#ifdef X\n<extra>\n#endif',
                 'extra.gdshaderinc': '#ifndef EXTRA\n#define EXTRA\n<deep>\n#endif', 'deep.gdshaderinc': ''}
        self.assertEqual(self.edges(files), set())

    def test_an_include_one_renderer_reads_is_not_idle(self):
        for name in si.RENDERER_NAMES:
            files = {'a.gdshader': '#if CURRENT_RENDERER == %s\n<extra>\n#endif' % name, 'extra.gdshaderinc': ''}
            self.assertEqual(self.edges(files), set(), name)

    def test_an_include_one_variant_reads_is_not_idle(self):
        files = {'a.gdshader': '#ifdef X\n<extra>\n#endif', 'extra.gdshaderinc': ''}
        self.assertEqual(self.edges(files, [{'name': 'x', 'defines': ['X']}]), set())

    def test_a_missing_file_behind_a_false_switch_still_fails(self):
        with self.assertRaises(FileNotFoundError):
            self.edges({'a.gdshader': '#ifdef X\n<gone>\n#endif'})

    def test_the_list_takes_no_new_edge_and_keeps_no_old_one(self):
        allowed = {'x.gdshaderinc': ['a.gdshader']}
        self.assertEqual(idle_problems({('x.gdshaderinc', 'a.gdshader')}, allowed), [])
        self.assertEqual(len(idle_problems({('x.gdshaderinc', 'a.gdshader'), ('x.gdshaderinc', 'b.gdshader')}, allowed)), 1)
        self.assertIn('remove it', idle_problems(set(), allowed)[0])


class TheTree(unittest.TestCase):
    def test_no_entry_reaches_an_include_it_never_reads(self):
        data = si.load_data()
        idle, missed = include_edges(si.shader_materials.tree_shader_files(si.ROOT), data['variants'])
        problems = idle_problems(idle, data['idle_includes'])
        self.assertEqual(problems, [], '\n'.join(problems))
        self.assertEqual(missed, set(), 'read, but an update does not follow it')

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
