"""Claude discovers all grouped procedures and Codex discovers the index alone.

    python3 -m unittest tests.test_agent_skills
"""
# guards: skills/* .claude/skills/* .agents/skills/* tools/agent_types.py
import os
import re
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import agent_types

BODIES = {name: str(path) for name, path in agent_types.skill_bodies(Path(ROOT)).items()}


class AgentSkills(unittest.TestCase):
    def test_generated_links_match_the_discovery_policy(self):
        self.assertTrue(BODIES)
        self.assertEqual(agent_types.link_problems(Path(ROOT)), [], 'run tools/agent_types.py')

    def test_each_link_is_relative_and_reaches_the_body(self):
        for folder, names in (('.claude/skills', set(BODIES)), ('.agents/skills', {'indemma-index'})):
            self.assertEqual(set(os.listdir(os.path.join(ROOT, folder))), names)
            for name in names:
                path = Path(ROOT, folder, name)
                with self.subTest(path=path):
                    self.assertFalse(os.path.isabs(os.readlink(path)))
                    self.assertEqual(path.resolve(), Path(BODIES[name]))
                    self.assertTrue((path / 'SKILL.md').is_file())

    def test_each_body_has_front_matter_a_standard_yaml_parser_reads(self):
        """`name` equal to its folder and a non-empty `description`, read by a standard YAML parser where one is installed.
        A plain scalar with ": " in it is not YAML (10 of 22 descriptions were, 2026-11-28): write it as a folded `>-` block."""
        try:
            import yaml
        except ImportError:
            yaml = None
        for name, body in BODIES.items():
            with self.subTest(name=name):
                text = open(os.path.join(body, 'SKILL.md'), encoding='utf-8').read()
                head = re.match(r'---\n(.*?)\n---\n', text, re.S)
                self.assertTrue(head, 'no front matter')
                for line in head.group(1).splitlines():
                    if re.match(r'\w+: ', line):
                        key, value = line.split(': ', 1)
                        self.assertFalse(': ' in value and value[0] not in '>|"\'', '%s: a plain value with ": "' % key)
                if yaml:
                    meta = yaml.safe_load(head.group(1))
                    self.assertEqual(meta.get('name'), name)
                    self.assertTrue(str(meta.get('description') or '').strip())
                else:
                    self.assertRegex(head.group(1), r'(?m)^name: %s$' % re.escape(name))
                    self.assertRegex(head.group(1), r'(?m)^description: \S')

    def test_every_skill_the_docs_name_has_a_folder(self):
        """A skill named in AGENTS.md, CLAUDE.md, the current docs or the skills (`skill indemma-x`, `Skills: indemma-x`,
        `.claude/skills/<name>`, `.agents/skills/<name>`, `skills/<group>/<name>`) has its folder: a rename (FEAT.452) or a retired skill leaves
        no dangling name. History records (docs/history, docs/adr, docs/archive, docs/tasks) may name old skills."""
        folders = set(BODIES)
        mention = re.compile(r'(?:\b[Ss]kills?:?\s+`?|\.(?:claude|agents)/skills/|\bskills/[a-z]+/)(indemma[a-z0-9]+(?:-[a-z0-9]+)*)')
        texts = [os.path.join(ROOT, n) for n in ('AGENTS.md', 'CLAUDE.md')]
        for top in (os.path.join(ROOT, 'docs'), os.path.join(ROOT, agent_types.SKILLS)):
            for folder, dirs, files in os.walk(top):
                rel = os.path.relpath(folder, ROOT).replace(os.sep, '/') + '/'
                if rel.startswith(('docs/history/', 'docs/adr/', 'docs/archive/', 'docs/tasks/')):
                    dirs[:] = []
                    continue
                texts += [os.path.join(folder, f) for f in files if f.endswith('.md')]
        dangling = set()
        for path in texts:
            if not os.path.isfile(path):
                continue
            with open(path, encoding='utf-8', errors='replace') as handle:
                for name in mention.findall(handle.read()):
                    if name not in folders:
                        dangling.add('%s: %s' % (os.path.relpath(path, ROOT), name))
        self.assertFalse(sorted(dangling), 'a skill named with no folder: rename the mention or add the skill')


class OnDemand(unittest.TestCase):
    """ADR 0412: skills load only when a job needs one. Each skill keeps its description out of the starting context,
    and the skill index names every skill once under a group."""

    def test_each_skill_is_hidden_from_the_starting_list(self):
        for name, body in BODIES.items():
            with self.subTest(name=name):
                text = open(os.path.join(body, 'SKILL.md'), encoding='utf-8').read()
                head = re.match(r'---\n(.*?)\n---\n', text, re.S).group(1)
                self.assertRegex(head, r'(?m)^disable-model-invocation: true$')

    def test_the_index_names_every_skill_once(self):
        folders = sorted(BODIES)
        text = open(os.path.join(ROOT, 'docs', 'agents', 'skills.md'), encoding='utf-8').read()
        listed = re.findall(r'(?m)^- (indemma-[a-z0-9-]+) — ', text)
        self.assertEqual(sorted(listed), folders)


class Links(unittest.TestCase):
    """tools/agent_types.py on a temporary tree: a missing link is made, a stale one removed, a real folder kept and
    reported, and a name in two groups refused."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        for name in ('indemma-one', 'indemma-two'):
            (self.root / 'skills/tickets' / name).mkdir(parents=True)
            (self.root / 'skills/tickets' / name / 'SKILL.md').write_text('---\nname: %s\n---\n' % name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_missing_links_are_reported_then_written(self):
        self.assertIn('.claude/skills/indemma-one: missing', agent_types.link_problems(self.root))
        agent_types.write_links(self.root)
        self.assertEqual(agent_types.link_problems(self.root), [])
        self.assertEqual(os.readlink(self.root / '.claude/skills/indemma-two'), '../../skills/tickets/indemma-two')

    def test_workspace_discovers_only_index_after_migrating_legacy_links(self):
        index = self.root / 'skills/session/indemma-index'
        index.mkdir(parents=True)
        (index / 'SKILL.md').write_text('index')
        discovery = self.root / '.agents/skills'
        discovery.mkdir(parents=True)
        legacy = discovery / 'indemma-one'
        legacy.symlink_to('../../skills/tickets/indemma-one')
        workspace = self.root / 'workspace'
        workspace.mkdir()
        (workspace / 'skills').symlink_to(discovery)
        self.assertTrue(agent_types.link_problems(self.root))
        agent_types.write_links(self.root)
        self.assertEqual(list((workspace / 'skills').iterdir()), [workspace / 'skills/indemma-index'])
        self.assertEqual((workspace / 'skills/indemma-index/SKILL.md').read_text(), 'index')
        self.assertEqual(agent_types.write_links(self.root), [])
        self.assertTrue((self.root / '.claude/skills/indemma-one/SKILL.md').is_file())

    def test_a_stale_link_is_reported_and_removed(self):
        agent_types.write_links(self.root)
        (self.root / '.claude/skills/indemma-gone').symlink_to('../../skills/tickets/indemma-gone')
        self.assertIn('.claude/skills/indemma-gone: no skill in skills/', agent_types.link_problems(self.root))
        self.assertIn('removed .claude/skills/indemma-gone', agent_types.write_links(self.root))
        self.assertEqual(agent_types.link_problems(self.root), [])

    def test_a_moved_skill_is_relinked(self):
        agent_types.write_links(self.root)
        (self.root / 'skills/research').mkdir()
        (self.root / 'skills/tickets/indemma-one').rename(self.root / 'skills/research/indemma-one')
        self.assertTrue(agent_types.link_problems(self.root))
        agent_types.write_links(self.root)
        self.assertEqual(agent_types.link_problems(self.root), [])
        self.assertTrue((self.root / '.claude/skills/indemma-one/SKILL.md').is_file())

    def test_a_copy_is_reported_and_kept(self):
        (self.root / '.claude/skills/indemma-one').mkdir(parents=True)
        self.assertIn('.claude/skills/indemma-one: a real folder, not a link (one body only, in skills/)',
                      agent_types.link_problems(self.root))
        agent_types.write_links(self.root)
        self.assertTrue((self.root / '.claude/skills/indemma-one').is_dir())
        self.assertFalse((self.root / '.claude/skills/indemma-one').is_symlink())

    def test_a_name_in_two_groups_is_refused(self):
        (self.root / 'skills/research/indemma-one').mkdir(parents=True)
        (self.root / 'skills/research/indemma-one/SKILL.md').write_text('x')
        with self.assertRaises(ValueError):
            agent_types.skill_bodies(self.root)


if __name__ == '__main__':
    unittest.main()
