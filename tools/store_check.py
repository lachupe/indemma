#!/usr/bin/env python3
"""The shared store (FEAT.47): the files kept outside Indemma's git, in a private git repository of their own,
https://github.com/lachupe/indemma-store, cloned beside the main checkout on each machine (<beside>/indemma-store,
found as map.conf finds the map; MUME_STORE_REPO names another). The record in Indemma's git is data/store.json:
every file of the store by its path there, sha256 and size, and the store commit it was written from.

    tools/store.sh check [--json] [--full]   the records in git against this machine: missing, differing, extra
    tools/store.sh pull [--local] [--library | --release]     (--release also parks, restorably, the files outside the release set)
                                             git pull the store checkout and fetch its world branch (--local: not), put
                                             the Arda inputs and the packs (PACKS) where they are read, then check. In a
                                             worktree a pack's big files (not the world pack's) are hard links to
                                             the main checkout's copies where those are the pack's. What a pull
                                             replaces is kept first, one dated set (storage/store-kept/), and so is
                                             a file a pack's new version dropped, which it takes away (FIX.769). A release
                                             checkout (the default) gets only the release set (data/release/,
                                             tools/release_set.py) and loses the library's other files; --library makes
                                             this checkout hold every file, --release makes it a release one again
    tools/store.sh push [--take-mine | --keep-store] [--prune] [--big] [--only=PACK,..] [-m TEXT]
                                             add this machine's new and changed files (a new map, the Arda inputs,
                                             the packs) to the store, commit, push (never forced, but for the world
                                             branch, which holds one bake; on a conflict it names the file and
                                             stops), and write into data/store.json the packs it sent: commit that on
                                             your branch afterwards. From a release checkout a pack is sent as the
                                             library's version with this checkout's files over it: a library file it
                                             lacks is never removed. Sources (meshy, images, tripo, the run-data
                                             folders) are not sent: they live in keep/, see below; more than 1 GB at
                                             once needs --big; --only: of the packs, these
    tools/store.sh world-pending             FIX.671: exit 0 when data/world is one verified world data/store.json does not
                                             record yet (a release whose push failed: push --only=world again), 1 when
                                             it records it, 3 when data/world is not one world, 4 when it is one
                                             unpublished world no passed release verify stamped (FIX.686); 3 and 4:
                                             nothing may be published
    tools/store.sh provenance [--record]     FIX.605: exit 1 when a file data/asset-provenance.json records has another sha256
                                             than the installed one (a pack's file by its recorded manifest, any other here):
                                             a reinstall whose pack was never pushed, or a pushed change never recorded;
                                             --record writes the installed sha256 where the installed file is the right one.
                                             Exit 1 too when the layers of data/house_kit/materials.json are not those the
                                             recorded house material pack was painted from (tools/house_pack.py)
    tools/store.sh verified [FOLDER] [--out DIR]  FIX.686 (release step 10 once its checks pass): stamp the folder's
                                             world (default data/world) as verified: verified.json (in DIR, else FOLDER)
                                             names its manifest.json, its world.json and the verifier's code key
    tools/store.sh record                    only rewrite data/store.json from the store checkout's HEAD (and each pack
                                             where the store holds this checkout's version as its current one)
    tools/store.sh restore [NAME]            the sets a pull kept (none named), or put set NAME's files back
    tools/store.sh gitignore                 print the .gitignore block of the packs (it must stand in .gitignore)
    tools/store.sh world-files [--send | --prune [--yes]]
                                             FEAT.915: the baked worlds kept as release files of the store repository, one
                                             file a bake, and what names each; --send sends those that landed in the last two
                                             weeks or that a release tag names and that have none yet (land.sh starts it after
                                             each landing); --prune lists the files that nothing names and that are not among
                                             the newest few, and with --yes removes them
    tools/store.sh map-warn MAP              (run.sh) warn when MAP is not the map the bake was made from

The store's layout (its README.md says the same):

    maps/<name>-<date>-<sha8>.xml   the MMapper exports; maps/current.txt names the newest one taken in
    arda/arda-dem/, arda/me-gis/    the Arda bake inputs (bake.json sources)
    packs/<pack>/, packs/<pack>.json  each pack: the checkout folder's files at their paths in it, and its manifest

The baked world lives on the store's branch `world` (WORLD_BRANCH; the user, 2026-10-29): one commit with no parent,
holding packs/world-<id8>/ and its manifest, replaced and force-pushed by each release, so that old land does not pile up
in the store's history; the release it replaces moves to `world-prev` (WORLD_PREV_BRANCH) in the same push, one more round,
so a release pushed from a branch that never lands does not leave main without its land. The main branch holds the rest
(its history keeps the world packs and grids of before). Each landed bake is also kept as a file of its own on the draft
release `baked-worlds` of the store repository (tools/store_world_files.py, FEAT.915): a git bundle of the same commit.
A pull whose recorded world is on neither branch takes it from there.

The packs (PACKS; S1 of docs/tasks/optimize/PLAN.md, 2026-10-21): folders of the checkout that Indemma's git no longer
tracks and that move to the store as a unit, everything in them (models, pictures, .import and .uid files, READMEs
and licences): no scene, resource or script names one of their files by uid://, only by path, so Godot's uids travel
in the .import files. The world pack is the bake's outputs in data/world (bake/shared/manifest.py OUTPUTS) and the fine
grid height_fine.bin, one pack a bake, packs/world-<id8>, on the world branch (its manifest's `inputs` is the sha256 of
the bake's manifest data/world/manifest.json); the others keep their name and the store's history keeps their older
versions. A pack's manifest (packs/<store name>.json: every file by its path
in the folder, sha256 and bytes) is its version: data/store.json's "packs" names each pack's folder, store name,
manifest sha256, file count and bytes, and pull restores exactly that version, from the store's tree or its history.
A picture that a .glb of the same pack holds byte for byte is in the manifest but not stored as a file (FIX.2397): push
writes where it is to packs/<store name>.inside.json, and pull takes it out and checks its sha256 (tools/store_inside.py).
.gitignore names the folders (`tools/store.sh gitignore`). A file in a pack's folder its manifest lacks is "new here":
push sends the pack again. push sends a pack whole; when the store holds a version of it this checkout's record did
not have (another branch pushed it), it stops (--take-mine sends this one anyway, --keep-store leaves the pack).

What the tools read where: the maps in the store checkout itself (the map map.conf and store_paths.map_path() load is
maps/<maps/current.txt>, the Pandora map store_paths.pandora(); S1, 2026-10-21). The Arda inputs are copied out by pull to where bake.json's default_root puts them beside the
checkout. The copies a pull replaces are kept first, together, in one dated set under storage/store-kept/ (the last
KEEP_PREVIOUS; `tools/store.sh restore NAME` puts one back whole). A new
MMapper export is taken in by push from MUME_MAP or <beside>/adra.xml and becomes maps/current.txt; push
--add-map=FILE[:NAME] keeps another map (the Pandora map, MMapper's .mm2) without making it current.

The store holds only what the release bake and the game need: packs/, maps/, arda/ and the world branch (the user,
2026-10-29). Sources live in keep/ beside the checkouts (store_paths.keep(), per machine, synced by the user by hand, not
in git): the Meshy and Tripo jobs (store_paths.store()), the picture library, the readings results and the fine grids
(store_paths.folder()), rejects, shortlists, split models and any file over 95 MB. Push never sends them, and record
(data/store.json) skips meshy/, images/, tripo/ and the run-data folders if a store checkout still has them.

Checked, besides data/store.json against the store checkout and the copies above: the catalogues' sources
(data/props/meshy_kits/*.json, md5) and data/images/library.json (sha256) against keep/meshy and keep/images. A source
that is not in keep/ here is a note (keep/ is per machine), one that is there and differs is a failure. Exit 0 when
nothing the records name is missing or differs.
"""
import argparse, contextlib, datetime, fcntl, glob, hashlib, json, os, shutil, socket, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.dirname(HERE))
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import manifest; sys.path.append(HERE); import texture_imports  # noqa: E402,E702
import release_set  # noqa: E402
import house_pack  # noqa: E402
import store_upload  # noqa: E402
import store_inside  # noqa: E402
import store_world_files  # noqa: E402

REPO_URL = 'https://github.com/lachupe/indemma-store'
RECORD = os.path.join('data', 'store.json')
BRANCH = 'main'
MAX_BYTES = 95_000_000          # GitHub refuses a file over 100 MB
BIG_PUSH = 1_000_000_000        # a push of more than this needs --big
# The baked world (the world pack: the bake's outputs and the fine grid) lives on a branch of its own in the store, one commit
# with no parent, overwritten by each release (the user, 2026-10-29: old land stops piling up in the store's history). The
# store's `main` keeps everything else. data/store.json's world entry names the branch commit it was pushed as.
WORLD_BRANCH = 'world'
WORLD_REF = 'refs/remotes/origin/' + WORLD_BRANCH
# The release the last push replaced, kept one more round on its own branch (rotated by each push of the world): a release
# pushed from a branch that never lands (release.sh pushes before landing) does not leave Indemma's main without its land.
# pull reads a record's world from either; at most two bakes are on GitHub.
WORLD_PREV_BRANCH = 'world-prev'
WORLD_PREV_REF = 'refs/remotes/origin/' + WORLD_PREV_BRANCH
# The previous copies a pull replaces (one keeper, keep_previous()): a dated set each under storage/store-kept/, the last
# KEEP_PREVIOUS sets kept, restored whole by `tools/store.sh restore NAME`.
KEPT_DIR = 'store-kept'
KEEP_PREVIOUS = 3
# Left by the old keepers (before 2026-10-29): skipped and listed by check, never written.
LEGACY_KEPT = '.before-pull'
# The bake's outputs in data/world, the world pack: bake/shared/manifest.py OUTPUTS kept "world" (BAKE.2: the one list of
# what a bake writes), and reading_targets.json (tools/reading_targets.py, manifest.PACK_EXTRAS). The rest of data/world
# stays in git: world.json, massifs.json and steps.json are the bake's committed outputs; height_fine.bin, the grid, is a
# file of the pack (one carrier for one bake, BAKE.14), the *_hand.json, bake.json and pandora_*.json are made by hand or read
# by the bake.
# (pack, the checkout's folder, the names of its files where the pack is not the whole folder). The model and texture
# folders of 10 MB and more (2026-10-21), one pack each; assets/ui stays in git (delivered pictures, not made by a
# tool), the small kits too. assets/items is the item pictures with their records, drafts and galleries (docs/d2-data).
# data/imports/mumedb stays in git until it is trimmed to what the game imports and uses (the user, 2026-10-21).
PACKS = (
    ('world', 'data/world', manifest.pack_files('world')),
    ('items', 'assets/items', None),
    ('animations', 'assets/animations', None),
    ('creatures', 'assets/creatures', None),
    ('creatures_stock', 'assets/creatures_stock', None),
    ('murals', 'assets/murals', None),
    # The Zones' pictures and music (FEAT.439): Freyja's 43 area paintings (DALL-E 3; shipping beyond our own builds
    # waits for her OK) and Lewis Buckingham's 43 area tracks (CC BY-SA 4.0, credit him), as MMapper's assets/areas.
    ('zones', 'assets/zones', None),
    ('sounds', 'assets/sounds', None),
    ('nature', 'assets/nature', None),
    ('props', 'assets/props', None),
    ('texture_variants', 'assets/texture_variants', None),
    ('town', 'assets/town', None),
    ('wallkits', 'assets/wallkits', None),
    ('weapons', 'assets/weapons', None),
    # The EmacEArt town pack (Slavic World Free; data/asset-provenance.json): its licence allows shipping it inside the
    # game and forbids redistributing the files, so it stays out of git and lives in the private store like the paid
    # packs (the user, 2026-11-29, FEAT.418). tools/install-town-pack.sh takes a fresh download in before a push.
    ('emaceart', 'assets/emaceart', None),
    # The mountain surface's pictures (ambientCG, CC0; 2026-10-22): the pictures and their .import files, the README in git.
    ('mountain', 'assets/mountain', ('mountain_normals.png', 'mountain_normals.png.import', 'rock_albedo_height.png',
                                     'rock_albedo_height.png.import', 'scree_albedo_height.png',
                                     'scree_albedo_height.png.import', 'snow_normal.png', 'snow_normal.png.import',
                                     # the cave shell's stones (B9, 2026-11-30, tools/pack_cave_stone.py): Ice001, Rock050
                                     'ice_albedo_height.png', 'ice_albedo_height.png.import', 'ice_normals.png', 'ice_normals.png.import',
                                     'hewn_albedo_height.png', 'hewn_albedo_height.png.import', 'hewn_normals.png',
                                     'hewn_normals.png.import',
                                     # every cave surface as one texture array (FEAT.453, 2026-12-01): rock, Ice001, Rock050,
                                     # Ground103, Ground051 stacked
                                     'cave_stones_albedo_height.png', 'cave_stones_albedo_height.png.import',
                                     'cave_stones_normals.png', 'cave_stones_normals.png.import')),
    # The land's ground pictures (ambientCG, CC0; 2026-10-22, terrain/plains): the two layered pictures and their .import
    # files; the README and pack_ground.py in git.
    ('ground', 'assets/ground', ('ground_albedo_height.webp', 'ground_albedo_height.webp.import', 'ground_normals.webp',
                                 'ground_normals.webp.import')),
    ('floors', 'assets/floors', ('floor_albedo_height.webp', 'floor_albedo_height.webp.import', 'floor_normals.webp',
                                 'floor_normals.webp.import', 'floor_stain.webp', 'floor_stain.webp.import',
                                 'land_look.dds', 'land_slope.dds')),
    ('house_materials', 'assets/house_materials', ('house_albedo_height.webp', 'house_albedo_height.webp.import',
                                                   'house_normal_rough.webp', 'house_normal_rough.webp.import',
                                                   house_pack.STAMP)),
)
PACK_NAMES = tuple(p[0] for p in PACKS)
# Source folders the store no longer holds (2026-10-29: keep/): never sent by push, never recorded.
SOURCE_DIRS = tuple(f + '/' for f in (*store_paths.STORES, *store_paths.FOLDERS))
# Gitignored packs installed inside a pack's folder by their own scripts: never part of it.
NOT_IN_PACKS = ('assets/creatures/lowworld/',)
PACKS_DIR = 'packs/'
# A worktree hard-links a pack's file to the main checkout's from this size on (not the world pack's, which a bake
# rewrites in place, nor .import and .uid files, which Godot's importer rewrites in place); smaller ones are copied.
LINK_BYTES = 65536
NO_LINK = ('.import', '.uid')
# Files of the store that are not data: never recorded, never listed as extra.
NOT_DATA = ('README.md', '.gitignore')
# Files in a store folder that are made from the others: never listed as extra, never sent.
SKIP_DIRS = ('.thumbs',)
SKIP_FILES = ('CATALOG.html',)
SKIP_SUFFIXES = ('.part', LEGACY_KEPT)


class Stop(Exception):
    """A command stops: the message says why and what to do."""


# --- small helpers ---------------------------------------------------------------------------------------------------

def git(repo, *args, check=True, text=True, **kw):
    return subprocess.run(['git', '-C', repo, *args], capture_output=True, text=text, check=check, **kw)


def digest(file, algo='sha256'):
    h = hashlib.new(algo)
    with open(file, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''): h.update(block)
    return h.hexdigest()


def skipped(rel):
    parts = rel.split('/')
    return (any(p in SKIP_DIRS or p.startswith('.') for p in parts) or parts[-1] in SKIP_FILES
            or parts[-1].endswith(SKIP_SUFFIXES))


def walk(base):
    """Relative paths (forward slashes) of the data files under `base`, sorted."""
    out = []
    for d, dirs, files in os.walk(base):
        dirs[:] = sorted(x for x in dirs if x not in SKIP_DIRS and not x.startswith('.'))
        for f in sorted(files):
            rel = os.path.relpath(os.path.join(d, f), base).replace(os.sep, '/')
            if not skipped(rel): out.append(rel)
    return out


def load_cache(path, default=None):
    """A cache file's JSON, `default` where it is missing or unreadable: a cache is regenerable, so a bad one is dropped."""
    try:
        return store_paths.read_json(path, missing_ok=True, default=default)
    except (OSError, ValueError):
        return default


def map_file():
    """A new map push takes into the store and makes current: MUME_MAP, else adra.xml beside the checkout (where
    MMapper's export is saved). ./run.sh loads map.conf's (store_paths.map_path())."""
    return os.environ.get('MUME_MAP') or os.path.join(store_paths.beside_checkout(), 'adra.xml')


def world_made(root=ROOT):
    """What data/world/world.json says the bake was made from: {'map_sha256', 'map_sha1', 'grid_sha256'}."""
    w = store_paths.read_json(os.path.join(root, 'data/world/world.json'), missing_ok=True, default={})
    m, g = w.get('map') or {}, w.get('height_fine') or {}
    return {'map_sha256': m.get('sha256'), 'map_sha1': m.get('sha1'), 'map_file': m.get('file'), 'grid_sha256': g.get('sha256')}


def load_record(root=ROOT):
    return store_paths.read_json(os.path.join(root, RECORD), missing_ok=True)


# --- the store checkout's files and their sha256 ---------------------------------------------------------------------

class Hashes:
    """sha256 of the store's files, kept by git blob id in the checkout's .git (store-sha256.json) so that a check
    does not read half a gigabyte each time: a file git sees unchanged has its blob's sha256."""

    def __init__(self, repo):
        self.repo = repo
        self.file = os.path.join(repo, '.git', 'store-sha256.json') if os.path.isdir(os.path.join(repo, '.git')) else None
        self.cache = load_cache(self.file, {}) if self.file else {}
        self.dirty = False

    def of_blob(self, blob, read):
        if blob not in self.cache:
            self.cache[blob] = hashlib.sha256(read()).hexdigest(); self.dirty = True
        return self.cache[blob]

    def save(self):
        if self.dirty and self.file:
            with open(self.file, 'w') as f: json.dump(self.cache, f)
            self.dirty = False


def index_blobs(repo):
    """{path: blob id} of the files in the index whose working copy git sees unchanged."""
    out = {}
    try:
        for line in git(repo, 'ls-files', '-s', '-z').stdout.split('\0'):
            if line: meta, path = line.split('\t', 1); out[path] = meta.split()[1]
        changed = git(repo, 'diff', '--name-only', '-z').stdout.split('\0')
    except subprocess.CalledProcessError:
        return {}
    for p in changed: out.pop(p, None)
    return out


def working_files(repo):
    """{path: (sha256, bytes)} of the data files in the store checkout's working tree (tracked or new, not ignored)."""
    if not os.path.isdir(repo): return {}
    try:
        listed = git(repo, 'ls-files', '-z', '-c', '-o', '--exclude-standard').stdout.split('\0')
    except subprocess.CalledProcessError:
        listed = walk(repo)
    blobs, hashes, out = index_blobs(repo), Hashes(repo), {}
    for rel in sorted(set(p for p in listed if p)):
        file = os.path.join(repo, rel)
        if rel in NOT_DATA or rel.startswith((PACKS_DIR,) + SOURCE_DIRS) or skipped(rel) or not os.path.isfile(file): continue
        blob = blobs.get(rel)
        sha = hashes.of_blob(blob, lambda: open(file, 'rb').read()) if blob else digest(file)
        out[rel] = (sha, os.path.getsize(file))
    hashes.save()
    return out


def head_files(repo):
    """{path: (sha256, bytes)} of the files at the store checkout's HEAD, read from git itself; not the packs' (their
    manifests say what they hold)."""
    try:
        listing = git(repo, 'ls-tree', '-r', '-l', '-z', 'HEAD').stdout.split('\0')
    except subprocess.CalledProcessError:
        return {}
    hashes, out = Hashes(repo), {}
    for line in listing:
        if not line: continue
        meta, path = line.split('\t', 1)
        _, kind, blob, size = meta.split()
        if kind != 'blob' or path in NOT_DATA or path.startswith((PACKS_DIR,) + SOURCE_DIRS): continue
        out[path] = (hashes.of_blob(blob, lambda: git(repo, 'cat-file', 'blob', blob, text=False).stdout), int(size))
    hashes.save()
    return out


def history_find(repo, path, sha):
    """(commit, git blob) of `path` as some commit of the store holds it with this sha256 (a grid pruned from the tree, a
    map replaced), or (None, None)."""
    try:
        commits = git(repo, 'log', '--all', '--format=%H', '--', path).stdout.split()
    except subprocess.CalledProcessError:
        return None, None
    hashes = Hashes(repo)
    try:
        for c in commits:
            blob = git(repo, 'rev-parse', '-q', '--verify', f'{c}:{path}', check=False).stdout.strip()
            if blob and hashes.of_blob(blob, lambda: git(repo, 'cat-file', 'blob', blob, text=False).stdout) == sha:
                return c, blob
    finally:
        hashes.save()
    return None, None


def history_blob(repo, path, sha):
    return history_find(repo, path, sha)[1]


def history_commit(repo, path, sha):
    return history_find(repo, path, sha)[0]


def from_history(repo, path, sha):
    """The bytes of `path` with this sha256 from the store's history, or None."""
    blob = history_blob(repo, path, sha)
    return git(repo, 'cat-file', 'blob', blob, text=False).stdout if blob else None


# --- which file goes where -------------------------------------------------------------------------------------------

def by_sha(files, prefix, sha):
    return next((p for p, v in sorted(files.items()) if p.startswith(prefix) and v['sha256'] == sha), None)


def seed_digest(root=ROOT):
    """The sha256 of the checkout's map seed, data/map (ADR 0265: the map is the repository's own); None where there is none."""
    from bake.shared import map_seed
    path = os.path.join(root, 'data', 'map')
    return map_seed.file_digest(path, 'sha256') if map_seed.is_seed(path) else None


def placed(root=ROOT, record=None):
    """The files pull copies out of the store, as entries {where: 'placed', path (in the store), file (the copy),
    sha256, bytes}; an entry with `why` and no path where a checkout without a map seed has a world of a map the record
    lacks. With a seed the map is the repository's own: a world baked from another state of it is bake.needs' stale world."""
    record = record if record is not None else (load_record(root) or {})
    files, made, out = record.get('files', {}), world_made(root), []
    def add(path, file):
        out.append({'where': 'placed', 'store': 'placed', 'path': path, 'file': file, **files[path]})
    m = 'data/map' if seed_digest(root) else None
    m = m or (by_sha(files, 'maps/', made['map_sha256']) if made['map_sha256'] else None)
    if not m and not made['map_sha256'] and made['map_sha1']:
        # A bake from before 2026-10-18 names its map by sha1 only (world.json is a land file: found.json's stamp
        # changes with it, so it is not edited by hand): the store's map of that sha1.
        repo = store_paths.store_repo()
        m = next((p for p in sorted(files) if p.startswith('maps/') and p.endswith('.xml')
                  and os.path.isfile(os.path.join(repo, p)) and digest(os.path.join(repo, p), 'sha1') == made['map_sha1']), None)
        if not m:
            out.append({'where': 'placed', 'store': 'placed', 'path': f'maps/ (sha1 {made["map_sha1"]})', 'file': map_file(),
                        'why': 'no map of this sha1 in the store checkout'})
    # The map is read in the store checkout itself (map.conf, store_paths.map_path()), not copied out (S1): only
    # a bake's map the store lacks is named here.
    if not m and made['map_sha256']:
        out.append({'where': 'placed', 'store': 'placed', 'path': f'maps/ (sha256 {made["map_sha256"]})', 'file': map_file(),
                    'sha256': made['map_sha256'], 'why': 'neither data/map nor a map of data/store.json has this sha256'})
    # The grid is a file of the world pack (BAKE.14): pull_packs() puts it, pack_report() checks it. A record from before
    # the world branch (its world entry has no `branch`) still names it apart, as world/height_fine-<sha8>.bin of the
    # main tree or its history: until the release that moves the world to the branch lands everywhere.
    legacy = not ((record.get('packs') or {}).get('world') or {}).get('branch')
    g = by_sha(files, 'world/height_fine-', made['grid_sha256']) if legacy and made['grid_sha256'] else None
    if g: add(g, os.path.join(root, 'data/world/height_fine.bin'))
    arda = store_paths.arda_pulled(root)  # where pull copies the Arda inputs out to and push reads them from
    if arda:
        for p in sorted(files):
            if p.startswith('arda/'): add(p, os.path.join(arda, p[len('arda/'):]))
    return out


# --- the world branch (WORLD_BRANCH) ---------------------------------------------------------------------------------

def git_bytes(repo, rev, path):
    """The bytes of `path` at commit `rev` of the store, or None (no such commit here, or no such file in it)."""
    if not rev: return None
    r = git(repo, 'cat-file', 'blob', f'{rev}:{path}', check=False, text=False)
    return r.stdout if r.returncode == 0 else None


def has_commit(repo, rev):
    return bool(rev) and git(repo, 'cat-file', '-e', f'{rev}^{{commit}}', check=False).returncode == 0


def world_head(repo, ref=WORLD_REF):
    """The world branch's commit as last fetched (WORLD_REF; WORLD_PREV_REF for the release before it), or None."""
    r = git(repo, 'rev-parse', '-q', '--verify', ref, check=False)
    return r.stdout.strip() if r.returncode == 0 else None


def fetch_world(repo):
    """Fetch the world branch and world-prev from GitHub into WORLD_REF and WORLD_PREV_REF (force-pushed by each release,
    so the fetch is forced; a branch GitHub lacks is dropped here too). Returns the world branch's commit, or None."""
    listed = git(repo, 'ls-remote', '--heads', 'origin', WORLD_BRANCH, WORLD_PREV_BRANCH, check=False).stdout
    heads = {line.split('\t', 1)[1] for line in listed.split('\n') if '\t' in line}
    for branch, ref in ((WORLD_BRANCH, WORLD_REF), (WORLD_PREV_BRANCH, WORLD_PREV_REF)):
        if f'refs/heads/{branch}' in heads:
            git(repo, 'fetch', '-q', 'origin', f'+refs/heads/{branch}:{ref}')
        else:
            git(repo, 'update-ref', '-d', ref, check=False)
    return world_head(repo)


def world_store(repo, rev):
    """The store name (packs/world-<id8>) of the world pack commit `rev` holds, or None."""
    if not has_commit(repo, rev): return None
    names = [p for p in git(repo, 'ls-tree', '--name-only', f'{rev}:{PACKS_DIR}', check=False).stdout.split('\n')
             if p.startswith('world-') and p.endswith('.json')]
    return PACKS_DIR + names[0][:-5] if len(names) == 1 else None


def world_rev(repo, entry):
    """The commit a record's world entry can be read from: its own `commit` where this store checkout has it, else the
    world branch or world-prev as fetched where one holds the same manifest; None where none does (two later releases
    replaced it)."""
    for rev in (entry.get('commit'), world_head(repo), world_head(repo, WORLD_PREV_REF)):
        data = git_bytes(repo, rev, entry['store'] + '.json')
        if data is not None and hashlib.sha256(data).hexdigest() == entry['sha256']:
            return rev
    return None


def kept_world(repo, root):
    """The store commit of the world this checkout's data/store.json records (before this push rewrites it), when the
    store checkout has that commit (it was on world or world-prev as fetched); else None."""
    entry = ((load_record(root) or {}).get('packs') or {}).get('world') or {}
    commit = entry.get('commit')
    return commit if entry.get('branch') == WORLD_BRANCH and has_commit(repo, commit) else None


def main_world(repo, root):
    """FIX.853: the store commit of the world Indemma's main names (data/store.json at origin/main, as last fetched in ROOT),
    when this store checkout has it; else None (no git checkout, no such ref, or the commit is gone). A package that pushes
    its world more than once (a resumed publish, doors 2026-12-03) carries its own first world in its record by then: the
    world kept on world-prev must still be main's, or every branch's store check fails until the package lands."""
    r = subprocess.run(['git', '-C', root, 'show', 'refs/remotes/origin/main:data/store.json'], capture_output=True, text=True)
    if r.returncode != 0:
        return None
    try:
        entry = (json.loads(r.stdout).get('packs') or {}).get('world') or {}
    except (ValueError, AttributeError):
        return None
    commit = entry.get('commit')
    return commit if entry.get('branch') == WORLD_BRANCH and has_commit(repo, commit) else None


def send_world(repo, root, pk, message):
    """The world branch becomes one commit, no parent, holding this checkout's world pack (packs/world-<id8>/ and its
    manifest), force-pushed to GitHub: the land a release replaces leaves the store's history (the user, 2026-10-29).
    Returns the commit."""
    commit = store_upload.build_world_commit(sys.modules[__name__], repo, root, pk, message)
    # The release the branch holds goes to world-prev first, in the same push: never a moment with neither on GitHub.
    # FIX.791 9a: world-prev keeps the world this checkout's record names (main's, in a package) wherever the store has
    # it, not merely the branch's head: on 2026-12-02 two failed packages pushed in turn, the second rotated the first
    # failed one onto world-prev and main's own world off both refs, and every later package failed at its sync.
    # FIX.853: main's world first (origin/main's record), wherever the store has it: the record here may already name a world
    # this package pushed on an earlier attempt.
    replaced = main_world(repo, root) or kept_world(repo, root) or world_head(repo)
    refs = [f'+{commit}:refs/heads/{WORLD_BRANCH}']
    if replaced and replaced != commit:
        refs.append(f'+{replaced}:refs/heads/{WORLD_PREV_BRANCH}')
    r = git(repo, 'push', '-q', '--atomic', 'origin', *refs, check=False)
    if r.returncode != 0:
        raise Stop(f'git push of the world branch failed:\n{(r.stdout + r.stderr).strip()}')
    git(repo, 'update-ref', WORLD_REF, commit)
    if replaced and replaced != commit:
        git(repo, 'update-ref', WORLD_PREV_REF, replaced)
        print(f'world    the release it replaces, {world_store(repo, replaced)} at {replaced[:12]}, kept on {WORLD_PREV_BRANCH}')
    return commit


def drop_world_from_main(repo):
    """git rm the world packs and the grids from the store's main tree: they live on the world branch now (the main
    branch's history keeps the old ones until the user's one-time cleanup). Returns how many paths went."""
    gone = sorted(glob.glob(os.path.join(repo, PACKS_DIR, 'world-*')) + glob.glob(os.path.join(repo, 'world', 'height_fine-*.bin')))
    for path in gone:
        git(repo, 'rm', '-r', '-q', '--cached', '--ignore-unmatch', os.path.relpath(path, repo))
        shutil.rmtree(path) if os.path.isdir(path) else os.remove(path)
        print(f'removed  {os.path.relpath(path, repo)} from the main tree (the world branch holds the baked world)')
    return len(gone)


# --- the previous copies a pull replaces (one keeper) ------------------------------------------------------------------

def kept_root():
    return os.path.join(store_paths.storage(), KEPT_DIR)


def keep_previous(root, files, label):
    """Copy `files` (paths under `root`, the checkout or the folder beside it, as they are before a pull replaces them)
    into one dated set under storage/store-kept/, with kept.json naming them and `root`; prune to the newest
    KEEP_PREVIOUS sets. Returns the set's folder."""
    files = [f for f in sorted(set(files)) if os.path.isfile(os.path.join(root, f))]
    if not files: return None
    name = f'{datetime.datetime.now().strftime("%Y%m%d-%H%M%S")}-{label}'
    n = 1
    while os.path.exists(os.path.join(kept_root(), name)):
        n += 1; name = f'{datetime.datetime.now().strftime("%Y%m%d-%H%M%S")}-{label}-{n}'
    base = os.path.join(kept_root(), name)
    for rel in files:
        target = os.path.join(base, rel)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        shutil.copy2(os.path.join(root, rel), target)
    with open(os.path.join(base, 'kept.json'), 'w') as f:
        json.dump({'made': datetime.datetime.now().isoformat(timespec='seconds'), 'label': label,
                   'checkout': root, 'files': files}, f, indent=1)
    print(f'kept     {len(files)} files as they were in {base} (tools/store.sh restore {name} puts them back)')
    for old in kept_sets()[:-KEEP_PREVIOUS]:
        shutil.rmtree(os.path.join(kept_root(), old['name']), ignore_errors=True)
    return base


def kept_sets():
    """The kept sets, oldest first: [{name, made, label, files}]."""
    out = []
    for name in sorted(os.listdir(kept_root())) if os.path.isdir(kept_root()) else []:
        info = store_paths.read_json(os.path.join(kept_root(), name, 'kept.json'), missing_ok=True)
        if isinstance(info, dict): out.append({'name': name, **info})
    return out


def restore(name):
    """Put a kept set's files back where they were (kept.json's `checkout`; `name`: the set's folder, or a unique
    prefix)."""
    sets = [k for k in kept_sets() if k['name'].startswith(name)]
    if len(sets) != 1:
        raise Stop(f'no single kept set {name!r}; the sets: ' + (', '.join(k['name'] for k in kept_sets()) or 'none'))
    k = sets[0]
    for rel in k['files']:
        put(os.path.join(k['checkout'], rel), src=os.path.join(kept_root(), k['name'], rel))
    print(f'restored {len(k["files"])} files of {k["name"]} into {k["checkout"]}')
    return 0


def legacy_kept(root):
    """The <file>.before-pull copies the old keepers left in the packs' folders."""
    out = []
    for _, folder, _ in PACKS:
        for d, _, files in os.walk(os.path.join(root, folder)):
            out += [os.path.relpath(os.path.join(d, f), root) for f in files if f.endswith(LEGACY_KEPT)]
    return sorted(out)


# --- the packs (PACKS) -----------------------------------------------------------------------------------------------

def pack_spec(name):
    return next(p for p in PACKS if p[0] == name)


def pack_of(path):
    """The pack a checkout path belongs to, or None."""
    if path.startswith(NOT_IN_PACKS) or path.endswith(SKIP_SUFFIXES): return None
    for name, folder, names in PACKS:
        if names is not None:
            if path.rsplit('/', 1)[0] == folder and path.rsplit('/', 1)[-1] in names: return name
        elif path.startswith(folder + '/'):
            return name
    return None


def pack_files(root, name):
    """{path in the pack's folder: checkout path} of the pack's files here (plain files, no links followed)."""
    _, folder, names = pack_spec(name)
    base, out = os.path.join(root, folder), {}
    if names is not None:
        for n in names:
            f = os.path.join(base, n)
            if os.path.isfile(f) and not os.path.islink(f): out[n] = f'{folder}/{n}'
        return out
    for d, dirs, files in os.walk(base):
        dirs[:] = sorted(x for x in dirs if not x.startswith('.') and not os.path.islink(os.path.join(d, x)))
        for f in sorted(files):
            rel = os.path.relpath(os.path.join(d, f), root).replace(os.sep, '/')
            if pack_of(rel) == name and not os.path.islink(os.path.join(d, f)): out[rel[len(folder) + 1:]] = rel
    return out


def gitignore_block():
    """The lines .gitignore holds for the packs: exactly the files moved out of git."""
    lines = ['# STORE-PACKS: made by `tools/store.sh gitignore` from tools/store_check.py PACKS. Kept in indemma-store,',
             '# named in data/store.json "packs", put here by tools/store.sh pull (docs/setup.md "The shared store").']
    for name, folder, names in PACKS:
        lines += [f'/{folder}/{n}' for n in names] if names is not None else [f'/{folder}/']
    lines += ['*.before-pull', '# STORE-PACKS end']
    return '\n'.join(lines) + '\n'


def common_dir(root):
    try:
        return git(root, 'rev-parse', '--path-format=absolute', '--git-common-dir').stdout.strip() or None
    except (OSError, subprocess.CalledProcessError):
        return None


def main_checkout(root):
    """The main checkout when `root` is a worktree of it; None in the main checkout or outside git."""
    common = common_dir(root)
    if not common or os.path.basename(common) != '.git': return None
    main = os.path.dirname(common)
    return main if os.path.realpath(main) != os.path.realpath(root) and os.path.isdir(main) else None


def renamed_cache(common, name):
    """<common>/<name>, a cache in the git common dir; the same cache under the project's old name (bake/shared/paths.py
    OLD_NAMES) is copied there first, so the rename costs no rehash of the store (a copy: a checkout still on the old
    code keeps its own)."""
    new = os.path.join(common, name)
    for old in store_paths.name_variants(name)[1:]:
        if not os.path.exists(new) and os.path.exists(os.path.join(common, old)):
            shutil.copy2(os.path.join(common, old), new + '.part')
            os.replace(new + '.part', new)
    return new


class Sums:
    """sha256 of files by device, inode, size, mtime and ctime (FIX.346: copy2 keeps the mtime and freed inodes are reused,
    only a new file's ctime is new), kept in the git common dir (indemma-store-sums.json); hard links share one entry."""
    LIMIT = 60000

    def __init__(self, root):
        common = common_dir(root)
        self.file = renamed_cache(common, 'indemma-store-sums.json') if common else None
        self.cache, self.dirty = (load_cache(self.file, {}) if self.file else {}), False

    def of(self, file):
        st = os.stat(file)
        key = f'{st.st_dev}:{st.st_ino}:{st.st_size}:{st.st_mtime_ns}:{st.st_ctime_ns}'
        if key not in self.cache: self.cache[key] = digest(file); self.dirty = True
        return self.cache[key]

    def save(self):
        if not (self.dirty and self.file): return
        items = list(self.cache.items())[-self.LIMIT:]
        try:
            part = part_name(self.file)
            with open(part, 'w') as f: json.dump(dict(items), f)
            os.replace(part, self.file)
        except OSError:
            pass
        self.dirty = False


def manifest_text(name, folder, files, stamp=None):
    """A pack's manifest: one line a file, so that the store's history of it reads well. `stamp`: what the pack was made
    from (the world pack: the sha256 of the bake's manifest, data/world/manifest.json, its inputs and code)."""
    head = {'pack': name, 'folder': folder, 'count': len(files), 'bytes': sum(v[1] for v in files.values())}
    if stamp: head['inputs'] = stamp
    head = json.dumps(head)
    body = ',\n'.join(f'\t{json.dumps(p)}: {json.dumps({"sha256": s, "bytes": b})}' for p, (s, b) in sorted(files.items()))
    return head[:-1] + ', "files": {\n' + body + '\n}}\n'


class Pack:
    """One pack as this checkout has it: files {path in the folder: (sha256, bytes)}, its store name (world-<id8> for
    the world pack), its manifest's text and sha256."""

    def __init__(self, root, name, sums, repo=None):
        self.name, self.folder = name, pack_spec(name)[1]
        self.paths = pack_files(root, name)
        self.files = {p: (sums.of(os.path.join(root, c)), os.path.getsize(os.path.join(root, c))) for p, c in self.paths.items()}
        # A release checkout holds only the release set (FEAT.440, ADR 0196): the pack it sends is the library's version
        # this checkout pulled with its own files over it; a library file it lacks stays (it never removes one).
        self.library_only = set()
        if repo and name != 'world' and release_set.mode(root) == 'release':
            entry = ((load_record(root) or {}).get('packs') or {}).get(name)
            for p, v in ((manifest_of(repo, entry) if entry else None) or {}).items():
                if p not in self.files:
                    self.files[p] = (v['sha256'], v['bytes']); self.library_only.add(p)
        stamp = None
        if name == 'world':
            ident = hashlib.sha256(''.join(f'{p} {s}\n' for p, (s, _) in sorted(self.files.items())).encode()).hexdigest()
            self.store_name = f'world-{ident[:8]}'
            bake = os.path.join(root, self.folder, 'manifest.json')
            stamp = digest(bake) if os.path.isfile(bake) else None
        else:
            self.store_name = name
        self.text = manifest_text(self.store_name, self.folder, self.files, stamp)
        self.sha256 = hashlib.sha256(self.text.encode()).hexdigest()
        self.made_of, self.unfit = house_pack.held(root, self.folder) if name == house_pack.PACK and self.files else (None, [])

    @property
    def store(self): return PACKS_DIR + self.store_name

    def entry(self, commit=None):
        e = {'folder': self.folder, 'store': self.store, 'sha256': self.sha256, 'files': len(self.files),
             'bytes': sum(b for _, b in self.files.values())}
        if self.name == 'world': e.update({'branch': WORLD_BRANCH, 'commit': commit})
        if self.made_of: e['made_of'] = self.made_of
        return e


def tree_sha(repo, path):
    f = os.path.join(repo, path)
    return digest(f) if os.path.isfile(f) else None


def manifest_of(repo, entry):
    """The manifest a record's pack entry names ({path: {sha256, bytes}}), from the store's tree or its history; None
    when the store lacks it."""
    path = entry['store'] + '.json'
    if entry.get('branch'):
        data = git_bytes(repo, world_rev(repo, entry), path)
        return json.loads(data)['files'] if data is not None else None
    if tree_sha(repo, path) == entry['sha256']:
        data = open(os.path.join(repo, path), 'rb').read()
    else:
        data = from_history(repo, path, entry['sha256'])
    return json.loads(data)['files'] if data is not None else None


def checkout_state(root=ROOT):
    """One sha256 of the packs' files as they are here (path and sum each): tools/test_cache.py's key holds it, since
    git no longer sees them."""
    sums, h = Sums(root), hashlib.sha256()
    for name in PACK_NAMES:
        for p, c in sorted(pack_files(root, name).items()):
            h.update(f'{c} {sums.of(os.path.join(root, c))}\n'.encode())
    sums.save()
    return h.hexdigest()


def packs_record(root, repo, old):
    """data/store.json's "packs" for `tools/store.sh record`: each pack as this checkout has it where the store holds
    that version as its one current version (the main tree's pack, the world branch's commit), else the old record's
    entry. Returns (record, unsent pack names). A push records only the packs it sent (write_record(sent=...))."""
    sums, out, unsent = Sums(root), {}, []
    head = world_head(repo)
    for name in PACK_NAMES:
        pk = Pack(root, name, sums, repo)
        if name == 'world':
            data = git_bytes(repo, head, pk.store + '.json')
            current = data is not None and hashlib.sha256(data).hexdigest() == pk.sha256
        else:
            current = tree_sha(repo, pk.store + '.json') == pk.sha256
        if pk.files and current:
            out[name] = pk.entry(head if name == 'world' else None)
        else:
            if name in old: out[name] = old[name]
            if pk.files and old.get(name, {}).get('sha256') != pk.sha256: unsent.append(name)
    sums.save()
    return out, unsent


def pack_report(root, repo, record):
    """(counts {pack: (named, missing, differing, extra)}, missing, differing, extra {pack: paths}, notes, dropped: the
    files a pull placed that the current packs no longer name, which make the checkout stale until a pull keeps them away)."""
    packs, sums = record.get('packs', {}), Sums(root)
    counts, missing, differing, extra, notes = {}, [], [], {}, []
    before, dropped = load_placed(root), []
    for name, e in sorted(packs.items()):
        if name not in PACK_NAMES:
            notes.append(f'data/store.json names a pack {name} this tool does not know'); continue
        files = manifest_of(repo, e) if repo else None
        here = pack_files(root, name)
        if files is None:
            notes.append(f'pack {name}: its manifest {e["store"]}.json sha256 {e["sha256"][:12]} is not in the store '
                         f'checkout (tools/store.sh pull fetches it; the machine that made it runs push)')
            counts[name] = (e['files'], e['files'], 0, 0)
            missing.append({'where': 'pack', 'store': name, 'path': e['store'] + '.json', 'sha256': e['sha256'],
                            'file': os.path.join(root, e['folder'])})
            continue
        m, d = [], []
        held = release_set.allowed(root, name, files)
        for p, v in sorted(files.items()):
            file = os.path.join(root, e['folder'], p)
            row = {'where': 'pack', 'store': name, 'path': f'{e["folder"]}/{p}', 'file': file, 'sha256': v['sha256']}
            present = os.path.isfile(file) and not os.path.islink(file)
            if p not in held:
                if present: d.append({**row, 'why': 'outside the release set (a release checkout: tools/store.sh pull takes '
                                                 'it away; tools/assets.py adds it to the release)'})
                continue
            if not present: m.append(row)
            elif os.path.getsize(file) != v['bytes']: d.append({**row, 'why': f'{os.path.getsize(file)} bytes'})
            elif sums.of(file) != v['sha256']: d.append({**row, 'why': 'sha256 differs'})
        t, _ = dropped_files(root, repo, name, files, sums, before.get(name))
        dropped += t
        extra[name] = [c for p, c in sorted(here.items()) if p not in files and c not in set(t)]
        counts[name] = (len(held), len(m), len(d), len(extra[name]))
        missing += m; differing += d
    for name in PACK_NAMES:
        if name not in packs and pack_files(root, name):
            extra[name] = sorted(pack_files(root, name).values()); counts[name] = (0, 0, 0, len(extra[name]))
    sums.save()
    return counts, missing, differing, extra, notes, dropped


def part_name(file):
    """The temporary name a file is written under before it is renamed into place: one per process, so two callers
    (the verifier, a remote gate, a push: AGT.2) never write or remove each other's half-written file."""
    return f'{file}.{os.getpid()}.part'


def put(file, src=None, data=None, link=None):
    """Write a pack's file: a new file renamed over the old name, so another checkout's hard link to the old one is
    never written through (keep_previous() keeps the old copies first)."""
    os.makedirs(os.path.dirname(file), exist_ok=True)
    part = part_name(file)
    if os.path.lexists(part): os.remove(part)
    if link:
        try: os.link(link, part)
        except OSError: shutil.copy2(link, part)   # another filesystem (a worktree under /tmp): a copy
    elif src: shutil.copy2(src, part)
    else:
        with open(part, 'wb') as f: f.write(data)
    os.replace(part, file)


def unlink_pack_links(root, folders):
    """A pack folder (or a folder above it inside `root`) that is a symbolic link is taken away, the link only, never
    what it points at: a pull writes each file in place, and through a link it would write another checkout's files.
    Worktrees made before a pack moved into the store kept such a link (assets/emaceart -> the main checkout's, FIX.723).
    Returns the links taken away."""
    gone = []
    for folder in folders:
        parts = folder.strip('/').split('/')
        for i in range(1, len(parts) + 1):
            path = os.path.join(root, *parts[:i])
            if os.path.islink(path):
                os.unlink(path)
                gone.append('/'.join(parts[:i]))
                print(f'took away the link {"/".join(parts[:i])} (a pack folder is real files, never a link: FIX.723)')
                break
    return gone


def release_set_files(root=ROOT, repo=None):
    """{pack: set of checkout paths} a release holds, whatever this checkout's kind (FEAT.440, ADR 0196): the release set
    (data/release/<pack>.txt with sidecars and licences, tools/release_set.py) over each pack's library manifest as
    data/store.json names it; the world pack and a pack with no list whole. The release packer reads this, so a pack
    comes out the same from a release or a library checkout. A pack whose manifest the store lacks is left out."""
    repo = repo or store_paths.store_repo()
    out = {}
    for name, e in sorted(((load_record(root) or {}).get('packs') or {}).items()):
        files = manifest_of(repo, e)
        if files is None: continue
        chosen = None if name == 'world' else release_set.listed(root, name)
        held = set(files) if chosen is None else release_set.members(files, chosen)
        out[name] = {f'{e["folder"]}/{p}' for p in held}
    return out


def take_away_outside(root, outside, sums, park=False):
    """A release checkout (FEAT.440): take away each pack file here that the release set does not hold and that is the
    library's copy (the store keeps it). A file that differs from the library's, or that the library lacks, is left and
    named (this machine's own work). `park` (pull --release, "make this checkout exactly the release": a landing worktree,
    nobody's own work): those files too go, after a copy into a dated kept set the caller makes (tools/store.sh restore puts
    them back), so a package never fails on local leftovers (s1201a: 390 files). Returns (count taken away, [checkout paths
    left]); with `park`, (count, [paths parked]) and nothing left."""
    gone, left = 0, []
    for name, (e, files, held) in sorted(outside.items()):
        for p, c in sorted(pack_files(root, name).items()):
            if p in held: continue
            file, v = os.path.join(root, c), files.get(p)
            if v and os.path.getsize(file) == v['bytes'] and sums.of(file) == v['sha256']:
                os.remove(file); gone += 1
            elif v or park:
                left.append(c)
    return gone, left


# --- what pull placed, and the files a pack's new version dropped (FIX.769) ------------------------------------------
# A pull writes, per checkout, the version of each pack it placed: {pack: {sha256 (the manifest's), files: {path: sha256}}},
# in the checkout's own git dir (a worktree's own: each holds its own files; outside git, like release_set's store-set,
# and not in .godot, which the cleanup deletes). At the next pull a file under a pack's folder that this checkout got from
# the store and that the pack's current version no longer names is taken away, after a copy into the dated kept set.
PLACED_FILE = 'store-placed.json'


def placed_file(root):
    """<the checkout's own git dir>/store-placed.json; None where `root` is not the top of a git checkout (a folder
    inside another repository must not write into that one's git dir)."""
    top = git(root, 'rev-parse', '--show-toplevel', check=False).stdout.strip()
    if not top or os.path.realpath(top) != os.path.realpath(root): return None
    d = release_set.git_dir(root)
    return os.path.join(d, PLACED_FILE) if d else None


def load_placed(root):
    """The packs' versions the last pull placed here ({pack: {sha256, files}}), {} where none is recorded."""
    f = placed_file(root)
    data = load_cache(f, {}) if f else {}
    return data if isinstance(data, dict) else {}


def save_placed(root, placed_packs):
    f = placed_file(root)
    if not f: return
    part = part_name(f)
    with open(part, 'w') as out: json.dump(placed_packs, out)
    os.replace(part, f)


_history = {}


def store_history(repo, store):
    """{path: set of sha256} over every version of the pack manifest `store` (packs/<name>) the store's history holds
    (every branch): what a pull could ever have placed. Read once a process and history (all props versions: ~60 MB, well under a
    second)."""
    path = store + '.json'
    commits = git(repo, 'log', '--all', '--format=%H', '--', path, check=False).stdout.split()
    key = (repo, store, tuple(commits))
    if key in _history: return _history[key]
    out = {}
    if commits:
        listing = ''.join(f'{c}:{path}\n' for c in commits).encode()
        r = subprocess.run(['git', '-C', repo, 'cat-file', '--batch'], input=listing, capture_output=True, check=False)
        data, i = r.stdout, 0
        while i < len(data):
            nl = data.index(b'\n', i)
            head = data[i:nl].split()
            if len(head) < 3 or head[1] != b'blob':
                i = nl + 1; continue
            size = int(head[2]); body = data[nl + 1:nl + 1 + size]; i = nl + 1 + size + 1
            try:
                files = json.loads(body).get('files') or {}
            except ValueError:
                continue
            for p, v in files.items():
                if isinstance(v, dict) and v.get('sha256'): out.setdefault(p, set()).add(v['sha256'])
    _history[key] = out
    return out


def git_tracked(root, folder):
    """The checkout paths git tracks under `folder` (none outside git)."""
    r = git(root, 'ls-files', '-z', '--', folder, check=False)
    return set(p for p in r.stdout.split('\0') if p) if r.returncode == 0 else set()


def dropped_files(root, repo, name, files, sums, before=None):
    """The files of pack `name` here that its current manifest `files` no longer names: (taken, left), checkout paths.
    taken: not git-tracked and with the bytes pull placed (`before`, this checkout's record of the pack) or any version
    the store's history has for that path: pull takes them away. left: the rest that differ from every version the
    store had for that path (this machine's own work, named). A file the store never had at that path is new here
    (check lists it as extra), in neither list. The world pack: never (its own coherent keep)."""
    if name == 'world': return [], []
    folder = pack_spec(name)[1]
    here = {p: c for p, c in pack_files(root, name).items() if p not in files}
    if not here: return [], []
    tracked = git_tracked(root, folder)
    before = (before or {}).get('files') or {}
    history = None
    taken, left = [], []
    for p, c in sorted(here.items()):
        if c in tracked: continue
        file = os.path.join(root, c)
        previous_sha = before.get(p)
        actual_sha = sums.of(file) if previous_sha else None
        if previous_sha and actual_sha == previous_sha:
            taken.append(c)
            continue
        if history is None:
            history = store_history(repo, PACKS_DIR + name) if repo else {}
        known = history.get(p)
        if known and (actual_sha or sums.of(file)) in known:
            taken.append(c)
        elif previous_sha or known:
            left.append(c)
    return taken, left


def own_work(repo, name, p, file, src_tree, sums, before):
    """Whether a pack's file here may be this machine's own work, to be kept before a pull replaces it: newer than the store's
    copy, or, where the store's tree has no such file (a picture inside its .glb), of bytes no pull placed and no version had."""
    if os.path.isfile(src_tree):
        return os.path.getmtime(file) > os.path.getmtime(src_tree)
    sha = sums.of(file)
    return sha != ((before or {}).get('files') or {}).get(p) and sha not in store_history(repo, PACKS_DIR + name).get(p, ())


def remove_empty_dirs(root, paths, stops):
    """rmdir the folders the removed `paths` leave empty, up to (not including) the pack folders `stops`."""
    stops = {os.path.normpath(os.path.join(root, s)) for s in stops}
    for c in sorted(paths, key=lambda x: -x.count('/')):
        d = os.path.dirname(os.path.join(root, c))
        while os.path.normpath(d) not in stops and os.path.normpath(d).startswith(os.path.normpath(root) + os.sep):
            try: os.rmdir(d)
            except OSError: break
            d = os.path.dirname(d)


def pull_packs(root, repo, record, link_from=None, park=False):
    """Put each pack's version the record names here: its big files hard links to `link_from`'s (the main checkout)
    where those are the pack's (not the world pack's), else copies of the store checkout's, else from the store's
    history; the world pack from its commit on the world branch. A file of the folder the manifest lacks that this
    checkout got from the store (its record of what pull placed, else the store's history of the pack) is taken away,
    kept first (FIX.769, dropped_files()); one that differs is left and named; one the store never had is new here
    (check lists it). Before a file is replaced, the previous copies are kept (keep_previous()): the whole world pack as it
    was where any of its files changes, so that `restore` puts a coherent bake back; of the other packs a file newer
    than the store's copy (this machine's own work). Returns the paths not found."""
    packs, sums = record.get('packs', {}), Sums(root)
    unlink_pack_links(root, [e['folder'] for e in packs.values()])
    how, lost, writes, keep, outside, inside = {}, [], [], [], {}, {}
    before, after, dropped, dropped_left = load_placed(root), {}, [], []
    for name, e in sorted(packs.items()):
        files = manifest_of(repo, e)
        if files is None:
            lost.append(e['store'] + '.json')
            if name in before: after[name] = before[name]
            continue
        if name != 'world':
            t, l = dropped_files(root, repo, name, files, sums, before.get(name))
            dropped += t; dropped_left += l
        rev = world_rev(repo, e) if e.get('branch') else None
        inside[name] = store_inside.Inside(sys.modules[__name__], repo, e, files)
        changed = []
        held = release_set.allowed(root, name, files)
        outside[name] = (e, files, held)
        for p, v in sorted(files.items()):
            if p not in held: continue
            file, sp = os.path.join(root, e['folder'], p), f'{e["store"]}/{p}'
            here = os.path.isfile(file) and not os.path.islink(file)
            if here and os.path.getsize(file) == v['bytes'] and sums.of(file) == v['sha256']: continue
            src_tree = os.path.join(repo, sp)
            if here and not e.get('branch') and own_work(repo, name, p, file, src_tree, sums, before.get(name)):
                keep.append(f'{e["folder"]}/{p}')
            changed.append((p, v, file, sp, src_tree))
        if changed and e.get('branch'):
            keep += [f'{e["folder"]}/{p}' for p in pack_files(root, name)]
        for p, v, file, sp, src_tree in changed:
            writes.append((name, e, p, v, file, sp, src_tree, rev))
        if name != 'world':
            after[name] = {'sha256': e['sha256'], 'files': {p: v['sha256'] for p, v in files.items() if p in held}}
    kept_in, unbuilt = None, []
    if keep or dropped:
        kept_in = keep_previous(root, keep + dropped, 'before-pull')
    for c in dropped:
        os.remove(os.path.join(root, c))
    remove_empty_dirs(root, dropped, [e['folder'] for e in packs.values()])
    for name, e, p, v, file, sp, src_tree, rev in writes:
        done = None
        if rev:
            data = git_bytes(repo, rev, sp)
            if data is None:
                lost.append(f'{e["folder"]}/{p}'); continue
            put(file, data=data); done = 'from the world branch'
        if not done and link_from and name != 'world' and v['bytes'] >= LINK_BYTES and not p.endswith(NO_LINK):
            src = os.path.join(link_from, e['folder'], p)
            if (os.path.isfile(src) and not os.path.islink(src) and os.path.getsize(src) == v['bytes']
                    and sums.of(src) == v['sha256']):
                put(file, link=src); done = 'linked to the main checkout\'s'
        if not done:
            if os.path.isfile(src_tree) and os.path.getsize(src_tree) == v['bytes'] and sums.of(src_tree) == v['sha256']:
                put(file, src=src_tree); done = 'copied from the store checkout'
            else:
                data = None if rev else inside[name].of(p)
                done = 'taken out of the .glb that holds the same picture'
                if data is None:
                    data = from_history(repo, sp, v['sha256']); done = 'from the store\'s history'
                if data is None:
                    lost.append(f'{e["folder"]}/{p}')
                    if p in inside[name].index: unbuilt.append((f'{e["folder"]}/{p}', inside[name].index[p]['glb']))
                    continue
                put(file, data=data)
        how[done] = how.get(done, 0) + 1
    gone, kept_here = take_away_outside(root, outside, sums, park)
    if park and kept_here:
        parked_in = keep_previous(root, kept_here, 'release-leftovers')
        for c in kept_here:
            if os.path.isfile(os.path.join(root, c)): os.remove(os.path.join(root, c))
        print(f'parked   {len(kept_here)} files outside the release set that are not the library\'s copy (kept in '
              f'{os.path.basename(parked_in) if parked_in else "?"}: tools/store.sh restore puts them back)')
        kept_here = []
    sums.save()
    lost_files = set(lost)
    for name, rec in after.items():
        if 'files' in rec and name in packs:
            folder = packs[name]['folder']
            rec['files'] = {p: s for p, s in rec['files'].items() if f'{folder}/{p}' not in lost_files}
    save_placed(root, after)
    if dropped:
        print(f'took away {len(dropped)} files the packs\' new versions dropped (kept in '
              f'{os.path.basename(kept_in) if kept_in else "?"}: tools/store.sh restore puts them back; FIX.769)')
    for c in dropped_left[:10]:
        print(f'left     {c}: its pack\'s new version dropped it, and it is not the store\'s copy (this machine\'s own work)')
    if len(dropped_left) > 10: print(f'... and {len(dropped_left) - 10} more left')
    for k, n in sorted(how.items()): print(f'wrote    {n} files of the packs ({k})')
    if gone: print(f'took away {gone} files of the library that are not in the release set (a release checkout, FEAT.440; '
                   f'tools/store.sh pull --library holds them all)')
    for c in kept_here[:10]: print(f'left     {c}: not in the release set and not the library\'s copy (this machine\'s own work: '
                                   f'push it, or put it in the release set)')
    for p, model in unbuilt[:20]: print(f'cannot rebuild {p}: the store keeps it inside {model}, whose bytes there do not give it back')
    for p in lost[:20]: print(f'not in the store: {p} (the machine that has it runs tools/store.sh push)')
    if len(lost) > 20: print(f'... and {len(lost) - 20} more not in the store')
    world = packs.get('world', {})
    if world.get('branch') and world_rev(repo, world) is None:
        print(f'the world branch holds {world_store(repo, world_head(repo)) or "nothing"}, not this record\'s {world["store"]} '
              f'(commit {(world.get("commit") or "none")[:12]}): a later release replaced it and no release file gave it; merge indemma\'s main')
    return lost


# --- check -----------------------------------------------------------------------------------------------------------

def entry(store, path, **sums):
    return {'store': store, 'path': path, **{k: v for k, v in sums.items() if v is not None}}


def records(root=ROOT):
    """Every stored file the catalogues in git name, as {store, path, md5|sha256, bytes}: the Meshy kits' sources and
    the picture library. (data/store.json's files are compared on their own, in report().)"""
    out = []
    for file in sorted(glob.glob(os.path.join(root, 'data/props/meshy_kits/*.json'))):
        data = store_paths.read_json(file)
        for _, _, v in store_paths.sources(data):
            if isinstance(v, dict): out.append(entry('meshy', v['path'], md5=v.get('md5'), bytes=v.get('bytes')))
            else: out.append(entry('meshy', v))
    lib = os.path.join(root, 'data/images/library.json')
    if os.path.isfile(lib):
        for im in store_paths.read_json(lib)['images']:
            d = im['id'].rsplit('/', 1)[0] + '/' if '/' in im['id'] else ''
            out.append(entry('images', d + im['file'], sha256=im.get('sha256')))
    seen, unique = set(), []
    for e in out:   # several catalogues may name one file
        if (e['store'], e['path']) not in seen:
            seen.add((e['store'], e['path'])); unique.append(e)
    return unique


def compare(entries, where, known=None):
    """(missing, differing, present) lists of entries; size first, so a wrong size is not hashed. An entry's file is
    its own `file`, else `path` in the folder `where[store]`. `known` ({file: sha256}) spares hashing a file whose
    sha256 is known already."""
    missing, differing, present = [], [], []
    known = known or {}
    for e in entries:
        file = e.get('file')
        if not file:
            base = where.get(e['store'])
            file = os.path.join(base, e['path']) if base else None
        e = {**e, 'file': file or '(no folder for this store here)'}
        if e.get('why') or not file or not os.path.isfile(file): missing.append(e); continue
        algo = 'md5' if 'md5' in e else 'sha256' if 'sha256' in e else None
        if 'bytes' in e and os.path.getsize(file) != e['bytes']: differing.append({**e, 'why': f'{os.path.getsize(file)} bytes'})
        elif algo and (known.get(file) if algo == 'sha256' and file in known else digest(file, algo)) != e[algo]:
            differing.append({**e, 'why': f'{algo} differs'})
        else: present.append(e)
    return missing, differing, present


def report(root=ROOT, where=None):
    """The whole comparison: the store checkout against data/store.json, the copies pull makes, and the catalogues
    against keep/ (a source not on this machine is a note, not a failure)."""
    where = where or {n: store_paths.store(n) for n in store_paths.STORES}
    repo, record = store_paths.store_repo(), load_record(root)
    have_repo = store_paths.has_store_repo()
    counts, missing, differing, extra, notes, dropped = {}, [], [], {}, [], []
    notes.append(f'a {release_set.mode(root)} checkout: its packs hold '
                 + ('every library file' if release_set.mode(root) == 'library' else 'the release set (data/release/)'))
    def count(name, named, m, d, x, folder):
        counts[name] = {'named': named, 'present': named - m - d, 'missing': m, 'differing': d, 'extra': x, 'folder': folder}

    work = working_files(repo) if have_repo else {}
    if not have_repo:
        notes.append(f'no store checkout at {repo}: git clone {REPO_URL} {repo} (docs/setup.md), then tools/store.sh pull')
    if record is None:
        notes.append(f'no {RECORD} in this checkout')
    if have_repo and record is not None:
        files = record.get('files', {})
        ents = [{'where': 'store', 'store': 'store', 'path': p, **v} for p, v in sorted(files.items())]
        # Not in the tree but in the history (a grid pruned since this record was written): there, pull finds it.
        m = [e for e in ents if e['path'] not in work and not history_blob(repo, e['path'], e['sha256'])]
        d = [{**e, 'file': os.path.join(repo, e['path']), 'why': 'sha256 differs'} for e in ents
             if e['path'] in work and work[e['path']][0] != e['sha256']]
        for e in m: e['file'] = os.path.join(repo, e['path'])
        extra['store'] = sorted(p for p in work if p not in files)
        missing += m; differing += d
        count('store', len(ents), len(m), len(d), len(extra['store']), repo)
    if record is not None:
        pe = placed(root, record)
        m, d, _ = compare(pe, {})
        missing += m; differing += d
        count('placed', len(pe), len(m), len(d), 0, 'map, grid, Arda inputs')
        pc, m, d, x, n, dropped = pack_report(root, repo if have_repo else None, record)
        missing += m; differing += d; notes += n
        for name, (named, nm, nd, nx) in pc.items():
            count(f'pack {name}', named, nm, nd, nx, pack_spec(name)[1]); extra[f'pack {name}'] = x.get(name, [])
        differing += [{'where': 'pack', 'store': house_pack.PACK, 'path': house_pack.TABLE, 'file': os.path.join(root, house_pack.TABLE), 'why': why}
                      for why in house_pack.faults(root, record)]

    cat = records(root)
    known = {os.path.join(repo, p): v[0] for p, v in work.items()}
    m, d, _ = compare(cat, where, known)
    for e in m + d: e['where'] = 'catalogue'
    differing += d
    if m:
        notes.append(f'{len(m)} sources the catalogues name are not in keep/ here, e.g. {m[0]["file"]} (keep/ is per machine, '
                     f'synced by hand; tools/store.sh check --json lists them)')
    for s in ('meshy', 'images', 'tripo'):
        named = sum(e['store'] == s for e in cat)
        if named or os.path.isdir(where.get(s, '')):
            count(s, named, sum(e['store'] == s for e in m), sum(e['store'] == s for e in d), 0, where.get(s, ''))

    if have_repo and record is not None:
        notes += world_notes(root, repo, record)
    for k in kept_sets():
        notes.append(f'kept set {k["name"]}: {len(k["files"])} files as they were before a pull ({k.get("made", "")}); '
                     f'tools/store.sh restore {k["name"]} puts them back')
    legacy = legacy_kept(root)
    if legacy:
        notes.append(f'{len(legacy)} old copies <file>{LEGACY_KEPT} from the keepers before 2026-10-29, e.g. {legacy[0]} '
                     f'(the keeper is storage/{KEPT_DIR} now; delete them when nothing needs them)')
    hard = [e for e in missing + differing if e.get('where') != 'old']
    return {'folders': {**where, 'repo': repo}, 'counts': counts, 'missing': missing, 'differing': differing,
            'extra': extra, 'dropped': dropped, 'notes': notes,
            'ok': not hard and not dropped and have_repo and record is not None}


def world_notes(root, repo, record):
    """What check says of the world pack: the record's commit against the world branch as fetched, and world.json's grid
    against the pack's height_fine.bin (one line naming both where they differ)."""
    e, notes = (record.get('packs') or {}).get('world'), []
    if not e: return notes
    if not e.get('branch'):
        notes.append(f'the world pack {e["store"]} is recorded in the store\'s main tree (before the world branch): '
                     f'the next release pushes it to the branch `{WORLD_BRANCH}`')
        return notes
    head = world_head(repo)
    if head != e.get('commit'):
        notes.append(f'the world branch (as fetched) holds {world_store(repo, head) or "nothing"} at {(head or "none")[:12]}, this '
                     f'record {e["store"]} at {(e.get("commit") or "none")[:12]}' +
                     ('' if world_rev(repo, e) else ': gone from the store (a later release replaced it), merge indemma\'s main'))
    files = manifest_of(repo, e)
    grid = world_made(root)['grid_sha256']
    if files is not None and grid and (files.get('height_fine.bin') or {}).get('sha256') != grid:
        notes.append(f'world.json names the grid sha256 {grid[:12]}, the world pack {e["store"]} holds '
                     f'{((files.get("height_fine.bin") or {}).get("sha256") or "none")[:12]}')
    return notes


def show(rep, full=False):
    lines = [f'{"":22} {"named":>6} {"here":>6} {"missing":>8} {"differ":>7} {"extra":>7}   folder']
    for s, c in rep['counts'].items():
        lines.append(f'{s:22} {c["named"]:>6} {c["present"]:>6} {c["missing"]:>8} {c["differing"]:>7} {c["extra"]:>7}   '
                     f'{c["folder"]}')
    def row(e):
        return (f'  [{e.get("where", e["store"])}] {e["path"]}  {e.get("md5") or e.get("sha256", "")}'
                f'{"  (" + e["why"] + ")" if "why" in e else ""}\n      {e.get("file", "")}')
    for title, rows in (('missing', rep['missing']), ('differing', rep['differing'])):
        if rows: lines += ['', f'{title}:'] + [row(e) for e in (rows if full else rows[:40])]
        if rows and not full and len(rows) > 40: lines.append(f'  ... {len(rows) - 40} more (--full, or --json)')
    for s, rows in rep['extra'].items():
        if rows:
            what = ('in the store checkout, not in data/store.json (new here: tools/store.sh push sends them)' if s == 'store'
                    else f'{s}: in its folder, not in its manifest (new here: tools/store.sh push sends the pack)'
                    if s.startswith('pack ')
                    else s)
            lines += ['', f'{what}:'] + [f'  {p}' for p in (rows if full else rows[:20])]
            if not full and len(rows) > 20: lines.append(f'  ... {len(rows) - 20} more (--full, or --json)')
    if rep['dropped']:
        lines += ['', 'placed by a pull, no longer named by the current packs (tools/store.sh pull keeps them away in a kept set):']
        lines += [f'  {p}' for p in (rep['dropped'] if full else rep['dropped'][:20])]
        if not full and len(rep['dropped']) > 20: lines.append(f'  ... {len(rep["dropped"]) - 20} more (--full, or --json)')
    lines += [''] + [f'note: {n}' for n in rep['notes']]
    lines.append('OK: every file the records name is here' if rep['ok'] else
                 'NOT OK: files are missing, differ or were dropped by the current packs. tools/store.sh pull fetches what '
                 'the store has and keeps dropped files away; what it lacks is on another machine, which runs tools/store.sh push')
    return '\n'.join(lines)


# --- pull ------------------------------------------------------------------------------------------------------------

def need_repo():
    repo = store_paths.store_repo()
    if not store_paths.has_store_repo():
        raise Stop(f'no store checkout at {repo}.\n  git clone {REPO_URL} {repo}\n  (docs/setup.md; MUME_STORE_REPO names another place)')
    return repo


def remote_has_branch(repo):
    return bool(git(repo, 'ls-remote', '--heads', 'origin', BRANCH).stdout.strip())


def update_from_remote(repo):
    """Fast-forward the store checkout to GitHub's. Raises Stop when it cannot (its own commits not pushed, or a local
    change in the way)."""
    if not remote_has_branch(repo): return 'the store on GitHub is empty'
    git(repo, 'fetch', '-q', 'origin', BRANCH)
    if git(repo, 'rev-parse', '-q', '--verify', 'HEAD', check=False).returncode != 0:
        git(repo, 'checkout', '-q', '-B', BRANCH, f'origin/{BRANCH}')
        return 'checked out'
    r = git(repo, 'merge', '-q', '--ff-only', f'origin/{BRANCH}', check=False)
    if r.returncode != 0:
        raise Stop(f'the store checkout {repo} cannot fast-forward to GitHub\'s:\n{(r.stdout + r.stderr).strip()}\n'
                   f'  It has commits of its own, or a local change in the way: tools/store.sh push sends them first.')
    return 'up to date with GitHub'


def pull(root=ROOT, fetch=True, link_from=None, kind=None):
    """`fetch`: fast-forward the store checkout to GitHub's first. `link_from`: the checkout whose copies of the
    packs' big files are hard-linked (default: the main checkout when this is a worktree of it). `kind`: make this a
    'release' or 'library' checkout first (remembered; release_set.mode())."""
    repo = need_repo()
    if kind: release_set.set_mode(root, kind)
    print(f'checkout {root}: a {release_set.mode(root)} checkout (FEAT.440: tools/store.sh pull --library or --release)')
    print(f'store checkout {repo}: {update_from_remote(repo) if fetch else "not fetched (--local)"}')
    if fetch:
        head = fetch_world(repo)
        print(f'world branch: {world_store(repo, head) + " at " + head[:12] if head else "none on GitHub"}')
    record = load_record(root) or {}
    world = (record.get('packs') or {}).get('world') or {}
    if fetch and world.get('branch') and world.get('commit') and world_rev(repo, world) is None:
        print(f'world    {store_world_files.take(sys.modules[__name__], repo, world["store"], world["commit"])}')
    if record.get('packs'):
        pull_packs(root, repo, record, link_from if link_from is not None else main_checkout(root), park=(kind == 'release'))
    missing, differing, _ = compare([e for e in placed(root) if not e.get('why')], {})
    if differing:
        beside = store_paths.beside_checkout()
        keep_previous(beside, [os.path.relpath(e['file'], beside) for e in differing], 'before-pull-arda')
    for e in missing + differing:
        src = os.path.join(repo, e['path'])
        if os.path.isfile(src) and os.path.getsize(src) == e['bytes'] and digest(src) == e['sha256']:
            put(e['file'], src=src)
        else:
            data = from_history(repo, e['path'], e['sha256'])
            if data is None:
                print(f'not in the store: {e["path"]} sha256 {e["sha256"]} (the machine that has it runs tools/store.sh push)')
                continue
            put(e['file'], data=data)
        print(f'wrote    {e["file"]}  ({e["path"]})')
    rep = report(root)
    print(show(rep))
    return 0 if rep['ok'] else 1


# --- push ------------------------------------------------------------------------------------------------------------

def file_date(file):
    return datetime.datetime.fromtimestamp(os.path.getmtime(file)).strftime('%Y-%m-%d')


def plan(root, repo, work):
    """What push copies into the store checkout: (copies [(src, store path)], conflicts [(src, store path, why)],
    notes). Nothing is copied here: the new map and the Arda inputs."""
    copies, conflicts, notes = [], [], []
    shas = {v[0] for v in work.values()}
    def take(src, path):
        target = os.path.join(repo, path)
        if path not in work and not os.path.isfile(target): copies.append((src, path)); return
        theirs = work[path][0] if path in work else digest(target)
        mine = digest(src)
        if mine != theirs: conflicts.append((src, path, f'this machine sha256 {mine[:12]}, the store {theirs[:12]}'))

    made = world_made(root)
    mp = map_file()
    if os.path.isfile(mp):
        sha = digest(mp)
        if sha not in shas:
            name = f'maps/{os.path.splitext(os.path.basename(mp))[0]}-{file_date(mp)}-{sha[:8]}.xml'
            copies.append((mp, name)); notes.append(f'map {mp} -> {name} (maps/current.txt names it)')
            baked = sha == made['map_sha256'] if made['map_sha256'] else \
                (digest(mp, 'sha1') == made['map_sha1'] if made['map_sha1'] else True)
            if not baked:
                notes.append('  it is not the map world.json was baked from: bake again to use it')
    arda = store_paths.arda_pulled(root)  # where pull copies the Arda inputs out to and push reads them from
    if arda and os.path.isdir(arda):
        for sub in ('arda-dem', 'me-gis'):
            if os.path.isdir(os.path.join(arda, sub)):
                for rel in walk(os.path.join(arda, sub)):
                    take(os.path.join(arda, sub, rel), f'arda/{sub}/{rel}')
    return copies, conflicts, notes


def extra_maps(specs, work, notes):
    """push --add-map=FILE[:NAME]: copies [(FILE, maps/NAME)] of maps kept beside the current one (the Pandora map,
    MMapper's .mm2), never made current; one the store holds already (by sha256) is left."""
    shas, out = {v[0] for v in work.values()}, []
    for spec in specs:
        src, name = spec, ''
        if not os.path.isfile(spec) and ':' in spec: src, _, name = spec.rpartition(':')
        if not os.path.isfile(src): raise Stop(f'--add-map: no file {src}')
        sha = digest(src)
        if sha in shas: notes.append(f'map {src}: the store has it already'); continue
        stem, ext = os.path.splitext(os.path.basename(src))
        name = name or f'{stem}-{file_date(src)}-{sha[:8]}{ext}'
        if '/' in name: raise Stop(f'--add-map: a name, not a path: {name}')
        out.append((src, f'maps/{name}')); notes.append(f'map {src} -> maps/{name} (kept, not made current)')
    return out


def plan_packs(root, repo, only=None):
    """The packs push sends: (send [Pack], conflicts [(pack, why)], notes). A pack is sent whole when the store's tree
    lacks this version of it and holds no version or the one this checkout's record had (or, for the world pack, its
    own folder is new); a store version another branch pushed is a conflict."""
    old, sums = (load_record(root) or {}).get('packs', {}), Sums(root)
    send, conflicts, notes = [], [], []
    for name in PACK_NAMES:
        if only is not None and name not in only: continue
        pk = Pack(root, name, sums, repo)
        if not pk.files: continue
        if name == 'world':
            # The world branch holds one bake: this one is sent where the branch holds none or the one this checkout's
            # record names (or a record from before the branch); a release another branch pushed is a conflict.
            head = world_head(repo)
            held = world_store(repo, head)
            data = git_bytes(repo, head, held + '.json') if held else None
            theirs = hashlib.sha256(data).hexdigest() if data is not None else None
            if theirs == pk.sha256: continue
            grid = world_made(root)['grid_sha256']
            if grid and (pk.files.get('height_fine.bin') or (None,))[0] != grid:
                notes.append(f'pack world: data/world/height_fine.bin is not the grid world.json names ({grid[:12]}): not sent')
                continue
            mine = old.get(name, {})
            if theirs is None or theirs == mine.get('sha256') or not mine.get('branch'): send.append(pk)
            else: conflicts.append((pk, f'the world branch holds {held} (manifest sha256 {theirs[:12]}), not the release '
                                        f'this checkout\'s record names ({mine.get("store", "none")}): another release was '
                                        f'pushed; merge indemma\'s main first. If that release never landed on main (its '
                                        f'branch was dropped), --take-mine sends this one; the one it replaces stays on '
                                        f'{WORLD_PREV_BRANCH} one round'))
            continue
        theirs = tree_sha(repo, pk.store + '.json')
        if theirs == pk.sha256: continue
        big = [p for p, (_, b) in pk.files.items() if b > MAX_BYTES]
        if big:
            notes.append(f'pack {name}: files over GitHub\'s limit ({MAX_BYTES / 1e6:.0f} MB), the pack is not sent: '
                         + ', '.join(big[:5])); continue
        if theirs is None or theirs == old.get(name, {}).get('sha256'): send.append(pk)
        else: conflicts.append((pk, f'the store holds another version of pack {name} ({pk.store}.json sha256 '
                                    f'{theirs[:12]}), not the one this checkout\'s record names '
                                    f'({old.get(name, {}).get("sha256", "none")[:12]}): another branch pushed it'))
    sums.save()
    return send, conflicts, notes


def send_pack(root, repo, pk, prune=False):
    """The store's tree of the pack becomes this checkout's (changed and new files copied, files it lacks removed) and its
    manifest is written only when every file has there the digest it records, read from the bytes (FIX.346). A picture a .glb of the pack holds byte for byte is left out: the index beside the manifest
    says where it is (store_inside, FIX.2397). Returns (copied, removed, left out)."""
    base, copied, removed, bad = os.path.join(repo, pk.store), 0, 0, []
    # A file the store holds and this checkout lacks leaves the store only by --prune (ADR 0196: no tool removes a library
    # file). A checkout that is not whole (a pull that stopped, the mode set by hand) must not shrink the library
    # (FEAT.440 review, finding 4): refuse BEFORE anything is copied.
    gone, listed = [], store_paths.read_json(os.path.join(repo, pk.store + '.json'), missing_ok=True, default={}).get('files', {})
    if os.path.isdir(base) and not prune:
        for d, _dirs, files in os.walk(base):
            gone += [r for r in (os.path.relpath(os.path.join(d, f), base).replace(os.sep, '/') for f in files)
                     if r not in pk.files]
    if not prune:
        gone += [p for p in listed if p not in pk.files and not os.path.exists(os.path.join(base, p))]
    if gone:
        raise Stop(f'pack {pk.name}: {len(gone)} files in the store are not in this checkout ({", ".join(sorted(gone)[:3])}'
                   f'{" ..." if len(gone) > 3 else ""}); this push would remove them from the store and from its manifest. A '
                   f'checkout that is not whole does this (a pull that stopped, a mode set by hand): run tools/store.sh pull '
                   f'(--library for a library checkout), or push --prune where removing them is meant. Nothing was sent.')
    before = None
    if pk.library_only:
        entry = load_record(root)['packs'][pk.name]
        before = store_inside.Inside(sys.modules[__name__], repo, entry, manifest_of(repo, entry))

    def copy_in(paths):
        done = 0
        for p in paths:
            s, b = pk.files[p]
            target = os.path.join(base, p)
            if os.path.isfile(target) and os.path.getsize(target) == b and digest(target) == s: continue
            os.makedirs(os.path.dirname(target), exist_ok=True)
            part = part_name(target)
            if p in pk.library_only:
                data = before.of(p)
                if data is None: data = from_history(repo, f'{pk.store}/{p}', s)
                if data is None: bad.append(f'{pk.folder}/{p} (a library file this release checkout lacks; not in the store)'); continue
                with open(part, 'wb') as f: f.write(data)
            else:
                shutil.copy2(os.path.join(root, pk.folder, p), part)
            if digest(part) != s: os.remove(part); bad.append(f'{pk.folder}/{p}'); continue
            os.replace(part, target); done += 1
        return done

    models = sorted(p for p in pk.files if p.endswith(store_inside.MODEL))
    copied += copy_in(models)
    inside = {} if bad else store_inside.find(base, pk.files)
    copied += copy_in(sorted(p for p in pk.files if p not in inside and not p.endswith(store_inside.MODEL)))
    bad += [f'{pk.folder}/{p}' for p in inside if p not in pk.library_only and digest(os.path.join(root, pk.folder, p)) != pk.files[p][0]]
    if bad: raise Stop(f'pack {pk.name}: {len(bad)} files here lack the sha256 the push computed (a stale sum, or changed '
                       f'during the push); nothing was recorded, push again:\n' + '\n'.join(f'  {p}' for p in bad[:20]))
    if os.path.isdir(base):
        for d, dirs, files in os.walk(base, topdown=False):
            for f in files:
                rel = os.path.relpath(os.path.join(d, f), base).replace(os.sep, '/')
                if rel in inside: os.remove(os.path.join(d, f))
                elif rel not in pk.files: os.remove(os.path.join(d, f)); removed += 1
            if d != base and not os.listdir(d): os.rmdir(d)
    store_inside.write_index(repo, pk.store, inside)
    put(os.path.join(repo, pk.store + '.json'), data=pk.text.encode())
    return copied, removed, len(inside)


KEEP_RULE = ('meshy, images, tripo and the run-data folders (readings-runs, readings-sides, height-field) are sources: '
             'by the keep/ rule (2026-10-29) they live in keep/ beside the checkouts (tools/store_paths.py keep), never '
             'in the store. Nothing was copied.')


def push(root=ROOT, take_mine=False, keep_store=False, big=False, message=None, only=None, add_maps=None,
         everything=False, prune=False, stage_only=False):
    """`only`: of the packs, send these (a first push of a gigabyte goes in parts); the map, grid and Arda inputs are
    looked at each time. `everything` (--all) and a source folder in `only` are refused (KEEP_RULE)."""
    repo = need_repo()
    if everything or (only and set(only) & {*store_paths.STORES, *store_paths.FOLDERS}):
        raise Stop(KEEP_RULE)
    if only and set(only) - set(PACK_NAMES):
        raise Stop(f'no pack {", ".join(sorted(set(only) - set(PACK_NAMES)))}: {", ".join(PACK_NAMES)}')
    print(f'store checkout {repo}: {update_from_remote_or_note(repo)}')
    fetch_world(repo)
    work = working_files(repo)
    copies, conflicts, notes = plan(root, repo, work)
    copies += extra_maps(add_maps or [], work, notes)
    packs, pack_conflicts, pack_notes = plan_packs(root, repo, only)
    notes += pack_notes; texture_imports.refuse(root, [pk.folder for pk in packs + [p for p, _ in pack_conflicts]], Stop)  # FIX.588
    if (conflicts or pack_conflicts) and not (take_mine or keep_store):
        raise Stop('these files differ between this machine and the store; nothing was copied or pushed:\n' +
                   '\n'.join(f'  {path}\n      {src}  ({why})' for src, path, why in conflicts) +
                   ''.join(f'\n  {pk.store}\n      {why}' for pk, why in pack_conflicts) +
                   '\n  Look at both (for a pack: merge the branch that pushed it first). --keep-store keeps the '
                   'store\'s copies, --take-mine replaces them with this machine\'s (the store\'s history keeps the '
                   'old ones).')
    if take_mine:
        copies += [(src, path) for src, path, _ in conflicts]; packs += [pk for pk, _ in pack_conflicts]
    unfit = [f'  {pk.name}: {why}' for pk in packs for why in pk.unfit]
    if unfit:
        raise Stop(f'the house material pack is not what {house_pack.TABLE} says; nothing was copied or pushed:\n' + '\n'.join(unfit))
    for n in notes: print(n)
    sent = {}
    for pk in packs:
        if pk.name == 'world': continue
        c, r, held = send_pack(root, repo, pk, prune)
        sent[pk.name] = pk.entry()
        print(f'pack     {pk.name} -> {pk.store}: {len(pk.files)} files, {c} copied in, {r} removed, {held} left out (inside a .glb)')
    for src, path in copies:
        target = os.path.join(repo, path)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        shutil.copy2(src, target)
    if any(p.startswith('maps/') and src == map_file() for src, p in copies):
        newest = [p for src, p in copies if p.startswith('maps/') and src == map_file()][-1]
        with open(os.path.join(repo, 'maps', 'current.txt'), 'w') as f: f.write(os.path.basename(newest) + '\n')
    print(f'copied   {len(copies)} files into the store checkout')
    drop_world_from_main(repo)
    git(repo, 'add', '-A')
    staged = [p for p in git(repo, 'diff', '--cached', '--name-only', '-z', '--diff-filter=AM').stdout.split('\0') if p]
    sizes = {p: os.path.getsize(os.path.join(repo, p)) for p in staged}
    too_big = [p for p, s in sizes.items() if s > MAX_BYTES]
    if too_big:
        git(repo, 'reset', '-q')
        raise Stop('files over GitHub\'s limit (100 MB; this tool stops at 95 MB), nothing committed:\n' +
                   '\n'.join(f'  {p}  {sizes[p] / 1e6:.1f} MB' for p in too_big))
    total = sum(sizes.values())
    if total > BIG_PUSH and not big:
        git(repo, 'reset', '-q')
        raise Stop(f'{len(staged)} files, {total / 1e6:.0f} MB: more than {BIG_PUSH / 1e9:.0f} GB in one push; '
                   f'look at `git -C {repo} status`, then push again with --big')
    changed = [p for p in git(repo, 'diff', '--cached', '--name-only', '-z').stdout.split('\0') if p]
    if changed:
        tops = {}
        for p in changed:
            top = '/'.join(p.split('/')[:2]) if p.startswith(PACKS_DIR) else p.split('/', 1)[0]
            top = top.removesuffix(store_inside.SUFFIX).removesuffix('.json')
            tops[top] = tops.get(top, 0) + 1
        subject = message or f'store: {len(changed)} files from {socket.gethostname()} (' + \
            ', '.join(f'{t} {n}' for t, n in sorted(tops.items())) + ')'
        git(repo, 'commit', '-q', '-m', subject)
        print(f'commit   {len(changed)} files, {total / 1e6:.1f} MB added or changed')
    world = next((pk for pk in packs if pk.name == 'world'), None)
    if world is None and (only is None or 'world' in only):
        confirmed = confirmed_world(root, repo)
        if confirmed:
            sent['world'] = confirmed
            print(f'world    {confirmed["store"]} is on branch {WORLD_BRANCH} at {confirmed["commit"][:12]} already (an earlier push '
                  'reached GitHub): recorded, not sent again')
    if world is not None:
        msg = message or f'world: {world.store_name} from {socket.gethostname()} ({len(world.files)} files, {sum(b for _, b in world.files.values()) / 1e6:.1f} MB)'
        if stage_only:
            commit, replaced = store_upload.stage_world(sys.modules[__name__], repo, root, world, msg)
            sent['world'] = world.entry(commit)
            store_upload.save_staged(sys.modules[__name__], repo, commit, replaced)
            print(f'world    {world.store} staged locally at {commit[:12]} (ref {store_upload.staged_ref(commit)})')
        else:
            commit = send_world(repo, root, world, msg)
            sent['world'] = world.entry(commit)
            print(f'world    {world.store} -> branch {WORLD_BRANCH} at {commit[:12]} (force-pushed: the one bake the branch holds)')
    if git(repo, 'rev-parse', '-q', '--verify', 'HEAD', check=False).returncode == 0:
        send(repo)
    verify_sent(repo, {k: v for k, v in sent.items() if k != 'world'} if stage_only else sent)
    write_record(root, repo, sent)
    return 0


def origin_head(repo, branch):
    """The commit GitHub's `branch` points at now, asked of GitHub itself (ls-remote); None where it has no such branch or
    could not be asked."""
    r = git(repo, 'ls-remote', 'origin', f'refs/heads/{branch}', check=False)
    if r.returncode != 0:
        return None
    line = next((l for l in r.stdout.split('\n') if l.endswith(f'refs/heads/{branch}')), '')
    return line.split('\t', 1)[0] or None


def verify_sent(repo, sent):
    """FIX.788: a push says done only once GitHub holds what it sent. On 2026-12-02 00:41 a push on a full disk said
    `done` and wrote data/store.json naming a world commit GitHub never got; every store check failed after. Here: the
    world branch on GitHub points at the world entry's commit, the store branch at this checkout's HEAD, and each pack's
    manifest is in the commit that carries it. Anything else stops the push before the record is written."""
    missing = []
    world = sent.get('world')
    if world:
        at = origin_head(repo, WORLD_BRANCH)
        if at != world.get('commit'):
            missing.append(f'branch {WORLD_BRANCH} on GitHub is at {(at or "nothing")[:12]}, not the world commit '
                           f'{str(world.get("commit"))[:12]} just sent')
        elif git(repo, 'cat-file', '-e', f'{world["commit"]}:{world["store"]}.json', check=False).returncode != 0:
            missing.append(f'the world commit {world["commit"][:12]} lacks its manifest {world["store"]}.json')
    others = {name: entry for name, entry in sent.items() if name != 'world'}
    head = git(repo, 'rev-parse', '-q', '--verify', 'HEAD', check=False).stdout.strip()
    if head:
        at = origin_head(repo, BRANCH)
        if at != head:
            missing.append(f'branch {BRANCH} on GitHub is at {(at or "nothing")[:12]}, not this checkout\'s {head[:12]}')
        for name, entry in others.items():
            if git(repo, 'cat-file', '-e', f'{head}:{entry["store"]}.json', check=False).returncode != 0:
                missing.append(f'pack {name}: its manifest {entry["store"]}.json is not in {head[:12]}')
    elif others:
        missing.append('packs were sent but the store checkout has no commit')
    if missing:
        raise Stop('the push did not reach GitHub whole; data/store.json was NOT written (a full disk or a failed git push):\n' +
                   '\n'.join(f'  {m}' for m in missing) +
                   f'\n  Free space if a disk is full, look at `git -C {repo} status`, then run tools/store.sh push again.')


def update_from_remote_or_note(repo):
    """As update_from_remote, but a checkout with commits of its own is left as it is: send() rebases them."""
    try:
        return update_from_remote(repo)
    except Stop:
        return 'has commits of its own; they are sent below'


def send(repo):
    r = git(repo, 'push', '-q', '-u', 'origin', f'HEAD:{BRANCH}', check=False)
    where = git(repo, 'remote', 'get-url', 'origin', check=False).stdout.strip() or REPO_URL
    if r.returncode == 0: print(f'pushed   {git(repo, "rev-parse", "--short", "HEAD").stdout.strip()} to {where}'); return
    if remote_has_branch(repo):
        git(repo, 'fetch', '-q', 'origin', BRANCH)
        rb = git(repo, 'rebase', '-q', f'origin/{BRANCH}', check=False)
        if rb.returncode != 0:
            both = [p for p in git(repo, 'diff', '--name-only', '--diff-filter=U').stdout.split('\n') if p]
            git(repo, 'rebase', '--abort', check=False)
            raise Stop('the other machine pushed changes to the same files; nothing was pushed:\n' +
                       '\n'.join(f'  {p}' for p in both or ['(git did not name them)']) +
                       f'\n  Your commit is kept in {repo}. Look at both copies (git -C {repo} log -p origin/{BRANCH} -- FILE),'
                       ' keep the right one there, commit, and run tools/store.sh push again.')
        r = git(repo, 'push', '-q', '-u', 'origin', f'HEAD:{BRANCH}', check=False)
        if r.returncode == 0: print(f'pushed   (after taking the other machine\'s commits first) to {where}'); return
    raise Stop(f'git push failed:\n{(r.stdout + r.stderr).strip()}')


# --- the record ------------------------------------------------------------------------------------------------------

def write_record(root=ROOT, repo=None, sent=None):
    """data/store.json from the store checkout's HEAD: every file by path, sha256 and size, one line each, but the
    packs' (their manifests list them); and "packs": with `sent` (a push: {pack: entry}), the record's entries with only
    the packs this push sent replaced (BAKE.18: a push never re-records a pack from local state); without (`record`),
    packs_record()."""
    repo = repo or need_repo()
    files = head_files(repo)
    old = (load_record(root) or {}).get('packs', {})
    if sent is not None:
        packs, unsent = {**old, **sent}, []
    else:
        packs, unsent = packs_record(root, repo, old)
    commit = git(repo, 'rev-parse', 'HEAD', check=False).stdout.strip() or None
    head = {'_comment': 'tools/store.sh (tools/store_check.py): every file of the store repository indemma-store, '
                        'by its path there, sha256 and bytes, as its commit `commit` holds them, but the packs\' '
                        '(packs/); and in `packs` the version of each pack this Indemma commit uses: the checkout '
                        'folder, the store name, the sha256 of its manifest (packs/<store name>.json), its file count '
                        'and bytes. pull and check compare this machine against it; push rewrites it. On a merge '
                        'conflict here, take either side (in `packs`, the newer pack; for the world pack the one the world '
                        'branch holds, which tools/store.sh check names), run tools/store.sh pull, then tools/store.sh '
                        'record. A push writes only the entries of the packs it sent. FEAT.47, docs/setup.md',
            'store': REPO_URL, 'commit': commit}
    body = ',\n'.join(f'\t\t{json.dumps(p)}: {json.dumps({"sha256": s, "bytes": b})}' for p, (s, b) in sorted(files.items()))
    text = json.dumps(head, indent='\t')[:-2] + ',\n\t"files": {\n' + body + '\n\t}'
    if packs:
        text += ',\n\t"packs": {\n' + ',\n'.join(f'\t\t{json.dumps(p)}: {json.dumps(v)}' for p, v in sorted(packs.items())) + '\n\t}'
    text += '\n}\n'
    json.loads(text)
    with open(os.path.join(root, RECORD), 'w') as f: f.write(text)
    print(f'wrote    {RECORD}: {len(files)} files, {sum(b for _, b in files.values()) / 1e6:.1f} MB, {len(packs)} packs, '
          f'{sum(v["bytes"] for v in packs.values()) / 1e6:.1f} MB, store commit {(commit or "none")[:12]} '
          f'(commit it on your branch)')
    if unsent:
        print(f'not in the store yet, recorded as before or not at all: the packs {", ".join(unsent)} as this checkout '
              f'has them (tools/store.sh push sends them)')


# --- the map run.sh is given -----------------------------------------------------------------------------------------

def map_warning(path, root=ROOT):
    from bake.shared import map_seed
    made = world_made(root)
    if not os.path.exists(path) or not (made['map_sha256'] or made['map_sha1']): return ''
    seed = map_seed.is_seed(path)
    in_store = os.path.realpath(os.path.dirname(path)) == os.path.realpath(os.path.join(store_paths.store_repo(), 'maps'))
    if made['map_file'] and map_seed.file_name(path) != made['map_file'] and not in_store and not seed: return ''
    if seed:
        st = [os.stat(os.path.join(path, rel)) for rel in map_seed.files(path)]
        key = f'{os.path.realpath(path)}|{sum(s.st_size for s in st)}|{max(int(s.st_mtime) for s in st)}|{len(st)}'
    else:
        st = os.stat(path)
        key = f'{os.path.realpath(path)}|{st.st_size}|{int(st.st_mtime)}'
    try:
        common = git(HERE, 'rev-parse', '--path-format=absolute', '--git-common-dir').stdout.strip()
        cache_file = renamed_cache(common, 'indemma-map-sha.json')
    except (OSError, subprocess.CalledProcessError):
        cache_file = None
    cache = load_cache(cache_file, {}) if cache_file else {}
    if key not in cache:
        cache[key] = {'sha256': map_seed.file_digest(path, 'sha256'), 'sha1': map_seed.file_digest(path, 'sha1')}
        if cache_file:
            try:
                with open(cache_file, 'w') as f: json.dump(dict(list(cache.items())[-8:]), f)
            except OSError: pass
    have = cache[key]
    if made['map_sha256']:
        if have['sha256'] == made['map_sha256']: return ''
        want = f'sha256 {made["map_sha256"]}'
        got = f'sha256 {have["sha256"]}'
    else:
        if have['sha1'] == made['map_sha1']: return ''
        want, got = f'sha1 {made["map_sha1"]}', f'sha1 {have["sha1"]}'
    return (f'warning: the map {path} ({got}) is not the one the bake in data/world was made from ({want}, '
            f'world.json): rooms may be misplaced. tools/store.sh pull puts the bake\'s map beside the checkout.')


def world_ready(root=ROOT):
    """'' when data/world holds every file of the world pack data/store.json names, each by its sha256 (through Sums' cache:
    BAKE.17, in place of worktree_setup.sh's file count), else one line saying what differs and what to run. Files the pack
    does not name are not counted. '' where the store checkout or the pack's manifest is not here (nothing to hold it to)."""
    record = load_record(root) or {}
    entry = (record.get('packs') or {}).get('world')
    if not entry or not store_paths.has_store_repo():
        return ''
    repo = store_paths.store_repo()
    files = manifest_of(repo, entry)
    if files is None:
        return ''
    sums, off = Sums(root), []
    for p, v in sorted(files.items()):
        file = os.path.join(root, entry['folder'], p)
        if not os.path.isfile(file) or os.path.getsize(file) != v['bytes'] or sums.of(file) != v['sha256']:
            off.append(p)
    sums.save()
    if not off:
        return ''
    return (f'world pack: {len(off)} of {len(files)} files not those data/store.json\'s {entry["store"].split("/")[-1]} names '
            f'({", ".join(off[:4])}): tools/store.sh pull')


VERIFIED = 'verified.json'
VERIFIER = 'verify'


def verifier_key(root):
    """The code key of the check release step 10 runs (bake/tools/verify.py, its row VERIFIER of manifest.TOOL_CODE) as this checkout has
    it: each file it imports, recursively, by its syntax tree."""
    return manifest.tool_code(VERIFIER, root=(os.path.join(root, 'tools'), root), project=root)


def verified_stamp(folder, root):
    """What VERIFIED holds of FOLDER's world and this checkout's verifier."""
    def sum_of(name):
        f = os.path.join(folder, name)
        return digest(f) if os.path.isfile(f) else None
    return {'manifest_sha256': sum_of('manifest.json'), 'world_json_sha256': sum_of('world.json'),
            'verifier_key': verifier_key(root)}


def mark_verified(folder, root=ROOT, into=None):
    """Stamp FOLDER's world as verified (release step 10, bake/tools/verify.py --out, once every check held): VERIFIED (verified_stamp()),
    in FOLDER or in the folder `into` (the step's out/; the place step puts it beside the world)."""
    if not os.path.isfile(os.path.join(folder, 'manifest.json')):
        raise Stop(f'{folder} has no manifest.json to stamp as verified')
    with open(os.path.join(into or folder, VERIFIED), 'w') as out:
        json.dump(dict(verified_stamp(folder, root), verified=datetime.datetime.now().isoformat(timespec='seconds')), out)
        out.write('\n')


def unverified(folder, root=ROOT):
    """'' when FOLDER's VERIFIED stamp names its current manifest.json, world.json and this checkout's verifier code, else why
    not (FIX.686)."""
    stamp = store_paths.read_json(os.path.join(folder, VERIFIED), missing_ok=True)
    if not stamp:
        return f'no {VERIFIED}'
    now = verified_stamp(folder, root)
    for field, what in (('manifest_sha256', 'another manifest.json'), ('world_json_sha256', 'another world.json'),
                        ('verifier_key', 'another verifier (bake/tools/verify.py or a module it imports)')):
        if stamp.get(field) != now[field]:
            return f'{VERIFIED} names {what}'
    return ''


PROVENANCE = os.path.join('data', 'asset-provenance.json')


def provenance_faults(provenance, packed, here):
    """The files data/asset-provenance.json records whose sha256 is not the installed file's (FIX.605): a file of a pack by the
    manifest of the pack's recorded version (`packed` {pack: {path in its folder: {sha256, bytes}}}, a pack absent there is
    not judged), any other by the checkout's file (`here` {path: {sha256, bytes}}, absent: no file).
    [{pack, path, recorded, installed, bytes}]. Pure."""
    out = []
    for pk in provenance.get('packs') or []:
        for f in pk.get('files') or []:
            path, want = str(f.get('path') or '').replace('res://', '', 1), f.get('sha256')
            if not path or not want:
                continue
            name = pack_of(path)
            if name:
                if name not in packed:
                    continue
                got = packed[name].get(path[len(pack_spec(name)[1]) + 1:]) or {}
            else:
                got = here.get(path) or {}
            if got.get('sha256') != want:
                out.append({'pack': pk.get('id', ''), 'path': path, 'recorded': want, 'installed': got.get('sha256'), 'bytes': got.get('bytes')})
    return out


def provenance_report(root=ROOT, repo=None):
    """(faults, notes) of provenance_faults() on this checkout: the packs by the manifests data/store.json records (from the
    store checkout or its history), the other files as they are here."""
    provenance = store_paths.read_json(os.path.join(root, PROVENANCE), missing_ok=True) or {}
    record, notes, packed = load_record(root) or {}, [], {}
    repo = repo or (store_paths.store_repo() if store_paths.has_store_repo() else None)
    for name, entry in (record.get('packs') or {}).items():
        files = manifest_of(repo, entry) if repo else None
        if files is None:
            notes.append(f'pack {name}: its recorded manifest is not in the store checkout here, not judged')
        else:
            packed[name] = files
    here = {}
    for pk in provenance.get('packs') or []:
        for f in pk.get('files') or []:
            path = str(f.get('path') or '').replace('res://', '', 1)
            if path and not pack_of(path):
                file = os.path.join(root, path)
                if os.path.isfile(file):
                    here[path] = {'sha256': digest(file), 'bytes': os.path.getsize(file)}
    return provenance_faults(provenance, packed, here), notes


def record_provenance(provenance, faults):
    """`provenance` with each fault's installed sha256 recorded, and its bytes where the entry records bytes (a fault with no
    installed file is left as it is). Pure."""
    fix = {(f['pack'], f['path']): f for f in faults if f['installed']}
    out = json.loads(json.dumps(provenance))
    for pk in out.get('packs') or []:
        for f in pk.get('files') or []:
            got = fix.get((pk.get('id', ''), str(f.get('path') or '').replace('res://', '', 1)))
            if got:
                f['sha256'] = got['installed']
                if 'bytes' in f and got.get('bytes') is not None:
                    f['bytes'] = got['bytes']
    return out


def world_pending(root=ROOT):
    """FIX.671, after a release whose store push failed: (code, line). 0: data/world holds one verified world (every world-pack
    output by the sum its manifest.json records, the grid world.json names, and FIX.686: release verify passed on that manifest,
    VERIFIED) that data/store.json does not record yet: publish it (push --only=world; where the world branch already holds it,
    the push only records it). 1: data/store.json records this world: nothing to publish (release step 11 pushes only after
    verify). 3: data/world is not one world (a stale grid, files of another bake, no manifest): nothing may be published;
    a release bakes it again. 4: one world, unpublished, but no stamp of a passed verify on it (verify failed or was
    stopped after step 9 wrote the manifest, or the verifier changed): nothing may be published, nor landed as it is."""
    folder = os.path.join(root, 'data/world')
    record = store_paths.read_json(os.path.join(folder, 'manifest.json'), missing_ok=True)
    if not record:
        return 3, 'not one world: no data/world/manifest.json'
    pack = set(manifest.pack_files('world'))
    off = manifest.outputs_off(folder, {n: e for n, e in record.get('outputs', {}).items() if n in pack})
    grid, fine = world_made(root)['grid_sha256'], os.path.join(folder, 'height_fine.bin')
    if not grid or not os.path.isfile(fine) or digest(fine) != grid:
        off.append('height_fine.bin is not the grid world.json names')
    if off:
        return 3, f'not one world: {", ".join(off[:6])}'
    pk = Pack(root, 'world', Sums(root))
    entry = ((load_record(root) or {}).get('packs') or {}).get('world') or {}
    if entry.get('sha256') == pk.sha256:
        return 1, f'published: data/store.json records {pk.store_name}'
    why = unverified(folder, root)
    if why:
        return 4, (f'not verified: {why}: no release verify passed on this world; a release bakes and verifies it again (land.sh --bake)')
    return 0, f'pending: data/world is {pk.store_name}, data/store.json records {entry.get("store", "none").split("/")[-1]}'


def confirmed_world(root, repo):
    """FIX.671: the world pack entry to record when the world branch (as just fetched) already holds this checkout's world pack
    but data/store.json does not name it: a push that timed out after GitHub took it. None otherwise."""
    pk = Pack(root, 'world', Sums(root))
    if not pk.files:
        return None
    head = world_head(repo)
    held = world_store(repo, head) if head else None
    data = git_bytes(repo, head, held + '.json') if held else None
    if data is None or hashlib.sha256(data).hexdigest() != pk.sha256:
        return None
    if (((load_record(root) or {}).get('packs') or {}).get('world') or {}).get('sha256') == pk.sha256:
        return None
    return pk.entry(head)


@contextlib.contextmanager
def store_lock(command):
    """One store command at a time on this machine's store checkout (AGT.2): an exclusive flock on
    <store repo>/.git/indemma-store.lock around pull, push and record. A second caller prints `busy: <pid, command>` and
    waits. The lock goes with the process however it ends. No store checkout (or none with a .git folder): no lock."""
    gitdir = os.path.join(store_paths.store_repo(), '.git')
    if not os.path.isdir(gitdir):
        yield; return
    path = os.path.join(gitdir, 'indemma-store.lock')
    fd = os.open(path, os.O_RDWR | os.O_CREAT, 0o644)
    try:
        try:
            fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            holder = os.pread(fd, 200, 0).decode(errors='replace').strip() or 'unknown'
            print(f'tools/store.sh {command}: busy: {holder}; waiting', file=sys.stderr, flush=True)
            fcntl.flock(fd, fcntl.LOCK_EX)
        os.ftruncate(fd, 0)
        os.write(fd, f'pid {os.getpid()}, store.sh {command}'.encode())
        yield
    finally:
        os.close(fd)


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    command = argv.pop(0) if argv and not argv[0].startswith('-') else 'check'
    ap = argparse.ArgumentParser(prog=f'tools/store.sh {command}', description=__doc__.split('\n')[0])
    if command == 'check':
        ap.add_argument('--json', action='store_true'); ap.add_argument('--full', action='store_true')
    elif command == 'push':
        ap.add_argument('--take-mine', action='store_true'); ap.add_argument('--keep-store', action='store_true')
        ap.add_argument('--prune', action='store_true')
        ap.add_argument('--big', action='store_true'); ap.add_argument('-m', '--message')
        ap.add_argument('--all', '--force-all', dest='everything', action='store_true', help=argparse.SUPPRESS)  # refused: keep/
        ap.add_argument('--only', help=f'of the packs, send these ({",".join(PACK_NAMES)})')
        ap.add_argument('--stage-only', action='store_true')
        ap.add_argument('--add-map', action='append', default=[], metavar='FILE[:NAME]',
                        help='keep this map in maps/ too (as NAME, else <name>-<date>-<sha8>.<ext>); not made current')
    elif command == 'pull':
        ap.add_argument('--local', action='store_true', help='do not fetch the store from GitHub first')
        kind = ap.add_mutually_exclusive_group()
        kind.add_argument('--library', dest='kind', action='store_const', const='library',
                          help='make this a library checkout: every file of each pack (model makers, the census)')
        kind.add_argument('--release', dest='kind', action='store_const', const='release',
                          help='make this a release checkout (the default): only the release set, data/release/')
    elif command == 'map-warn':
        ap.add_argument('map')
    elif command == 'restore':
        ap.add_argument('name', nargs='?', default='')
    elif command == 'provenance':
        ap.add_argument('--record', action='store_true', help='record the installed files\' sha256 over the differing ones')
    elif command == 'verified':
        ap.add_argument('folder', nargs='?', default=os.path.join(ROOT, 'data/world'))
        ap.add_argument('--out', default=None, help='write verified.json into this folder, not FOLDER')
    elif command == 'world-files':
        does = ap.add_mutually_exclusive_group()
        does.add_argument('--send', action='store_true', help='send the landed and released bakes that have no file yet')
        does.add_argument('--prune', action='store_true', help='list the files nothing names; with --yes remove them')
        ap.add_argument('--yes', action='store_true')
    elif command == 'verify-record':
        ap.add_argument('--strict-world', action='store_true')
        ap.add_argument('--quiet', action='store_true')
    elif command not in ('gitignore', 'record', 'world-ready', 'world-pending', 'provenance', 'upload-world'):
        print(__doc__.split('\n\n')[1], file=sys.stderr); return 2
    a = ap.parse_args(argv)
    try:
        with store_lock(command) if command in ('pull', 'push', 'record', 'upload-world') else contextlib.nullcontext():
            if command == 'check':
                rep = report()
                print(json.dumps(rep, indent=1) if a.json else show(rep, a.full))
                return 0 if rep['ok'] else 1
            if command == 'pull': return pull(fetch=not a.local, kind=a.kind)
            if command == 'push': return push(take_mine=a.take_mine, keep_store=a.keep_store, big=a.big, message=a.message,
                                             everything=a.everything, only=a.only.split(',') if a.only else None,
                                             add_maps=a.add_map, prune=a.prune, stage_only=a.stage_only)
            if command == 'upload-world': return store_upload.upload_world(sys.modules[__name__])
            if command == 'world-files':
                return store_world_files.command(sys.modules[__name__], ROOT, need_repo(), a.send, a.prune, a.yes)
            if command == 'verify-record': return store_upload.verify_record(sys.modules[__name__], strict_world=a.strict_world, quiet=a.quiet)
            if command == 'record': write_record(); return 0
            if command == 'world-ready':
                line = world_ready()
                if line: print(line)
                return 3 if line else 0
            if command == 'world-pending':
                code, line = world_pending()
                print(line)
                return code
            if command == 'verified': mark_verified(a.folder, into=a.out); return 0
            if command == 'provenance':
                faults, notes = provenance_report()
                if a.record and faults:
                    path = os.path.join(ROOT, PROVENANCE)
                    text = json.dumps(record_provenance(store_paths.read_json(path), faults), indent='\t', ensure_ascii=False) + '\n'
                    with open(path, 'w', encoding='utf-8') as o:
                        o.write(text)
                    faults, notes = provenance_report()
                off = house_pack.faults(ROOT, load_record() or {})
                for n in notes: print(f'note: {n}')
                for why in off: print(f'{house_pack.TABLE} is not what the recorded pack {house_pack.PACK} was painted from: {why}')
                for f in faults:
                    print(f'{f["path"]} ({f["pack"]}): recorded {f["recorded"][:12]}, installed {(f["installed"] or "missing")[:12]}')
                print(f'{len(faults)} provenance hashes differ from the installed files' if faults else 'provenance: every recorded hash is the installed file\'s')
                return 1 if faults or off else 0
            if command == 'restore':
                if not a.name:
                    for k in kept_sets(): print(f'{k["name"]}  {len(k["files"])} files  {k.get("made", "")}')
                    return 0
                return restore(a.name)
            if command == 'gitignore': print(gitignore_block(), end=''); return 0
            if command == 'map-warn':
                text = map_warning(a.map)
                if text: print(text, file=sys.stderr)
                return 0
    except Stop as stop:
        print(f'tools/store.sh {command}: {stop}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
