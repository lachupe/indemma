#!/usr/bin/env python3
"""Where the files kept outside git are, on whichever machine this runs, and how a path into them is written down.

The store (the map, the Arda inputs, the packs: outside Indemma's git on purpose) is one git repository of its own,
https://github.com/lachupe/indemma-store (private; FEAT.47), checked out beside the repository's main checkout:
<the directory above the main checkout>/indemma-store with maps/, arda/, packs/ (its README); it holds only what the
release bake and the game need. tools/store.sh check|pull|push keeps it in step with the records in git
(data/store.json). That directory is found through git's common directory, as map.conf finds adra.xml, so a worktree
under .claude/worktrees/ finds the same folders as the main checkout. Nothing here names a machine.

Sources are not in the store (the user, 2026-10-29): keep/ beside the checkouts (`tools/store_paths.py keep`) holds the
Meshy and Tripo jobs (keep/meshy/<job>/, keep/meshy/rejected/<stem>/, keep/tripo/<job>/), the picture library
(keep/images/), the readings results (keep/readings-runs/, keep/readings-sides/), the fine grids (keep/height-field/),
rejects, shortlists, split models and any file over 95 MB. store(name) for meshy, images and tripo and folder(name) for the
run-data folders read from there. keep/ is per machine and synced by the user by hand (it is not in git); a source a
catalogue names that is not on this machine is a note in tools/store.sh check, not a failure.

Overrides, most particular first: MESHY_STORE, IMAGES_STORE, TRIPO_STORE (one store), READINGS_RUNS_STORE,
READINGS_SIDES_STORE, HEIGHT_FIELD_STORE (one run folder), MANUAL_DOWNLOADS (the downloads), MUME_STORAGE (the
folder of reports, caches and scratch beside the checkout), MUME_STORE_REPO (the store checkout).

Data in git never names a machine either. A file in a store is named by a small record (the user, 2026-10-08: "we
probably need some metadata instead, md5, name, time, relative path in the storage outside of repo"):

    "source_file": {"path": "grove-2k/oak/model.glb", "name": "model.glb",
                    "md5": "9e107d9d372bb6826bd81d3542a419d6", "time": "2026-10-06T19:41:07Z", "bytes": 10812345}

`path` is relative to the store (MESHY_STORE for a catalogue) with forward slashes, `name` its file name; `md5`,
`bytes` and `time` (the file's modification time, UTC) say which file it was, so a copy on another machine can be
told from a different file of the same name. They are written by tools/meshy_kit/stamp_sources.py on a machine that
has the file, and are absent, never empty, where nobody has stamped it yet. md5 because the user asked for it and it
only has to tell files apart; the sha256 of data/asset-provenance.json's rows is of the files committed in git, a
different matter. The old forms are still read with a warning that names the file they are in: a plain string, and an
absolute path. tests/test_store_paths.py fails on either committed under data/.

    tools/store_paths.py                 the folders on this machine
    tools/store_paths.py meshy           one of them (meshy, images, tripo, downloads, storage, keep, repo, reports,
                                         readings-runs, readings-sides, height-field, map, pandora, cache, scratch, arda, common,
                                         beside = the folder that holds
                                         the main checkout), for a shell:
                                         cp kit.glb "$(tools/store_paths.py meshy)/kits/<kit>/kit.glb"

`arda` the Arda inputs the bake
reads (arda(), the one resolver, BAKE.7); `pandora` the Pandora
map (PANDORA_MAP, else maps/pandora-mume-8d2c37dc-2026-10-21-c992f9f4.xml in the store checkout).
"""
import gzip, json, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # this file is bake/shared/paths.py
HERE = os.path.join(ROOT, 'tools')  # tools/ (machine.sh)
STORES = ('meshy', 'images', 'tripo')
# The keys under which a Meshy catalogue names a source model, by a record (below).
SOURCE_KEYS = ('source_file', 'from')
# The keys of data/**/*.json whose string values are read as paths into a store or a folder of the machine (the
# guard's list, tests/test_store_paths.py). `source` is a provenance row's job folder.
PATH_KEYS = ('source_file', 'from', 'source', 'path', 'file', 'dir', 'folder', 'store', 'root', 'glb', 'model',
             'image', 'split_dir', 'source_dir', 'out_dir')


def beside_checkout():
    """The directory above the repository's main checkout (a worktree's too): where storage/ and adra.xml are."""
    try:
        common = subprocess.run(['git', '-C', HERE, 'rev-parse', '--path-format=absolute', '--git-common-dir'],
                                capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        common = ''
    # No git (an unpacked copy): the folder above this checkout.
    return os.path.dirname(os.path.dirname(common)) if common else os.path.dirname(ROOT)


MACHINE_KEYS = ('GODOT_SLOTS', 'GATE_JOBS', 'STAGGER', 'NICE', 'SCRATCH', 'BAKE_WORKERS', 'BAKE_JOBS')


def common_dir():
    """The repository's git common directory (shared by the main checkout and its worktrees), '' outside git."""
    try:
        return subprocess.run(['git', '-C', HERE, 'rev-parse', '--path-format=absolute', '--git-common-dir'],
                              capture_output=True, text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return ''


_machine_cache = {}


def machine_settings():
    """Every setting of this machine, resolved (the environment's, else `<git common dir>/machine.conf`'s, else the default),
    as tools/machine.sh --export prints them: the one parser and the one set of defaults are in tools/lib/machine.sh
    (AGT.7), shell tools source it, this reads its output. Asked once per environment seen; {} where bash cannot run it."""
    names = ('MUME_MACHINE_CONF', 'TMPDIR', 'GODOT_SLOTS', 'GATE_JOBS', 'STAGGER', 'PYTHON_JOBS', 'NICE', 'SCRATCH',
             'BAKE_WORKERS', 'BAKE_JOBS', 'DEV_MODE', 'GODOT_BIN',
             'SCREEN', 'CAPTURES', 'FAR_TILES', 'ROLE', 'TEST_HOST')
    key = tuple(os.environ.get(name) for name in names)
    if key not in _machine_cache:
        try:
            out = subprocess.run(['bash', os.path.join(HERE, 'machine.sh'), '--export'], capture_output=True, text=True,
                                 check=True).stdout
        except (OSError, subprocess.CalledProcessError):
            out = ''
        _machine_cache[key] = dict(line.split('=', 1) for line in out.splitlines() if '=' in line)
    return _machine_cache[key]


def machine(key, default=None):
    """One setting of this machine (tools/machine.sh documents the keys), or `default` when it is empty."""
    return machine_settings().get(key) or default


def scratch(create=True):
    """Where temporary files go: BAKE_STEP_SCRATCH (a bake step's own tmp/, set by bake/step_folders.py), else SCRATCH
    (never /tmp, a RAM tmpfs here), the same as tools/machine.sh: its default is there, not repeated here."""
    where = os.environ.get('BAKE_STEP_SCRATCH') or machine('SCRATCH') or os.path.join(beside_checkout(), 'storage', 'tmp')
    if create: os.makedirs(where, exist_ok=True)
    return where


OWNER_FILE = 'owner.json'


def _start_time(pid):
    """Process `pid`'s start time (clock ticks since boot, /proc/<pid>/stat field 22), None when it is not running."""
    try:
        with open('/proc/%d/stat' % pid, 'rb') as handle:
            text = handle.read().decode('utf-8', 'replace')
    except OSError:
        return None
    return text[text.rindex(')') + 2:].split()[19]      # after the command (which may hold spaces): state is field 3


def scratch_dir(prefix='scratch-', owned=False):
    """A new folder in scratch() for one run's big temporary files (a bake's dumps, a split's models). The caller
    removes it when done (try/finally, shutil.rmtree); small test files may stay in tempfile. `owned`: the folder also
    records this process (pid and start time, OWNER_FILE) so sweep_dead_scratch() can remove it if the process is killed."""
    import tempfile
    folder = tempfile.mkdtemp(prefix=prefix, dir=scratch())
    if owned:
        import json
        pid = os.getpid()
        with open(os.path.join(folder, OWNER_FILE), 'w') as out:
            json.dump({'pid': pid, 'start': _start_time(pid)}, out)
    return folder


def sweep_dead_scratch(prefix, root=None, max_age=86400.0, say=None):
    """Remove every `prefix*` folder in scratch() (or `root`) left by a process that is gone (killed before its finally).
    A folder is kept while its OWNER_FILE names a live process with the same start time (pid reuse is not a live owner);
    one without an owner file (made before this existed) goes when older than `max_age` seconds. Returns the removed paths."""
    import json
    import shutil
    import time
    root = root or scratch()
    removed = []
    for name in sorted(os.listdir(root)):
        folder = os.path.join(root, name)
        if not name.startswith(prefix) or os.path.islink(folder) or not os.path.isdir(folder):
            continue
        try:
            with open(os.path.join(folder, OWNER_FILE)) as handle:
                owner = json.load(handle)
            dead = _start_time(int(owner['pid'])) != owner.get('start')
        except (OSError, ValueError, KeyError, TypeError):
            try:
                dead = time.time() - os.path.getmtime(folder) > max_age
            except OSError:
                continue
        if dead:
            shutil.rmtree(folder, ignore_errors=True)
            removed.append(folder)
            if say: say('removed the dead run\'s scratch folder %s' % folder)
    return removed


HANDOVER = 'handover'


def handover_root():
    """Where the Godot hand-over homes live (ADR 0328): <scratch>/handover. A run's own files, never a read or a rewrite of the bake."""
    return os.path.join(scratch(create=False), HANDOVER)


class handover:
    """The home of one step's Godot hand-over files (ADR 0328): <scratch>/handover/<step>/<pid>/, made at the step's start and removed at its
    end, read by no other step and never kept."""

    def __init__(self, step):
        self.path = os.path.join(handover_root(), step, str(os.getpid()))

    def __enter__(self):
        import shutil
        shutil.rmtree(self.path, ignore_errors=True)
        os.makedirs(self.path)
        return self.path

    def __exit__(self, *exc):
        import shutil
        shutil.rmtree(self.path, ignore_errors=True)
        return False


def cache(name='', create=True):
    """Where a tool keeps results it can make again, keyed by its inputs (the bake's Arda, bake/land/arda_cache.py):
    MUME_CACHE, else <storage>/cache, [/<name>]. Deleting it costs time, never a result."""
    base = os.environ.get('MUME_CACHE') or os.path.join(storage(), 'cache')
    path = os.path.join(base, name) if name else base
    if create: os.makedirs(path, exist_ok=True)
    return path


def nice():
    """The niceness for child processes (NICE; 0 unless the machine sets it), as the `nice -n` argument."""
    value = machine('NICE', '0')
    return value if value.isdigit() else '0'


def keep():
    """keep/ beside the checkouts: the sources (Meshy and Tripo jobs, the picture library, the readings results and
    fine grids; store() and folder() read them here, 2026-10-29), rejects, shortlists, split models and files over 95 MB,
    synced by the user by hand, per machine; also the development resources mume-help/ (MUME's help pages), mume-logs/ and info/
    (play logs, notes), and archive/ (the project's history outside the repo: the docs archive cited as `archive: <topic>/<file>`,
    hand-over files, the rolled CHANGELOG; moved in 2026-10-29). The model tools never read from it; skill_help_build,
    gag_fixture, log_windows and changelog_roll read those."""
    return os.path.join(beside_checkout(), 'keep')


STORE_ENV = 'MUME_BAKE_STORE'
RUNS_ENV = 'MUME_BAKE_RUNS'


def bake_runs():
    """Where a world bake's snapshots of its stages go, one folder per run (bake/shared/snapshots.py): MUME_BAKE_RUNS, else
    <storage>/bake-runs. A run's own record, never an input of what it makes."""
    return os.environ.get(RUNS_ENV) or os.path.join(storage(), 'bake-runs')


def bake_store(project=None):
    """Where a checkout's piece store lives (bake/shared/store.py, ADR 0256 D3): MUME_BAKE_STORE, else
    <storage>/bake-store/<checkout folder name>/pieces.sqlite. Not the scratch folder (swept; the store must outlive a bake), never in git."""
    if os.environ.get(STORE_ENV):
        return os.environ[STORE_ENV]
    return os.path.join(storage(), 'bake-store', os.path.basename(os.path.normpath(project or ROOT)), 'pieces.sqlite')


def bake_keep(project=None):
    """Where a checkout keeps its states (the stamp, the surface, the constraints: bake/shared/surface_resume.py): beside its piece store, so
    they outlive the release that made them and the next bake of the same inputs reads them back (PERF.79)."""
    return os.path.join(os.path.dirname(os.path.abspath(bake_store(project))), 'keep')


def storage():
    """The per-machine folder of reports, caches and scratch: MUME_STORAGE, else storage/ beside the checkout."""
    return os.environ.get('MUME_STORAGE') or os.path.join(beside_checkout(), 'storage')


def readings_proposals():
    """Where the readings dry runs, the height measurement and the landmark list write their tables (generated, not
    read by the game): <storage>/readings-proposals."""
    return os.path.join(storage(), 'readings-proposals')


def reports(name='', create=True):
    """Where a tool writes its generated reports and run outputs (never into docs/): <storage>/reports[/<name>],
    created (unless create=False, for a reader). Regenerable; not read by the game."""
    path = os.path.join(storage(), 'reports', name) if name else os.path.join(storage(), 'reports')
    if create: os.makedirs(path, exist_ok=True)
    return path


def map_path():
    return os.environ.get('MUME_MAP') or seed_dir()


def seed_dir():
    return os.path.join(ROOT, 'data', 'map')


def _named(path, kind='f'):
    """A read this module makes for its caller, named to the recordings (bake/shared/reads.py touch()): this module is the runner's, whose own
    reads no recording takes. No recording runs where that module is not loaded."""
    reads = sys.modules.get('bake.shared.reads')
    if reads is not None: reads.touch(path, kind)


def read_json(path, missing_ok=False, default=None):
    """The JSON file at `path` (gzip when it ends in .gz), strict: a corrupt file raises, a missing one raises unless `missing_ok`, which gives
    `default` (ARCH.21: the one reader; no tool swallows a bad file)."""
    path = os.fspath(path)
    _named(path)
    try:
        with (gzip.open(path, 'rt', encoding='utf-8') if path.endswith('.gz') else open(path, encoding='utf-8')) as handle:
            return json.load(handle)
    except FileNotFoundError:
        if missing_ok: return default
        raise


def write_json(path, data, sort_keys=False):
    """Writes `data` as JSON (indent 1, non-ASCII kept, a trailing newline) through a temporary file and an atomic
    replace, so a stopped run never leaves half a file."""
    temporary = path + '.tmp'
    with open(temporary, 'w', encoding='utf-8') as handle:
        json.dump(data, handle, ensure_ascii=False, indent=1, sort_keys=sort_keys)
        handle.write('\n')
    os.replace(temporary, path)


def require(path, hint='docs/tasks/optimize/PLAN.md M1'):
    """`path` when it exists, else exit with the missing-input sentence (a run input that is not on this machine)."""
    _named(path, 's')
    if not os.path.exists(path): sys.exit(missing_input(path, hint))
    return path


# Folders of run data read in place from keep/ (the readings runs, the sides runs and relief answers, the fine grids;
# in the store until 2026-10-29).
FOLDERS = ('readings-runs', 'readings-sides', 'height-field')


def folder(name):
    """The folder of one run-data store (FOLDERS): <NAME>_STORE (the name upper case, - as _), else keep/<name>."""
    if name not in FOLDERS: raise ValueError(f'no folder {name}: {", ".join(FOLDERS)}')
    return os.environ.get(name.upper().replace('-', '_') + '_STORE') or os.path.join(keep(), name)


def readings_runs():
    """Where the readings runs (proofreading/final/ joined.jsonl, classes.json, zone-all.json, proposals/today.json, the
    room and place runs) are read: keep/readings-runs/ (folder())."""
    return folder('readings-runs')


def missing_input(path, hint='docs/tasks/optimize/PLAN.md M1'):
    """The sentence for a run input that is not on this machine."""
    return f'missing input: {path}, see {hint}'


# The project's names before Indemma (ADR 0192, FEAT.441; tools/rename_repos.py --names): a folder, a setting or a
# variable is looked for under its Indemma name first and under the old one where only that one is there, so a machine
# keeps working until it renames its folders.
OLD_NAMES = {'indemma': 'mume3d', 'INDEMMA_': 'MUME3D_'}  # rename_repos: keep


def name_variants(name):
    """`name` under the Indemma name first, then under the old one: 'indemma-store' -> ['indemma-store',
    'indemma-store'] (either spelling given). A name with neither prefix is itself alone."""
    for new, old in OLD_NAMES.items():
        if name.startswith(new):
            return [name, old + name[len(new):]]
        if name.startswith(old):
            return [new + name[len(old):], name]
    return [name]


def sibling_checkout(name, beside=None):
    """<beside>/<name>, a checkout beside the main one (the store, the knowledge, the libs, the landing worktree): the
    folder under its Indemma name, else under its old name where only that one is there, else the new one."""
    beside = beside or beside_checkout()
    found = [os.path.join(beside, n) for n in name_variants(name)]
    return next((f for f in found if os.path.exists(f)), found[0])


def env(name, default=''):
    """The environment variable INDEMMA_<name>, else its old name (OLD_NAMES), else `default`."""
    for variable in name_variants('INDEMMA_' + name):
        value = os.environ.get(variable, '').strip()
        if value:
            return value
    return default


def user_config(name):
    """A file of the user's own settings (an API key, a token): ~/.config/indemma/<name>, else the same file under the
    old folder where only that one is there, else the new path."""
    found = [os.path.expanduser(os.path.join('~/.config', folder, name)) for folder in name_variants('indemma')]
    return next((f for f in found if os.path.exists(f)), found[0])


def store_repo():
    """The store checkout (a clone of indemma-store): MUME_STORE_REPO, else the store beside the checkout."""
    return os.environ.get('MUME_STORE_REPO') or sibling_checkout('indemma-store')


def knowledge_repo():
    """The knowledge checkout (a clone of indemma-knowledge: game and lore studies, picture batch prompts; ADR 0096):
    MUME_KNOWLEDGE_REPO, else the knowledge checkout beside this one."""
    return os.environ.get('MUME_KNOWLEDGE_REPO') or sibling_checkout('indemma-knowledge')


def has_store_repo():
    return os.path.exists(os.path.join(store_repo(), '.git'))


def store(name):
    """The folder of one source store: MESHY_STORE / IMAGES_STORE / TRIPO_STORE; else keep/<name> (2026-10-29)."""
    if name not in STORES: raise ValueError(f'no store {name}: {", ".join(STORES)}')
    return os.environ.get(name.upper() + '_STORE') or os.path.join(keep(), name)


ARDA_SUBFOLDERS = ('arda-dem', 'me-gis')


def arda_pulled(root=ROOT):
    """Where tools/store.sh pull copies the Arda inputs out to (and push reads them from): data/world/bake.json's
    sources.default_root is written relative to the main checkout's data/world (../../../ = beside the checkout), so it is
    taken beside the checkout, never from a worktree. None where bake.json names none."""
    try:
        with open(os.path.join(root, 'data', 'world', 'bake.json'), encoding='utf-8') as f:
            default = (json.load(f).get('sources') or {}).get('default_root')
    except (OSError, ValueError):
        default = None
    return os.path.normpath(os.path.join(beside_checkout(), default.replace('../', ''))) if default else None


def has_arda(folder):
    return bool(folder) and all(os.path.isdir(os.path.join(folder, sub)) for sub in ARDA_SUBFOLDERS)


def arda():
    """The Arda inputs (arda-dem/, me-gis/) the bake reads, the one resolver (BAKE.7; it replaces bake.json's default_root
    joined to the recipe's folder, wrong from a worktree, and the inline copies in release.sh, baseline.sh and
    height_quick_world.sh): the store checkout's arda/ when it holds them, else where pull copies them (arda_pulled()),
    else the store checkout's path."""
    held = os.path.join(store_repo(), 'arda')
    if has_arda(held): return held
    pulled = arda_pulled()
    return pulled if has_arda(pulled) else held


def downloads():
    """Where the user drops raw downloads: MANUAL_DOWNLOADS, else manual_downloads beside the checkout, or
    manual-downloads where only that one is there (the desktop's, 2026-10-24)."""
    if os.environ.get('MANUAL_DOWNLOADS'):
        return os.environ['MANUAL_DOWNLOADS']
    beside = beside_checkout()
    dashed = os.path.join(beside, 'manual-downloads')
    plain = os.path.join(beside, 'manual_downloads')
    return dashed if os.path.isdir(dashed) and not os.path.isdir(plain) else plain


# The Pandora map (pandoramapper210_530/mume.xml of 2015) with its 28,160 region entries cut to the 55 distinct ones
# (each had been saved 512 times over; the rooms are byte for byte the original 8ce36dc8, which stays in the store).
PANDORA_FILE = 'pandora-mume-8d2c37dc-2026-10-21-c992f9f4.xml'


def pandora():
    """The Pandora map: PANDORA_MAP, else the store checkout's maps/pandora-mume-8d2c37dc-2026-10-21-c992f9f4.xml (tools/store.sh pull)."""
    return os.environ.get('PANDORA_MAP') or os.path.join(store_repo(), 'maps', PANDORA_FILE)


def is_machine_path(value):
    """An absolute path of some machine: POSIX, a Windows drive, or a home written with ~."""
    return isinstance(value, str) and (value.startswith(('/', '~')) or (len(value) > 2 and value[1] == ':' and value[2] in '\\/'))


def resolve(value, base, where=''):
    """The file a path written in data names: `value` against the store `base`. An absolute one is kept as it is,
    with a warning on stderr naming `where` (the file and key it was read from): it only exists on the machine that
    wrote it."""
    if is_machine_path(value):
        print(f'warning: {where or "a data file"}: absolute path {value}; write it relative to the store '
              f'({base}), as tools/store_paths.py says', file=sys.stderr)
        return os.path.expanduser(value)
    return os.path.join(base, value)


def relative(value, base):
    """How a path is written into data: relative to the store `base` when it is inside it, with forward slashes; as it
    is otherwise (a file outside every store has no portable name: the guard test then says so)."""
    if not is_machine_path(value): return value
    full, base = os.path.abspath(os.path.expanduser(value)), os.path.abspath(base)
    if full != base and not full.startswith(base + os.sep): return value
    return os.path.relpath(full, base).replace(os.sep, '/')


def source(value, base, where=''):
    """(file, record) of a source named in data: a record as above, or the old plain string (warned about; its record
    is then None). The file is `path` in the store `base`."""
    if isinstance(value, dict):
        return resolve(value['path'], base, where), value
    print(f'warning: {where or "a data file"}: a bare path string; tools/meshy_kit/stamp_sources.py makes it a record '
          f'(path, name, md5, time, bytes)', file=sys.stderr)
    return resolve(value, base, where), None


def sources(data, at=''):
    """(where, key, value) of every source a catalogue names, at any depth (an item's `made.from`): the values under
    SOURCE_KEYS that are a record or a string."""
    if isinstance(data, dict):
        for k, v in data.items():
            if k in SOURCE_KEYS and (isinstance(v, str) or (isinstance(v, dict) and 'path' in v)): yield at + k, k, v
            else: yield from sources(v, f'{at}{k}.')
    elif isinstance(data, list):
        for n, v in enumerate(data): yield from sources(v, f'{at}{n}.')


def file_stamp(file):
    """md5, time (modification, ISO 8601 UTC) and bytes of a file: what a record keeps of it."""
    import datetime, hashlib
    _named(file)
    digest = hashlib.md5()
    with open(file, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''): digest.update(block)
    stat = os.stat(file)
    when = datetime.datetime.fromtimestamp(int(stat.st_mtime), datetime.timezone.utc)
    return {'md5': digest.hexdigest(), 'time': when.strftime('%Y-%m-%dT%H:%M:%SZ'), 'bytes': stat.st_size}


def stamped(value, base):
    """The record of a source as it is written: `value` (a record or a plain path, absolute inside `base` or relative)
    with path and name, and md5, time and bytes when the file is in the store `base`; the old ones kept when it is
    not. Returns (record, state): state is 'missing', 'same', 'new' (stamped for the first time) or 'changed'."""
    old = dict(value) if isinstance(value, dict) else {'path': value}
    path = relative(old['path'], base)
    record = {'path': path, 'name': path.replace('\\', '/').rsplit('/', 1)[-1]}
    file = path if is_machine_path(path) else os.path.join(base, path)
    _named(file, 's')
    if os.path.isfile(file):
        record.update(file_stamp(file))
        state = 'same' if all(old.get(k) == record[k] for k in ('md5', 'bytes')) else ('changed' if 'md5' in old else 'new')
        if state == 'same' and 'time' in old: record['time'] = old['time']   # a copy's time may differ: the first stands
    else:
        record.update({k: old[k] for k in ('md5', 'time', 'bytes') if k in old})
        state = 'missing'
    record.update({k: v for k, v in old.items() if k not in record})
    return record, state


def differs(record, file):
    """What is wrong with `file` as the source `record` names: '' when it is that file or the record has no stamp yet,
    else a sentence. The size is compared first: no hashing of a file that cannot be it."""
    if not record or 'md5' not in record: return ''
    _named(file, 's')
    size = os.path.getsize(file)
    if 'bytes' in record and size != record['bytes']:
        return f'{file} is {size} bytes, the catalogue names a file of {record["bytes"]}'
    md5 = file_stamp(file)['md5']
    return '' if md5 == record['md5'] else f'{file} has md5 {md5}, the catalogue names {record["md5"]}'


def missing_message(file, record=None, store=None):
    """The sentence for a source file a tool needs and does not find: the file, its md5 (or sha256) when the record has
    one, and where it comes from (keep/ is per machine, synced by the user by hand). `store` is the store's name."""
    record = record or {}
    sums = ' '.join(f'{k} {record[k]}' for k in ('md5', 'sha256') if record.get(k)) or 'no checksum recorded'
    return (f'missing from this machine\'s keep/: {file}\n  {sums}; keep/{store or "..."} is synced by hand from the '
            f'machine that has it (docs/setup.md)')


def beside(value):
    """A folder of this machine written relative to the directory above the checkout ("keep/images"), for a record
    that names a store itself; as it is when it lies elsewhere."""
    return relative(value, beside_checkout())


def main():
    if len(sys.argv) > 2 and sys.argv[1] == 'sibling':
        print(sibling_checkout(sys.argv[2])); return
    if len(sys.argv) > 1 and sys.argv[1] == 'machine':
        for key in MACHINE_KEYS: print(f'{key:13} {machine(key, "")}')
        print(f'{"SCRATCH":13} {scratch(False)} (effective)'); return
    known = {**{n: lambda n=n: store(n) for n in STORES}, 'downloads': downloads, 'storage': storage, 'keep': keep,
             'repo': store_repo, 'knowledge': knowledge_repo, 'reports': reports, 'readings-runs': readings_runs, 'readings-sides': lambda: folder('readings-sides'),
             'height-field': lambda: folder('height-field'), 'map': map_path,
             'pandora': pandora, 'beside': beside_checkout, 'cache': lambda: cache(create=False),
             'scratch': lambda: scratch(create=False), 'arda': arda, 'common': common_dir}
    if len(sys.argv) > 1:
        if sys.argv[1] not in known: sys.exit(f'store_paths.py: {" | ".join(known)}')
        print(known[sys.argv[1]]()); return
    for name, find in known.items():
        path = find()
        print(f'{name:10} {path}{"" if os.path.isdir(path) else "   (not here)"}')


if __name__ == '__main__':
    main()
