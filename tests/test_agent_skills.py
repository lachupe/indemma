"""One skill body, two discovery paths: Claude Code reads `.claude/skills/<name>/SKILL.md`, Codex reads `.agents/skills/<name>/`
(Codex 0.163 found 0 repo skills under .claude/skills; the Codex organisation review, 2026-11-28). Every `.agents/skills/<name>`
is a relative link to `../../.claude/skills/<name>`, the two lists are the same, and each body has the front matter both read
(`name` equal to its folder, a `description`). A new skill needs its link: `ln -s ../../.claude/skills/NAME .agents/skills/NAME`.

    python3 -m unittest tests.test_agent_skills
"""
# guards: .claude/skills/* .agents/skills/*
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLAUDE = os.path.join(ROOT, '.claude', 'skills')
CODEX = os.path.join(ROOT, '.agents', 'skills')


class AgentSkills(unittest.TestCase):
    def test_both_paths_list_the_same_skills(self):
        claude = sorted(n for n in os.listdir(CLAUDE) if os.path.isdir(os.path.join(CLAUDE, n)))
        codex = sorted(os.listdir(CODEX))
        self.assertEqual(claude, codex, 'add or drop the link: ln -s ../../.claude/skills/NAME .agents/skills/NAME')

    def test_each_codex_entry_is_a_relative_link_to_the_one_body(self):
        for name in os.listdir(CODEX):
            path = os.path.join(CODEX, name)
            with self.subTest(name=name):
                self.assertTrue(os.path.islink(path), '%s is a copy, not a link: one body only' % path)
                self.assertEqual(os.readlink(path), '../../.claude/skills/' + name)
                self.assertTrue(os.path.isfile(os.path.join(path, 'SKILL.md')))

    def test_each_body_has_front_matter_a_standard_yaml_parser_reads(self):
        """`name` equal to its folder and a non-empty `description`, read by a standard YAML parser where one is installed.
        A plain scalar with ": " in it is not YAML (10 of 22 descriptions were, 2026-11-28): write it as a folded `>-` block."""
        try:
            import yaml
        except ImportError:
            yaml = None
        for name in os.listdir(CLAUDE):
            with self.subTest(name=name):
                text = open(os.path.join(CLAUDE, name, 'SKILL.md'), encoding='utf-8').read()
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
        `.claude/skills/<name>`, `.agents/skills/<name>`) has its folder: a rename (FEAT.452) or a retired skill leaves
        no dangling name. History records (docs/history, docs/adr, docs/archive, docs/tasks) may name old skills."""
        folders = set(n for n in os.listdir(CLAUDE) if os.path.isdir(os.path.join(CLAUDE, n)))
        mention = re.compile(r'(?:\b[Ss]kills?:?\s+`?|\.(?:claude|agents)/skills/)((?:indemma|indemma)-[a-z0-9]+(?:-[a-z0-9]+)*)')
        texts = [os.path.join(ROOT, n) for n in ('AGENTS.md', 'CLAUDE.md')]
        for top in (os.path.join(ROOT, 'docs'), CLAUDE):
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



if __name__ == '__main__':
    unittest.main()


class OnDemand(unittest.TestCase):
    """ADR 0412: skills load only when a job needs one. Each skill keeps its description out of the starting context,
    and the skill index names every skill once under a group."""

    def test_each_skill_is_hidden_from_the_starting_list(self):
        for name in os.listdir(CLAUDE):
            with self.subTest(name=name):
                text = open(os.path.join(CLAUDE, name, 'SKILL.md'), encoding='utf-8').read()
                head = re.match(r'---\n(.*?)\n---\n', text, re.S).group(1)
                self.assertRegex(head, r'(?m)^disable-model-invocation: true$')

    def test_the_index_names_every_skill_once(self):
        folders = sorted(n for n in os.listdir(CLAUDE) if os.path.isdir(os.path.join(CLAUDE, n)))
        text = open(os.path.join(ROOT, 'docs', 'agents', 'skills.md'), encoding='utf-8').read()
        listed = re.findall(r'(?m)^- (indemma-[a-z0-9-]+) — ', text)
        self.assertEqual(sorted(listed), folders)
