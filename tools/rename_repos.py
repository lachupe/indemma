#!/usr/bin/env python3
"""Rewrite the repositories' GitHub names to the Indemma names (ADR 0192; the public-release move with fresh history,
runbook "Runbook: fresh public repos with indemma names" in the pre-public audit). Dry run unless --apply.

    python3 tools/rename_repos.py                      # dry run: every file and line it would change, and the counts
    python3 tools/rename_repos.py --game=indemma-main  # the game repository's new name, if not `indemma`
    python3 tools/rename_repos.py --siblings           # also MMapper (.gitmodules only), the libs, knowledge and store
    python3 tools/rename_repos.py --repo=PATH:PROFILE  # one more checkout (PROFILE game | mmapper | sibling)
    python3 tools/rename_repos.py --apply              # writes the changes (refused while a code patch does not fit)
    python3 tools/rename_repos.py --skills             # also the skills: .claude/skills/mume3d-X -> indemma-X (FEAT.452)
    python3 tools/rename_repos.py --skills --skills-also=FILE   # and a file outside the checkout (workspace AGENTS.md)
    python3 tools/rename_repos.py --names --siblings   # every other mume3d too (FEAT.441), with --skills; --show-kept

What it rewrites (NAME_MAP below):
- GitHub URLs and slugs, `lachupe/<old>` with or without https://github.com/ or git@github.com:, and .git. A link to
  one old commit, pull request or issue (`/commit/`, `/pull/`, `/issues/`, a `/blob/<sha>`) stays: only the archived
  old repository has it.
- In the current files (code, the current docs, the skills, data/store.json): the bare folder names mume3d-store,
  mume3d-libs and mume3d-knowledge; then CODE_PATCHES add the fallback to the old folder name, so a machine keeps
  working until it re-clones (bake/shared/paths.py sibling_checkout()).

What it leaves alone:
- the records of the past: docs/history/, CHANGELOG.md, docs/adr/ (ADRs are superseded, never rewritten), finished task
  records and everything else under docs/tasks/ but the open records (where only URLs and slugs change);
- the bare folder names in data provenance, studies and other dated records (only URLs and slugs change there);
- the internal name mume3d itself: paths, identifiers (MUME3D_LIBS_DIR), the executable, user://, the submodule
  path external/mume3d-libs, the store's lock and sums files (ADR 0192: each has its own ticket);
- any line holding `rename_repos: keep` or starting with a date (a dated entry), and this tool and its test.

--names (FEAT.441, the user 2026-12-01: "Do all at once"): after the repository pass, every remaining spelling of the
old name in the current files: the product's name in prose and the UI (Indemma), paths, values, folders and file names
(indemma), variables (MUME3D_X -> INDEMMA_X); the files with the old name in their path are moved (git mv; MMapper's
submodule external/mume3d-libs too). It implies --skills. What it keeps, and why, it prints (NAMES_KEPT). The fallbacks
to the old names (folders, variables, the user folder) are in the code already and marked `rename_repos: keep`. Without
--names the internal name stays as described above.

--skills (FEAT.452): git mv every .claude/skills/mume3d-<x> to indemma-<x> (and its .agents/skills link), and rewrite
`mume3d-<x>` for those folder names only, in every text file but the history (docs/history/, docs/adr/, docs/archive/,
docs/tasks/archive/, CHANGELOG.md), closed task records and lines holding `rename_repos: keep`. Dated lines in current
files are rewritten too: a skill name is a pointer, not a quote.
"""
import argparse
import os
import re
import subprocess
import sys
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
KEEP = 'rename_repos: keep'
# A line that starts with a date (`- 2026-11-30, the user: ...`) is a record of that day: left as it was.
DATED = re.compile(r'^\s*(?:[-*|]\s*)?\**\d{4}-\d{2}-\d{2}\b')

# --- NAME MAP: old repository (and folder) name -> new. The game's new name is --game (default `indemma`). ----------
OWNER = 'lachupe'
NAME_MAP = {
    'mume3d': None,                         # the game: --game
    'mume3d-store': 'indemma-store',        # private store (ADR 0193 may split it; add the new repos here)
    'mume3d-libs': 'indemma-libs',          # MMapper's libraries, the submodule of MMapper
    'mume3d-knowledge': 'indemma-knowledge',
}
GAME_NAMES = ('indemma', 'indemma-main')
SELF = ('tools/rename_repos.py', 'tests/test_rename_repos.py')

# --- Which files get which rules (the game repository) ----------------------------------------------------------------
HISTORY = ('docs/history/', 'docs/adr/', 'docs/archive/', 'CHANGELOG.md')
CODE_SUFFIXES = ('.py', '.sh', '.gd', '.cmake', '.h', '.hpp', '.c', '.cpp', '.conf', '.toml', '.cfg', '.ps1', '.bat',
                 '.yml', '.yaml', '.gitmodules', '.gitignore')
CODE_NAMES = ('CMakeLists.txt', 'Makefile', 'Dockerfile', 'map.conf', 'run.sh', 'run_core.sh')
CURRENT_DOCS = ('README.md', 'AGENTS.md', 'CLAUDE.md', 'CONTEXT.md', 'NOTICE.md', 'docs/setup.md', 'docs/manual/',
                'docs/current/', 'docs/contracts/', 'docs/decisions/', 'docs/plan/', 'docs/agent-workflow.md',
                'docs/COORDINATOR.md', 'docs/project-index.md', 'docs/README.md', 'docs/model-requests.md',
                '.claude/', '.agents/', 'native/README.md', 'data/store.json')
OPEN_STATUSES_NOT = ('"done"', '"superseded"')  # tools/task_index.py FINAL

# --- Code patches: added after the names are rewritten (so they are written against the new text). Each is
# (file, old text, new text); a patch whose new text is there already is skipped, one whose old text is missing in an
# existing file stops --apply (the file changed since: fit the patch by hand). ----------------------------------------
# The fallbacks to the old folder names are in the code already (bake/shared/paths.py sibling_checkout() and OLD_NAMES,
# tools/store.sh, tools/native_libs.py, tools/preview_bake.sh, tools/agent_cost.py, the readings tools; FEAT.441), so
# no file needs a patch on the day. A patch is (file, old text, new text), written against the rewritten text.
CODE_PATCHES = []


def names(game):
    return {old: (new or game) for old, new in NAME_MAP.items()}


def slug_rule(game):
    """`lachupe/<old>` as a URL or slug, not a link into one old commit, pull request or issue. A hyphen before it
    only counts as part of a longer word after a letter or digit, so a shell default `${VAR:-lachupe/mume3d}`
    (tools/release/build.sh's RELEASE_REPOSITORY, which launcher.cfg's base URL takes) is rewritten."""
    olds = '|'.join(re.escape(o) for o in sorted(NAME_MAP, key=len, reverse=True))
    pattern = re.compile(rf'(?<![\w.])(?<!\w-)((?:https?://|git@)?github\.com[/:])?{OWNER}/({olds})(?![\w-])'
                         rf'(?!/(?:commit|commits|pull|issues|compare)/)(?!/(?:blob|tree|raw)/[0-9a-f]{{7,40}}\b)')
    table = names(game)
    return pattern, lambda m: f'{m[1] or ""}{OWNER}/{table[m[2]]}'


def bare_rule(game):
    """The sibling folders' bare names; not the submodule path, not the store's lock and sums files."""
    olds = '|'.join(re.escape(o) for o in NAME_MAP if o != 'mume3d')
    pattern = re.compile(rf'(?<![\w-])(?<!external/)(?<!/src/)({olds})(?![\w-])(?!\.lock)')
    table = names(game)
    return pattern, lambda m: table[m[1]]


def task_is_open(text):
    head = text.split('\n---', 1)[0] if text.startswith('---\n') else ''
    status = re.search(r'^status:\s*(\S+)', head, re.M)
    return bool(status) and status[1] not in OPEN_STATUSES_NOT


def classify(path, profile, text, repo=''):
    """'full' (URLs, slugs and bare folder names), 'slug' (URLs and slugs only) or 'skip'."""
    if path in SELF:
        return 'skip'
    if profile == 'mmapper':
        return 'slug' if path == '.gitmodules' else 'skip'
    if profile == 'sibling':
        base = path.rsplit('/', 1)[-1]
        if '/' in path and os.path.isdir(os.path.join(repo, 'packs')):
            return 'skip'  # the store: below its top level every file is data/store.json's record (a pack's README too)
        if '/' not in path and (base in ('README.md', 'AGENTS.md', 'CLAUDE.md') or base in CODE_NAMES):
            return 'full'
        return 'slug'
    if path.startswith(HISTORY):
        return 'skip'
    if path.startswith('docs/tasks/'):
        is_record = re.fullmatch(r'docs/tasks/backlog/[^/]+/[A-Z]+\.\d+\.md', path)
        return 'slug' if is_record and task_is_open(text) else 'skip'
    base = path.rsplit('/', 1)[-1]
    if base.endswith(CODE_SUFFIXES) or base in CODE_NAMES or path.startswith(CURRENT_DOCS):
        return 'full'
    return 'slug'


def candidates(repo):
    """Tracked text files that name an old repository at all (git grep -I: binaries are left out)."""
    args = ['git', '-C', repo, 'grep', '-lI', '-F']
    for old in NAME_MAP:
        args += ['-e', old if old != 'mume3d' else f'{OWNER}/mume3d']
    out = subprocess.run(args, capture_output=True, text=True)
    return [p for p in out.stdout.splitlines() if p]


def rewrite_text(text, kind, game):
    """(new text, [(line number, old line, new line, the old names it replaced)]) for one file's text."""
    rules = [slug_rule(game)] + ([bare_rule(game)] if kind == 'full' else [])
    lines = text.split('\n')
    changes, out = [], []
    for number, line in enumerate(lines, 1):
        new, found = line, []
        if KEEP not in line and not DATED.match(line):
            for pattern, repl in rules:
                found += [m[m.lastindex] for m in pattern.finditer(new)]
                new = pattern.sub(repl, new)
        if new != line:
            changes.append((number, line, new, found))
        out.append(new)
    return '\n'.join(out), changes


def apply_patches(repo, texts, profile):
    """Apply CODE_PATCHES to `texts` {path: text} in place; returns (applied, missing) lists of (path, old)."""
    applied, missing = [], []
    if profile != 'game':
        return applied, missing
    for path, old, new in CODE_PATCHES:
        if path not in texts:
            full = os.path.join(repo, path)
            if not os.path.isfile(full):
                continue
            with open(full, encoding='utf-8', newline='') as handle:
                texts[path] = handle.read()
        text = texts[path]
        if new in text:
            continue  # applied before
        if old not in text:
            missing.append((path, old))
            continue
        texts[path] = text.replace(old, new, 1)
        applied.append((path, old))
    return applied, missing


def plan(repo, profile, game):
    """What would change in one checkout: {path: new text}, the line changes, the patches and the left-alone counts."""
    texts, originals, changes, left = {}, {}, {}, Counter()
    for path in candidates(repo):
        full = os.path.join(repo, path)
        if os.path.islink(full) or not os.path.isfile(full):
            continue
        with open(full, encoding='utf-8', errors='surrogateescape', newline='') as handle:
            text = handle.read()
        kind = classify(path, profile, text, repo)
        if kind == 'skip':
            left['history or out of scope'] += 1
            continue
        new, lines = rewrite_text(text, kind, game)
        if kind == 'slug' and bare_rule(game)[0].search(new):
            left['bare names in records (slugs only)'] += 1
        if lines:
            originals[path], texts[path], changes[path] = text, new, lines
    applied, missing = apply_patches(repo, texts, profile)
    for path, _ in applied:
        if path not in originals:
            with open(os.path.join(repo, path), encoding='utf-8', newline='') as handle:
                originals[path] = handle.read()
    touched = set(changes) | {path for path, _ in applied}
    texts = {path: text for path, text in texts.items() if path in touched}
    return {'texts': texts, 'originals': originals, 'changes': changes, 'applied': applied, 'missing': missing,
            'left': left}


def short(line, width=180):
    line = line.strip()
    return line if len(line) <= width else line[:width] + ' ...'


def kind_of(path):
    base = path.rsplit('/', 1)[-1]
    return '.' + base.rsplit('.', 1)[-1] if '.' in base[1:] else base


def report(repo, profile, result, show=True):
    by_name, by_type, lines = Counter(), Counter(), 0
    for path, changes in sorted(result['changes'].items()):
        for number, old, new, found in changes:
            lines += 1
            by_name.update(found)
            by_type[kind_of(path)] += 1
            if show:
                print(f'{path}:{number}:')
                print(f'  - {short(old)}')
                print(f'  + {short(new)}')
    for path, old in result['applied']:
        if show:
            print(f'{path}: code patch: {short(old, 100)}')
    for path, old in result['missing']:
        print(f'{path}: CODE PATCH DOES NOT FIT (the file changed; fit it by hand): {short(old, 100)}')
    print(f'== {repo} ({profile}): {len(result["texts"])} files, {lines} lines, {len(result["applied"])} code patches, '
          f'{len(result["missing"])} patches not fitting')
    print('   by old name: ' + (', '.join(f'{k} {v}' for k, v in by_name.most_common()) or 'none'))
    print('   by file type: ' + (', '.join(f'{k} {v}' for k, v in by_type.most_common()) or 'none'))
    for why, count in sorted(result['left'].items()):
        print(f'   left alone: {count} files ({why})')


def write(repo, result):
    for path, text in result['texts'].items():
        with open(os.path.join(repo, path), 'w', encoding='utf-8', errors='surrogateescape', newline='') as handle:
            handle.write(text)


def sibling_dirs(beside):
    """The other checkouts beside the game's, under their new folder name or else the old one."""
    found = []
    for old, profile in (('MMapper', 'mmapper'), ('mume3d-libs', 'libs'), ('mume3d-knowledge', 'sibling'),
                         ('mume3d-store', 'sibling')):
        for name in (NAME_MAP.get(old) or old, old):
            path = os.path.join(beside, name)
            if os.path.isdir(os.path.join(path, '.git')) or os.path.isfile(os.path.join(path, '.git')):
                found.append((path, profile))
                break
    return found


# --- Skills (FEAT.452): .claude/skills/mume3d-<x> -> indemma-<x>, its .agents/skills link, the `name:` line and every
# mention of a real skill's name in the current files. Worktree and repository names that are no skill folder
# (mume3d-landing, mume3d-store, ...) never match: only the folders' own names are in the pattern. ---------------------
SKILLS_DIR, CODEX_DIR = '.claude/skills', '.agents/skills'
SKILL_OLD, SKILL_NEW = 'mume3d-', 'indemma-'
SKILL_HISTORY = HISTORY + ('docs/tasks/archive/',)


def skill_names(repo):
    """The skills' old names: the folders still under the old prefix, and the old name of each folder already renamed
    (so --skills-also still rewrites a machine's memory files after the checkout moved)."""
    folder = os.path.join(repo, SKILLS_DIR)
    if not os.path.isdir(folder):
        return []
    found = [n for n in os.listdir(folder) if os.path.isfile(os.path.join(folder, n, 'SKILL.md'))]
    return sorted({n for n in found if n.startswith(SKILL_OLD)} |
                  {SKILL_OLD + n[len(SKILL_NEW):] for n in found if n.startswith(SKILL_NEW)})


def skill_rule(skills):
    """`mume3d-<skill>` for the given folder names only, as a whole name (not mume3d-<skill>-more)."""
    tails = '|'.join(re.escape(n[len(SKILL_OLD):]) for n in sorted(skills, key=len, reverse=True))
    pattern = re.compile(rf'(?<![\w-]){re.escape(SKILL_OLD)}({tails})(?![\w-])')
    return pattern, lambda m: SKILL_NEW + m[1]


def skill_classify(path, text):
    """'full' or 'skip': history records and closed task records keep the old names."""
    if path in SELF or path.startswith(SKILL_HISTORY):
        return 'skip'
    if re.fullmatch(r'docs/tasks/backlog/[^/]+/[A-Z]+\.\d+\.md', path) and not task_is_open(text):
        return 'skip'
    return 'full'


def skill_rewrite(text, rule):
    pattern, repl = rule
    lines, changes = text.split('\n'), []
    for number, line in enumerate(lines, 1):
        if KEEP in line:
            continue
        new = pattern.sub(repl, line)
        if new != line:
            changes.append((number, line, new, [m[0] for m in pattern.finditer(line)]))
            lines[number - 1] = new
    return '\n'.join(lines), changes


def skills_plan(repo, base_texts=None, also=()):
    """{texts, changes, moves, left, also}: the skill folders' moves and every mention's rewrite. `base_texts` are the
    repository pass's results for the same checkout, so the two passes chain; `also` are extra files outside the
    checkout (the workspace AGENTS.md, the agents' memory files), rewritten whole."""
    skills = skill_names(repo)
    result = {'texts': {}, 'changes': {}, 'moves': [], 'left': Counter(), 'also': {}, 'skills': skills}
    if not skills:
        return result
    rule = skill_rule(skills)
    args = ['git', '-C', repo, 'grep', '-lIE', rule[0].pattern.replace('(?<![\\w-])', '').replace('(?![\\w-])', '')]
    out = subprocess.run(args, capture_output=True, text=True).stdout.splitlines()
    for path in out:
        full = os.path.join(repo, path)
        if os.path.islink(full) or not os.path.isfile(full):
            continue
        text = (base_texts or {}).get(path)
        if text is None:
            with open(full, encoding='utf-8', errors='surrogateescape', newline='') as handle:
                text = handle.read()
        if skill_classify(path, text) == 'skip':
            result['left']['history or closed records'] += 1
            continue
        new, changes = skill_rewrite(text, rule)
        if changes:
            result['texts'][path], result['changes'][path] = new, changes
    for name in skills:
        if not os.path.isdir(os.path.join(repo, SKILLS_DIR, name)):
            continue  # moved before
        new = SKILL_NEW + name[len(SKILL_OLD):]
        result['moves'].append((f'{SKILLS_DIR}/{name}', f'{SKILLS_DIR}/{new}'))
        if os.path.islink(os.path.join(repo, CODEX_DIR, name)):
            result['moves'].append((f'{CODEX_DIR}/{name}', f'{CODEX_DIR}/{new}'))
    for path in also:
        if os.path.isfile(path):
            with open(path, encoding='utf-8', errors='surrogateescape', newline='') as handle:
                new, changes = skill_rewrite(handle.read(), rule)
            if changes:
                result['also'][path] = (new, changes)
    return result


def skills_report(repo, result, show=True):
    lines = sum(len(c) for c in result['changes'].values())
    mentions = Counter()
    for changes in list(result['changes'].values()) + [c for _, c in result['also'].values()]:
        for number, old, new, found in changes:
            mentions.update(found)
    if show:
        for old, new in result['moves']:
            print(f'move: {old} -> {new}')
        for path, changes in sorted(result['changes'].items()) + sorted(result['also'].items()):
            changes = changes[1] if isinstance(changes, tuple) else changes
            for number, old, new, _ in changes:
                print(f'{path}:{number}:')
                print(f'  - {short(old)}')
                print(f'  + {short(new)}')
    also_lines = sum(len(c) for _, c in result['also'].values())
    print(f'== {repo} (skills): {len(result["skills"])} skills, {len(result["moves"])} moves, '
          f'{len(result["texts"])} files, {lines} lines, {sum(mentions.values())} mentions; '
          f'outside the checkout: {len(result["also"])} files, {also_lines} lines')
    print('   by skill: ' + (', '.join(f'{k} {v}' for k, v in mentions.most_common()) or 'none'))
    for why, count in sorted(result['left'].items()):
        print(f'   left alone: {count} files ({why})')


def skills_write(repo, result):
    """The mentions first (paths still old), then the moves: git mv the folder and the Codex link, link repointed."""
    for path, text in result['texts'].items():
        with open(os.path.join(repo, path), 'w', encoding='utf-8', errors='surrogateescape', newline='') as handle:
            handle.write(text)
    for path, (text, _) in result['also'].items():
        with open(path, 'w', encoding='utf-8', errors='surrogateescape', newline='') as handle:
            handle.write(text)
    for old, new in result['moves']:
        subprocess.run(['git', '-C', repo, 'mv', old, new], check=True)
        if new.startswith(CODEX_DIR + '/'):
            link = os.path.join(repo, new)
            os.remove(link)
            os.symlink('../../' + SKILLS_DIR + '/' + new.rsplit('/', 1)[1], link)
            subprocess.run(['git', '-C', repo, 'add', new], check=True)


# --- Names (FEAT.441, the user 2026-12-01: "Do all at once. Less issues"): every remaining mume3d in the current files
# becomes indemma: the product name players see (Indemma, capitalised in prose and the UI), user folders and settings
# sections, release file names, identifiers, environment variables (MUME3D_X -> INDEMMA_X), the checkout and worktree
# folder names, file names (git mv). The fallbacks that let a machine keep working under the old names are already in
# the code (bake/shared/paths.py OLD_NAMES, tools/env_names.sh, UserDataMigration) and marked `rename_repos: keep`.
# What stays, and why, is NAMES_KEPT (printed with every run). ---------------------------------------------------------
NAMES_HISTORY = SKILL_HISTORY + ('docs/tasks/indemma-repos/', 'docs/reviews/', 'docs/perf/measurements/')
KEEP_FILE = 'rename_repos: keep-file'
DATED_FOLDER = re.compile(r'(^|/)[^/]*\d{4}-\d{2}-\d{2}[^/]*/')
NAMES_KEPT = [
    ('Cloudflare names (the deployed Worker and D1 database mume3d-finds, the R2 bucket mume3d-request-pictures, the '
     'account subdomain mume3d.workers.dev)', 'outside services: renaming them in text would point at nothing; the '
     'Worker, database and bucket keep their names until moved by hand on Cloudflare'),
    ('links into the old repository (github.com/lachupe/mume3d/commit/..., /pull/, /issues/, /blob/<sha>)',
     'only the archived old repository has them'),
    ("MMapper's branch `mume3d` (MMAPPER_BRANCH's default, `mume3d` alone in backticks, origin/mume3d, lachupe mume3d)",
     'a branch on GitHub; renaming it is a GitHub step of its own (push indemma, keep mume3d until every machine moved)'),
    ('lines marked `rename_repos: keep` and files marked `rename_repos: keep-file`',
     'the fallbacks to the old names (bake/shared/paths.py OLD_NAMES, tools/env_names.sh, UserDataMigration, the old folder '
     'probes in channel.sh, gem_shots.py, mapedit_batch.py, agent_cost.py, preview_bake.sh)'),
    ('history: CHANGELOG.md, docs/history/, docs/adr/, docs/archive/, docs/tasks/archive/, docs/reviews/, '
     'docs/perf/measurements/, closed task records, dated lines of task records, dated folders of the knowledge '
     'repository and the store', 'records of the past (the user, 2026-12-01: "Docs, the historic ones can stay as they are")'),
    ("the names of files kept (ADR 0170's and 0188's files, the dialogs UX review PDF in docs/reviews/) and the links "
     'to them', 'history files keep their names'),
    ('docs/tasks/indemma-repos/ (the runbook) and this tool with its test', 'they name the old names on purpose'),
    ("the bake's data inputs (bake/shared/manifest.py INPUTS and the data the Godot steps read: layout_hand.json's evidence, "
     "gems_hand.json, landmarks_hand.json, data/world/readings/ notes)", 'provenance text whose bytes are the bake key: '
     'renaming it would stale the bake for no change of the world; rename it in a landing that bakes anyway'),
]
CLOUDFLARE = r'mume3d-finds(?!-worker)|mume3d-request-pictures|(?<=\.)mume3d(?=\.workers\.dev)'
OLD_LINKS = (r'(?<=lachupe/)mume3d(?=/(?:commit|commits|pull|issues|compare)/|/(?:blob|tree|raw)/[0-9a-f]{7,40}\b)')
MMAPPER_BRANCH = (r'(?<=MMAPPER_BRANCH:-)mume3d|(?<=MMAPPER_BRANCH, default )mume3d'
                  # `mume3d` alone in backticks is the branch in this project's prose, unless it names the user folder
                  r"|(?<!folder \(`)(?<!folder `)(?<=`)mume3d(?=`)"
                  r'|(?<=lachupe )mume3d\b|(?<=origin/)mume3d(?![\w-])|(?<=%ci )mume3d\b')
# In MMapper and the libs, lachupe/mume3d is MMapper's branch on its remote, not the game's repository.
MMAPPER_REMOTE_BRANCH = r'(?<!github\.com/lachupe/)(?<=lachupe/)mume3d(?![\w-])'
# Explicit fixes after the rewrite, written against the new text: (profile, file, old, new[, 'optional']); an optional
# one is skipped where its text is not there (a sentence a later edit may have reworded), a plain one stops --apply.
NAMES_PATCHES = [
    ('game', 'src/runtime/launcher/launcher_window.gd', 'title.text = "indemma"', 'title.text = "Indemma"'),
    ('game', 'src/runtime/session/mume_link.gd', '"client": "indemma",', '"client": "Indemma",'),
    ('game', 'project.godot', 'config/name="MUME · Room Playground"', 'config/name="Indemma"'),
    ('game', 'NOTICE.md', 'Indemma (internal name: Indemma). Copyright', 'Indemma. Copyright', 'optional'),
    ('game', 'README.md', '`indemma.exe`; the files keep the working name\n   Indemma until they are renamed).',
     '`indemma.exe`).', 'optional'),
]


def names_rule(kept_tokens=(), profile='game'):
    """(pattern, replace) for every spelling of the old name, with the protected spans left as they are."""
    branch = [MMAPPER_REMOTE_BRANCH] if profile in ('mmapper', 'libs') else []
    protect = '|'.join([CLOUDFLARE, OLD_LINKS, MMAPPER_BRANCH] + branch + [re.escape(k) for k in kept_tokens])
    pattern = re.compile(rf'(?P<keep>{protect})|(?P<caps>MUME3D)(?P<under>_)?|(?P<mixed>Mume3[dD])|(?P<low>mume3[dD])')

    def repl(m):
        if m['keep']:
            return m['keep']
        if m['caps']:
            if m['under']:
                return 'INDEMMA_'
            return 'Indemma' if _prose(m.string, m.start(), m.end()) else 'INDEMMA'
        if m['mixed']:
            return 'Indemma'
        return 'Indemma' if m['low'] == 'mume3d' and _prose(m.string, m.start(), m.end()) else 'indemma'
    return pattern, repl


def _prose(line, start, end):
    """Whether the word at [start, end) stands as a word of a sentence, not in a path, name or quoted value."""
    before = line[start - 1] if start else ''
    after = line[end:end + 2]
    if before == '[' and after == '](':
        return True  # a Markdown link's words: [mume3d](https://...)
    if before and not (before.isspace() or before in '(*"\'>'):
        return False
    if after[:1] and not (after[:1].isspace() or after[:1] in ',;:)!?\'<"' or (after[:1] == '.' and not after[1:2].isalnum())):
        return False
    if before in '"\'' and after[:1] == before:
        return False  # "mume3d" or 'mume3d': a value
    if after[:1] == ':' and after[1:2] and not after[1:2].isspace():
        return False  # mume3d:x, a key
    return True


def bake_data():
    """The bake's data inputs and the data files the Godot steps read (bake/shared/manifest.py INPUTS, godot_reach()): their
    text is hashed by bytes, so a rename there would stale the bake for no change of the world. Folders end in `/`."""
    from bake.shared import manifest  # noqa: PLC0415 (the bake's own lists; numpy-free)
    from bake import bake_inputs  # noqa: PLC0415 (the bake's own lists; numpy-free)
    names = [p for p in bake_inputs.INPUTS if not p.endswith(('.gd', '.py'))]
    names += [p for p in manifest.godot_reach() if p.startswith('data/')]
    return tuple(sorted(set(names)))


def is_bake_data(path, data):
    return any(path == d or (d.endswith('/') and path.startswith(d)) or
               ('*' in d and re.fullmatch(re.escape(d).replace(r'\*', '[^/]*'), path)) for d in data)


def names_scope(path, profile, text, data=(), repo=''):
    """Whether the names pass rewrites this file of a checkout of this profile."""
    if path in SELF or KEEP_FILE in text[:2000]:
        return False
    if profile == 'game':
        if path.startswith(NAMES_HISTORY) or is_bake_data(path, data):
            return False
        if re.fullmatch(r'docs/tasks/backlog/[^/]+/[A-Z]+\.\d+\.md', path) and not task_is_open(text):
            return False
        return True
    if profile == 'mmapper':
        return not path.startswith('external/')
    if profile == 'libs':
        return path != 'mumecore/CORE-BACKEND.md'  # the record of the cut from MMapper
    # sibling (knowledge, store): the READMEs and the agent files outside the dated (history) folders; in the store only
    # its top-level files (a pack's README is part of the pack: data/store.json records its bytes)
    base = path.rsplit('/', 1)[-1]
    if os.path.isdir(os.path.join(repo, 'packs')) and '/' in path:
        return False
    return base in ('README.md', 'AGENTS.md', 'CLAUDE.md', 'INVENTORY.md') and not DATED_FOLDER.search(path)


def names_line_kept(path, line):
    return KEEP in line or (path.startswith('docs/tasks/') and DATED.match(line))


def names_moves(repo, profile):
    """(old path, new path) of every tracked path with the old name in it the pass renames (git mv); skills are --skills'."""
    files = subprocess.run(['git', '-C', repo, 'ls-files', '-s'], capture_output=True, text=True).stdout.splitlines()
    moves, kept = [], []
    for row in files:
        mode, _, rest = row.partition(' ')
        path = rest.split('\t', 1)[1]
        if not re.search('mume3d', path, re.I):
            continue
        if profile == 'mmapper':
            if mode == '160000' and path == 'external/mume3d-libs':
                moves.append((path, 'external/indemma-libs'))
            continue
        if path.startswith((SKILLS_DIR + '/', CODEX_DIR + '/')) or path in SELF:
            continue
        if profile == 'game' and path.startswith(NAMES_HISTORY):
            kept.append(path)
            continue
        if profile in ('sibling',):
            kept.append(path)
            continue
        new = path.replace('mume3d', 'indemma').replace('MUME3D', 'INDEMMA')
        moves.append((path, new))
    return moves, kept


def names_category(path, profile, old, new):
    """player-facing | user data | wire | internal, for the counts (a rough sort by file and line)."""
    low = old.lower()
    if profile == 'game' and path in ('src/runtime/session/mume_link.gd', 'src/runtime/session/quiet_read.gd') \
            and ('"client"' in old or 'ID_PREFIX' in old):
        return 'wire'
    if any(w in low for w in ('user://', 'custom_user_dir', '.local/share', '.config/', 'app_userdata', '[mume3d]',
                              '"mume3d/', 'auto_section', 'key_preset', 'presets', 'config/name')):
        return 'user data'
    code_line = not re.match(r'\s*(#|//|;|<!--|\*|"""|\'\'\')', old)
    if profile == 'game' and (path.startswith(('tools/release/', 'src/runtime/launcher/')) or path in (
            'export_presets.cfg', 'README.md', 'NOTICE.md', 'tools/make_boot_splash.py')):
        return 'player-facing'
    if profile == 'game' and path.startswith('src/') and path.endswith('.gd') and code_line and \
            re.search(r'"[^"]*mume3d[^"]*"', old, re.I) and not re.search(r'"MUME3D_', old):
        return 'player-facing'
    return 'internal'


def names_plan(repo, profile, base_texts=None):
    """{texts, changes, moves, kept_files, patches, missing, categories, left}: the names pass for one checkout, chained
    on the repository pass's texts (base_texts)."""
    moves, kept_files = names_moves(repo, profile)
    kept_tokens = sorted({os.path.splitext(p.rsplit('/', 1)[-1])[0] for p in kept_files if re.search('mume3d', p, re.I)},
                         key=len, reverse=True)
    rule = names_rule(kept_tokens, profile)
    result = {'texts': {}, 'changes': {}, 'moves': moves, 'kept_files': kept_files, 'patches': [], 'missing': [],
              'categories': Counter(), 'left': Counter(), 'remaining': [], 'bake_data': []}
    data = bake_data() if profile == 'game' else ()
    paths = subprocess.run(['git', '-C', repo, 'grep', '-lIi', 'mume3d'], capture_output=True, text=True).stdout.split('\n')
    for path in filter(None, paths):
        full = os.path.join(repo, path)
        if os.path.islink(full) or not os.path.isfile(full):
            continue
        text = (base_texts or {}).get(path)
        if text is None:
            with open(full, encoding='utf-8', errors='surrogateescape', newline='') as handle:
                text = handle.read()
        if profile == 'game' and is_bake_data(path, data):
            result['left']['bake inputs (their bytes are the bake key)'] += 1
            result['bake_data'].append(path)
            continue
        if not names_scope(path, profile, text, data, repo):
            result['left']['history, out of scope or keep-file'] += 1
            continue
        lines, changes = text.split('\n'), []
        for number, line in enumerate(lines, 1):
            if names_line_kept(path, line):
                if re.search('mume3d', line, re.I):
                    result['remaining'].append((path, number, line))
                continue
            new = rule[0].sub(rule[1], line)
            if new != line:
                changes.append((number, line, new, re.findall('mume3d', line, re.I)))
                result['categories'][names_category(path, profile, line, new)] += 1
                lines[number - 1] = new
            if re.search('mume3d', new, re.I):
                result['remaining'].append((path, number, new))
        if changes:
            result['texts'][path], result['changes'][path] = '\n'.join(lines), changes
    for where, path, old, new, *optional in NAMES_PATCHES:
        if where != profile:
            continue
        text = result['texts'].get(path)
        if text is None and os.path.isfile(os.path.join(repo, path)):
            with open(os.path.join(repo, path), encoding='utf-8', newline='') as handle:
                text = handle.read()
        if text is None or new in text:
            continue
        if old not in text:
            if not optional:
                result['missing'].append((path, old))
            continue
        result['texts'][path] = text.replace(old, new, 1)
        result['patches'].append((path, old))
        result['categories'][names_category(path, profile, old, new) if 'config/name' not in old else 'player-facing'] += 1
    result['categories']['files moved'] = len(moves)
    return result


def names_report(repo, profile, result, show=True):
    lines = sum(len(c) for c in result['changes'].values())
    if show:
        for old, new in result['moves']:
            print(f'move: {old} -> {new}')
        for path, changes in sorted(result['changes'].items()):
            for number, old, new, _ in changes:
                print(f'{path}:{number}:')
                print(f'  - {short(old)}')
                print(f'  + {short(new)}')
        for path, old in result['patches']:
            print(f'{path}: names patch: {short(old, 100)}')
    for path, old in result['missing']:
        print(f'{path}: NAMES PATCH DOES NOT FIT (the file changed; fit it by hand): {short(old, 100)}')
    print(f'== {repo} ({profile}, names): {len(result["texts"])} files, {lines} lines, {len(result["patches"])} patches, '
          f'{len(result["moves"])} moves')
    print('   by category: ' + ', '.join(f'{k} {v}' for k, v in sorted(result['categories'].items())))
    for why, count in sorted(result['left'].items()):
        print(f'   left alone: {count} files ({why})')
    print(f'   still naming mume3d after the pass, in the files it rewrites: {len(result["remaining"])} lines'
          + (' (--show-kept lists them)' if result['remaining'] else ''))


def names_write(repo, result):
    """The texts first (paths still old), then the moves (git mv; a submodule's gitlink moves with its .gitmodules)."""
    for path, text in result['texts'].items():
        with open(os.path.join(repo, path), 'w', encoding='utf-8', errors='surrogateescape', newline='') as handle:
            handle.write(text)
    for old, new in result['moves']:
        os.makedirs(os.path.dirname(os.path.join(repo, new)) or repo, exist_ok=True)
        entry = subprocess.run(['git', '-C', repo, 'ls-files', '-s', '--', old], capture_output=True, text=True,
                               check=True).stdout.split()
        if entry and entry[0] == '160000':  # a submodule: its gitlink moves in the index, its folder (if any) on disk
            subprocess.run(['git', '-C', repo, 'update-index', '--force-remove', old], check=True)
            subprocess.run(['git', '-C', repo, 'update-index', '--add', '--cacheinfo', f'160000,{entry[1]},{new}'],
                           check=True)
            if os.path.isdir(os.path.join(repo, old)) and not os.path.exists(os.path.join(repo, new)):
                os.rename(os.path.join(repo, old), os.path.join(repo, new))
            subprocess.run(['git', '-C', repo, 'add', '.gitmodules'], check=True)
            continue
        subprocess.run(['git', '-C', repo, 'mv', old, new], check=True)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('--apply', action='store_true', help='write the changes (default: dry run)')
    parser.add_argument('--game', default='indemma', choices=GAME_NAMES, help='the game repository\'s new name')
    parser.add_argument('--repo', action='append', default=[], help='PATH[:game|mmapper|libs|sibling] (default: this checkout)')
    parser.add_argument('--siblings', action='store_true', help='also MMapper, the libs, knowledge and store beside it')
    parser.add_argument('--quiet', action='store_true', help='counts only')
    parser.add_argument('--skills', action='store_true',
                        help='also rename the mume3d-* skills to indemma-* in this checkout (FEAT.452)')
    parser.add_argument('--skills-also', action='append', default=[], metavar='FILE',
                        help='with --skills: a file outside the checkout to rewrite too (workspace AGENTS.md, memory)')
    parser.add_argument('--names', action='store_true',
                        help='also every other mume3d in the current files (FEAT.441): implies --skills')
    parser.add_argument('--show-kept', action='store_true', help='with --names: list every line still naming mume3d, and why')
    args = parser.parse_args(argv)
    args.skills = args.skills or args.names
    repos = []
    for spec in args.repo or [ROOT]:
        path, _, profile = spec.partition(':')
        repos.append((os.path.abspath(path), profile or 'game'))
    if args.siblings:
        repos += sibling_dirs(os.path.dirname(repos[0][0]))
    results = [(repo, profile, plan(repo, 'sibling' if profile == 'libs' else profile, args.game)) for repo, profile in repos]
    for repo, profile, result in results:
        report(repo, profile, result, show=not args.quiet)
    named = []
    if args.names:
        for repo, profile, result in results:
            kind = 'libs' if profile == 'libs' or (profile == 'sibling' and os.path.basename(repo) in
                                                   ('mume3d-libs', 'indemma-libs')) else profile
            named.append((repo, names_plan(repo, kind, {**result['originals'], **result['texts']})))
            names_report(repo, kind, named[-1][1], show=not args.quiet)
            if args.show_kept:
                for path, number, line in named[-1][1]['remaining']:
                    print(f'kept: {path}:{number}: {short(line)}')
        print('rename_repos: what stays mume3d on purpose:')
        for what, why in NAMES_KEPT:
            print(f'  - {what}: {why}')
    skills = None
    if args.skills:
        base = named[0][1]['texts'] if named else {}
        skills = skills_plan(repos[0][0], {**results[0][2]['texts'], **base}, args.skills_also)
        skills_report(repos[0][0], skills, show=not args.quiet)
    if any(r['missing'] for _, _, r in results) or any(n['missing'] for _, n in named):
        print('rename_repos: some code patches do not fit; nothing written' if args.apply else
              'rename_repos: some code patches do not fit; --apply would refuse')
        return 3
    if args.apply:
        for repo, _, result in results:
            write(repo, result)
        for repo, result in named:
            names_write(repo, result)
        if skills:
            skills_write(repos[0][0], skills)
        print('rename_repos: written; review with git diff, then commit in each checkout')
    else:
        print('rename_repos: dry run; nothing written (--apply writes)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
