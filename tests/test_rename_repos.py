"""tools/rename_repos.py on a scratch tree: what it rewrites (URLs, slugs, the sibling folders' names in current files),
what it leaves (history, closed records, dated lines, provenance's bare names, the internal name, the submodule path,
commit links), the skills' rename (--skills, FEAT.452), that a dry run writes nothing, that a second run finds nothing,
that a code patch that no longer fits stops --apply, that bake/shared/paths.py falls back to the old folder name, and the names
pass (--names, FEAT.441): every spelling, the moves (a submodule's too) and what it keeps."""
import contextlib
import importlib.util
import io
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
import unittest.mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import rename_repos  # noqa: E402

ADR = 'docs/adr/' + '0001-store.md'  # a made-up ADR of the scratch tree
MANUAL, HISTORY_DOC = 'docs/manual/' + 'a.md', 'docs/history/' + 'h.md'  # made-up docs of the scratch tree
MANUAL_B = 'docs/manual/' + 'b.md'
FILES = {
    'README.md': 'Store: https://github.com/lachupe/mume3d-store and [libs](https://github.com/lachupe/mume3d-libs.git).\n'
                 'Clone git@github.com:lachupe/mume3d.git; see https://github.com/lachupe/mume3d/commit/abc1234 and\n'
                 'https://github.com/lachupe/mume3d/pull/12. Studies go to ../mume3d-knowledge/proposals/.\n'
                 'Not lachupe/mume3d-captures, not the MMapper fork lachupe/MMapper.\n',
    'CHANGELOG.md': '- Moved to https://github.com/lachupe/mume3d-store\n',
    'docs/history/old.md': 'lachupe/mume3d-libs\n',
    ADR: 'The store lachupe/mume3d-store, beside as mume3d-store.\n',
    'docs/tasks/backlog/fixes/FIX.1.md': '---\nid: "FIX.1"\nstatus: "done"\n---\n# FIX.1 x\nlachupe/mume3d-store\n',
    'docs/tasks/backlog/fixes/FIX.2.md': '---\nid: "FIX.2"\nstatus: "open"\n---\n# FIX.2 y\n'
                                         'Clone lachupe/mume3d-store into mume3d-store.\n'
                                         '- 2026-11-30, the user: repository lachupe/mume3d-libs created\n',
    'docs/tasks/HANDOVER.md': 'lachupe/mume3d-store\n',
    'data/things/a.json': '{"study": "mume3d-knowledge/proposals/x.md", "url": "https://github.com/lachupe/mume3d-knowledge"}\n',
    'data/store.json': '{"_comment": "the store repository mume3d-store", "store": "https://github.com/lachupe/mume3d-store"}\n',
    'tools/x.py': "STORE = os.path.join(beside, 'mume3d-store')\n"
                  "LOCK = 'mume3d-store.lock'; SUMS = 'mume3d-store-sums.json'\n"
                  "LIBS = os.environ.get('MUME3D_LIBS_DIR') or 'external/mume3d-libs'  # mume3d stays\n"
                  "OLD = 'mume3d-store'  # rename_repos: keep\n",
    'tools/release/build.sh': 'RELEASE_REPOSITORY="${RELEASE_REPOSITORY:-lachupe/mume3d}"\nimage=mume3d-linux-builder\n',
    '.gitmodules': '[submodule "external/mume3d-libs"]\n\tpath = external/mume3d-libs\n'
                   '\turl = https://github.com/lachupe/mume3d-libs.git\n',
}


def run(*args):
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        code = rename_repos.main(list(args))
    return code, out.getvalue()


class RenameRepos(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.tmp)
        self.repo = os.path.join(self.tmp, 'mume3d')
        for path, text in FILES.items():
            self.write(path, text)
        os.makedirs(os.path.join(self.repo, 'bake', 'shared'))
        shutil.copy(os.path.join(ROOT, 'bake', 'shared', 'paths.py'), os.path.join(self.repo, 'bake', 'shared', 'paths.py'))
        subprocess.run(['git', 'init', '-q', self.repo], check=True)
        subprocess.run(['git', '-C', self.repo, 'add', '-A'], check=True)

    def write(self, path, text):
        full = os.path.join(self.repo, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, 'w', encoding='utf-8') as handle:
            handle.write(text)

    def read(self, path):
        with open(os.path.join(self.repo, path), encoding='utf-8') as handle:
            return handle.read()

    def test_dry_run_writes_nothing(self):
        code, out = run('--repo', self.repo)
        self.assertEqual(code, 0)
        self.assertIn('dry run', out)
        self.assertIn('README.md:1:', out)
        for path, text in FILES.items():
            self.assertEqual(self.read(path), text, path)

    def test_apply_rewrites_the_current_files_and_leaves_the_records(self):
        code, _ = run('--repo', self.repo, '--apply')
        self.assertEqual(code, 0)
        readme = self.read('README.md')
        for new in ('https://github.com/lachupe/indemma-store', 'https://github.com/lachupe/indemma-libs.git',
                    'git@github.com:lachupe/indemma.git', '../indemma-knowledge/proposals/'):
            self.assertIn(new, readme)
        for kept in ('lachupe/mume3d/commit/abc1234', 'lachupe/mume3d/pull/12', 'lachupe/mume3d-captures',
                     'lachupe/MMapper'):
            self.assertIn(kept, readme)
        for path in ('CHANGELOG.md', 'docs/history/old.md', ADR,
                     'docs/tasks/backlog/fixes/FIX.1.md', 'docs/tasks/HANDOVER.md'):
            self.assertEqual(self.read(path), FILES[path], path)
        fix2 = self.read('docs/tasks/backlog/fixes/FIX.2.md')
        self.assertIn('Clone lachupe/indemma-store into mume3d-store.', fix2)  # an open record: slugs only
        self.assertIn('2026-11-30, the user: repository lachupe/mume3d-libs created', fix2)  # a dated line stays
        things = self.read('data/things/a.json')
        self.assertIn('"mume3d-knowledge/proposals/x.md"', things)
        self.assertIn('lachupe/indemma-knowledge', things)
        self.assertEqual(self.read('data/store.json'), '{"_comment": "the store repository indemma-store", '
                                                       '"store": "https://github.com/lachupe/indemma-store"}\n')
        code = self.read('tools/x.py')
        self.assertIn("os.path.join(beside, 'indemma-store')", code)
        for kept in ("'mume3d-store.lock'", "'mume3d-store-sums.json'", 'MUME3D_LIBS_DIR', "'external/mume3d-libs'",
                     "OLD = 'mume3d-store'  # rename_repos: keep", '# mume3d stays'):
            self.assertIn(kept, code)
        self.assertEqual(self.read('tools/release/build.sh'),
                         'RELEASE_REPOSITORY="${RELEASE_REPOSITORY:-lachupe/indemma}"\nimage=mume3d-linux-builder\n')
        modules = self.read('.gitmodules')
        self.assertIn('path = external/mume3d-libs', modules)
        self.assertIn('url = https://github.com/lachupe/indemma-libs.git', modules)
        # A second run finds nothing more to do.
        code, out = run('--repo', self.repo, '--quiet')
        self.assertEqual(code, 0)
        self.assertIn('0 files, 0 lines, 0 code patches', out)

    def test_the_game_name_and_the_mmapper_profile(self):
        run('--repo', self.repo, '--game', 'indemma-main', '--apply')
        self.assertIn('git@github.com:lachupe/indemma-main.git', self.read('README.md'))
        self.setUp()
        run('--repo', self.repo + ':mmapper', '--apply')
        self.assertIn('lachupe/indemma-libs.git', self.read('.gitmodules'))
        self.assertEqual(self.read('README.md'), FILES['README.md'])

    def test_a_patch_that_does_not_fit_stops_apply(self):
        self.write('tools/native_libs.py', "def core_dir():\n    return somewhere_else('mume3d-libs')\n")
        subprocess.run(['git', '-C', self.repo, 'add', '-A'], check=True)
        patch = [('tools/native_libs.py', "    return os.path.join(beside, 'indemma-libs')", 'x')]
        with unittest.mock.patch.object(rename_repos, 'CODE_PATCHES', patch):
            code, out = run('--repo', self.repo, '--apply')
        self.assertEqual(code, 3)
        self.assertIn('CODE PATCH DOES NOT FIT', out)
        self.assertEqual(self.read('README.md'), FILES['README.md'])
        names = [('game', 'tools/x.py', 'no such text', 'a text that is nowhere')]
        with unittest.mock.patch.object(rename_repos, 'NAMES_PATCHES', names):
            code, out = run('--repo', self.repo, '--names', '--apply')
        self.assertEqual(code, 3)
        self.assertIn('NAMES PATCH DOES NOT FIT', out)
        self.assertEqual(self.read('README.md'), FILES['README.md'])

    def test_patched_paths_fall_back_to_the_old_folder(self):
        run('--repo', self.repo, '--apply')
        spec = importlib.util.spec_from_file_location('patched_paths', os.path.join(self.repo, 'bake', 'shared', 'paths.py'))
        paths = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(paths)
        beside = os.path.join(self.tmp, 'beside')
        os.makedirs(os.path.join(beside, 'mume3d-store'))
        self.assertEqual(paths.sibling_checkout('indemma-store', beside), os.path.join(beside, 'mume3d-store'))
        os.makedirs(os.path.join(beside, 'indemma-store'))
        self.assertEqual(paths.sibling_checkout('indemma-store', beside), os.path.join(beside, 'indemma-store'))
        self.assertEqual(paths.sibling_checkout('indemma-libs', beside), os.path.join(beside, 'indemma-libs'))
        self.assertIn("sibling_checkout('indemma-store')", self.read('bake/shared/paths.py'))

    def test_skills_move_with_their_links_names_and_mentions(self):
        self.write('.claude/skills/mume3d-goals/SKILL.md', '---\nname: mume3d-goals\ndescription: x\n---\n'
                                                          'Then skill mume3d-goals-extra, not this one.\n')
        os.makedirs(os.path.join(self.repo, '.agents', 'skills'))
        os.symlink('../../.claude/skills/mume3d-goals', os.path.join(self.repo, '.agents', 'skills', 'mume3d-goals'))
        self.write(MANUAL, 'Use skill mume3d-goals (.claude/skills/mume3d-goals/SKILL.md) in mume3d-landing.\n'
                                       '- 2026-12-01: skill mume3d-goals said so.\n')
        self.write(HISTORY_DOC, 'skill mume3d-goals\n')
        self.write('docs/tasks/backlog/fixes/FIX.3.md', '---\nid: "FIX.3"\nstatus: "done"\n---\nskill mume3d-goals\n')
        self.write('docs/tasks/backlog/fixes/FIX.4.md', '---\nid: "FIX.4"\nstatus: "open"\n---\nskill mume3d-goals\n')
        outside = os.path.join(self.tmp, 'AGENTS.md')
        with open(outside, 'w', encoding='utf-8') as handle:
            handle.write('skill mume3d-goals; worktree mume3d-store\n')
        subprocess.run(['git', '-C', self.repo, 'add', '-A'], check=True)
        code, out = run('--repo', self.repo, '--skills', '--skills-also', outside)
        self.assertEqual(code, 0)
        self.assertIn('move: .claude/skills/mume3d-goals -> .claude/skills/indemma-goals', out)
        self.assertTrue(os.path.isdir(os.path.join(self.repo, '.claude', 'skills', 'mume3d-goals')))  # a dry run
        code, _ = run('--repo', self.repo, '--skills', '--skills-also', outside, '--apply')
        self.assertEqual(code, 0)
        self.assertFalse(os.path.exists(os.path.join(self.repo, '.claude', 'skills', 'mume3d-goals')))
        body = self.read('.claude/skills/indemma-goals/SKILL.md')
        self.assertIn('name: indemma-goals\n', body)
        self.assertIn('skill mume3d-goals-extra', body)  # no skill folder of that name: left
        link = os.path.join(self.repo, '.agents', 'skills', 'indemma-goals')
        self.assertEqual(os.readlink(link), '../../.claude/skills/indemma-goals')
        self.assertTrue(os.path.isfile(os.path.join(link, 'SKILL.md')))
        self.assertEqual(self.read(MANUAL),
                         'Use skill indemma-goals (.claude/skills/indemma-goals/SKILL.md) in mume3d-landing.\n'
                         '- 2026-12-01: skill indemma-goals said so.\n')
        self.assertEqual(self.read(HISTORY_DOC), 'skill mume3d-goals\n')
        self.assertIn('skill mume3d-goals', self.read('docs/tasks/backlog/fixes/FIX.3.md'))
        self.assertIn('skill indemma-goals', self.read('docs/tasks/backlog/fixes/FIX.4.md'))
        with open(outside, encoding='utf-8') as handle:
            self.assertEqual(handle.read(), 'skill indemma-goals; worktree mume3d-store\n')
        staged = subprocess.run(['git', '-C', self.repo, 'diff', '--cached', '--name-status'], capture_output=True,
                                text=True).stdout
        self.assertIn('.agents/skills/indemma-goals', staged)
        code, out = run('--repo', self.repo, '--skills', '--quiet')
        self.assertIn('1 skills, 0 moves, 0 files, 0 lines', out)
        with open(outside, 'w', encoding='utf-8') as handle:  # another machine's file, after the checkout moved
            handle.write('skill mume3d-goals\n')
        run('--repo', self.repo, '--skills', '--skills-also', outside, '--apply')
        with open(outside, encoding='utf-8') as handle:
            self.assertEqual(handle.read(), 'skill indemma-goals\n')

    def test_names_rewrite_every_spelling_and_keep_history_services_and_fallbacks(self):
        """--names (FEAT.441): the product name in prose (Indemma), paths and values (indemma), variables (INDEMMA_),
        file names (git mv); Cloudflare, old commit links, MMapper's branch, kept lines and files, history unchanged."""
        self.write('src/ui.gd', 'title.text = ("Starting mume3d · %d %%")\nconst ENV: String = "MUME3D_FAST_ROOMS"\n'
                                'var preset: String = "mume3d"\nconst URL = "https://mume3d-finds.mume3d.workers.dev"\n'
                                'tell("sent to the mume3d project.")\n# mume3d\'s own map; Mume3D and MUME3D text\n')
        self.write(MANUAL_B, 'Run `./run.sh` in `mume/mume3d/` (MMapper branch `mume3d`, MMAPPER_BRANCH:-mume3d)'
                                       '; see https://github.com/lachupe/mume3d/commit/abc1234.\n')
        self.write('docs/tasks/backlog/fixes/FIX.5.md', '---\nid: "FIX.5"\nstatus: "open"\n---\n'
                                                       'The mume3d window.\n- 2026-11-30, the user: "mume3d" said.\n')
        self.write('data/profiles/presets/mume3d.txt', '# The mume3d preset\n')
        self.write('tools/keep.sh', '# rename_repos: keep-file\nold=mume3d\n')
        self.write('services/w/wrangler.toml', 'name = "mume3d-finds"\nbucket_name = "mume3d-request-pictures"\n')
        subprocess.run(['git', '-C', self.repo, 'add', '-A'], check=True)
        code, out = run('--repo', self.repo, '--names')
        self.assertEqual(code, 0)
        self.assertIn('move: data/profiles/presets/mume3d.txt -> data/profiles/presets/indemma.txt', out)
        self.assertIn('what stays mume3d on purpose', out)
        self.assertTrue(os.path.exists(os.path.join(self.repo, 'data/profiles/presets/mume3d.txt')))  # a dry run
        code, out = run('--repo', self.repo, '--names', '--apply')
        self.assertEqual(code, 0)
        self.assertEqual(self.read('src/ui.gd'),
                         'title.text = ("Starting Indemma · %d %%")\nconst ENV: String = "INDEMMA_FAST_ROOMS"\n'
                         'var preset: String = "indemma"\nconst URL = "https://mume3d-finds.mume3d.workers.dev"\n'
                         'tell("sent to the Indemma project.")\n# Indemma\'s own map; Indemma and Indemma text\n')
        self.assertEqual(self.read(MANUAL_B),
                         'Run `./run.sh` in `mume/indemma/` (MMapper branch `mume3d`, MMAPPER_BRANCH:-mume3d)'
                         '; see https://github.com/lachupe/mume3d/commit/abc1234.\n')
        fix5 = self.read('docs/tasks/backlog/fixes/FIX.5.md')
        self.assertIn('The Indemma window.', fix5)
        self.assertIn('- 2026-11-30, the user: "mume3d" said.', fix5)  # a dated line: the record of that day
        self.assertEqual(self.read('data/profiles/presets/indemma.txt'), '# The Indemma preset\n')
        self.assertFalse(os.path.exists(os.path.join(self.repo, 'data/profiles/presets/mume3d.txt')))
        self.assertEqual(self.read('tools/keep.sh'), '# rename_repos: keep-file\nold=mume3d\n')
        self.assertEqual(self.read('services/w/wrangler.toml'), 'name = "mume3d-finds"\nbucket_name = "mume3d-request-pictures"\n')
        self.assertIn("OLD = 'mume3d-store'  # rename_repos: keep", self.read('tools/x.py'))
        self.assertIn("LOCK = 'indemma-store.lock'", self.read('tools/x.py'))
        for path in ('CHANGELOG.md', 'docs/history/old.md', ADR, 'docs/tasks/backlog/fixes/FIX.1.md'):
            self.assertEqual(self.read(path), FILES[path], path)
        self.assertIn('path = external/indemma-libs', self.read('.gitmodules'))
        code, out = run('--repo', self.repo, '--names', '--quiet')  # a second run finds nothing more
        self.assertIn('(game, names): 0 files, 0 lines, 0 patches, 0 moves', out)

    def test_names_in_mmapper_move_the_submodule_and_keep_its_branch(self):
        mm = os.path.join(self.tmp, 'MMapper')
        os.makedirs(mm)
        subprocess.run(['git', 'init', '-q', mm], check=True)
        with open(os.path.join(mm, 'README.md'), 'w', encoding='utf-8') as handle:
            handle.write('Branch `mume3d` of lachupe/mume3d; [mume3d](https://github.com/lachupe/mume3d) talks to it.\n')
        with open(os.path.join(mm, '.gitmodules'), 'w', encoding='utf-8') as handle:
            handle.write(FILES['.gitmodules'])
        blob = subprocess.run(['git', '-C', mm, 'hash-object', '-w', '--stdin'], input='x', capture_output=True,
                              text=True, check=True).stdout.strip()
        subprocess.run(['git', '-C', mm, 'update-index', '--add', '--cacheinfo', '160000,' + blob + ',external/mume3d-libs'],
                       check=True)
        subprocess.run(['git', '-C', mm, 'add', 'README.md', '.gitmodules'], check=True)
        code, out = run('--repo', mm + ':mmapper', '--names', '--apply')
        self.assertEqual(code, 0, out)
        with open(os.path.join(mm, 'README.md'), encoding='utf-8') as handle:
            self.assertEqual(handle.read(), 'Branch `mume3d` of lachupe/mume3d; [Indemma](https://github.com/lachupe/indemma)'
                                            ' talks to it.\n')
        staged = subprocess.run(['git', '-C', mm, 'ls-files', '-s'], capture_output=True, text=True).stdout
        self.assertIn('160000 %s 0\texternal/indemma-libs' % blob, staged)
        with open(os.path.join(mm, '.gitmodules'), encoding='utf-8') as handle:
            modules = handle.read()
        self.assertIn('[submodule "external/indemma-libs"]', modules)
        self.assertIn('path = external/indemma-libs', modules)
        self.assertIn('url = https://github.com/lachupe/indemma-libs.git', modules)



if __name__ == '__main__':
    unittest.main()
