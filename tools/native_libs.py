#!/usr/bin/env python3
"""The native libraries (native/bin/lib*.so, native/README.md) are not in git since S1 (2026-10-21): each machine builds
them (tools/build_native.sh) and keeps every build in a cache in the git common dir, by a key of what they are built
from, so a worktree or a branch switch copies one instead of building again.

    tools/native_libs.py [restore] [--no-build]   put each library in native/bin: kept there already with the key
                                                   (native/bin/lib<name>.so.key), else from the cache, else from
                                                   the git history (the commit that last tracked it, where the
                                                   sources were the same), else built when g++ and cmake are here
                                                   (not with --no-build), else nothing: the game and the tests use
                                                   the GDScript fallback (native/README.md)
    tools/native_libs.py save [--only=NAME]        put native/bin's libraries into the cache under their key
                                                   (tools/build_native.sh does it after a build)
    tools/native_libs.py key                       print each library's key
    tools/native_libs.py libs-dir                  print the indemma-libs checkout libmumecore_godot.so is built from
    tools/native_libs.py ready                     name each library native/bin holds built from other sources (its .key
                                                   is not these sources' key), one line, exit 1; exit 0 when none
                                                   (tools/worktree_setup.sh --check, FIX.384)

The key of a library (tools/native_cache.py key(), BAKE.22): sha256 of its sources' folder (native/<src>/: the sources,
CMakeLists.txt, build_profile.json; the path and sha256 of each file), the flags, `g++ --version`'s text and the godot-cpp tag
tools/build_native.sh builds against. libmumecore_godot.so (native/mumecore_godot/, ADRs 0170 and 0188) is built from
indemma-libs' mumecore (MMapper's core) too: its key adds that checkout's tree and uncommitted diff (git) and Qt 6 Core's
version, and where there is no such checkout (INDEMMA_LIBS_DIR, default indemma-libs beside the main checkout) it is
skipped: the game runs without it. The cache is the bake kernels' too: store_paths.cache("native")/lib<name>-<key16>.so.
Exit 0 always but for a failed build.
"""
import argparse, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from bake.shared import native_cache  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
ROOT = os.path.dirname(HERE)
# (library, its sources' folder under native/)
LIBS = (('band_body', 'band_body'), ('mumecore_godot', 'mumecore_godot'))
# The libraries linked with a checkout outside this repository, and the function that keys it.
CORE_LIB = 'mumecore_godot'
# Libraries renamed or dropped (FEAT.427, the core's wrapper; gag_index, FEAT.456): restore removes them from native/bin.
OLD_LIBS = ('mume_core', 'gag_index')


def git(*args, text=True, check=True):
    return subprocess.run(['git', '-C', ROOT, *args], capture_output=True, text=text, check=check)


def cpp_tag():
    m = re.search(r'--branch\s+(\S+)', open(os.path.join(HERE, 'build_native.sh')).read())
    return m.group(1) if m else 'unknown'


def key_of(files, src):
    """files: [(path relative to the sources' folder, bytes)]. native_cache.key(): the sources, the flags the library is built with
    (the parity flags for the bands' bodies), g++'s version text and the godot-cpp tag."""
    flags = native_cache.PARITY_FLAGS if src == 'band_body' else []
    return native_cache.key(files, flags, native_cache.compiler_version(native_cache.compiler_for('c++') or 'g++'), cpp_tag())


def source_files(src):
    base = os.path.join(ROOT, 'native', src)
    out = []
    for d, dirs, files in os.walk(base):
        dirs[:] = [x for x in dirs if not x.startswith('.')]
        for f in files:
            if f.startswith('.'): continue
            p = os.path.join(d, f)
            out.append((os.path.relpath(p, base).replace(os.sep, '/'), open(p, 'rb').read()))
    return out


def core_dir():
    """The indemma-libs checkout with the core library (mumecore/): INDEMMA_LIBS_DIR, else indemma-libs beside the main
    checkout (the parent of the git common dir), as MMAPPER_REPO defaults to MMapper there (tools/land.sh)."""
    named = store_paths.env('LIBS_DIR')
    if named:
        return os.path.abspath(named)
    common = git('rev-parse', '--path-format=absolute', '--git-common-dir', check=False).stdout.strip()
    main_checkout = os.path.dirname(common) if common else ROOT
    return store_paths.sibling_checkout('indemma-libs', os.path.dirname(main_checkout))


def qt_core_version():
    try:
        done = subprocess.run(['pkg-config', '--modversion', 'Qt6Core'], capture_output=True, text=True, timeout=30)
        return done.stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ''


def core_files():
    """indemma-libs' part of libmumecore_godot.so's key: its tree, its uncommitted diff and Qt Core's version; None where
    the checkout is not there."""
    d = core_dir()
    if not os.path.isfile(os.path.join(d, 'mumecore', 'src', 'core', 'MumeCore.h')):
        return None
    run = lambda *a: subprocess.run(['git', '-C', d, *a], capture_output=True, check=False)
    tree = run('rev-parse', 'HEAD^{tree}').stdout
    diff = run('diff', 'HEAD', '--', 'CMakeLists.txt', 'mumetext', 'mumesync', 'mumeproto', 'mumecore').stdout
    return [('indemma-libs/tree', tree), ('indemma-libs/diff', diff), ('qt6core', qt_core_version().encode())]


def key(src):
    files = source_files(src)
    if src == CORE_LIB:
        extra = core_files()
        if extra is None:
            return None
        files += extra
    return key_of(files, src)


def cache_dir():
    return native_cache.home()


def cached(name, k):
    return os.path.join(cache_dir(), f'lib{name}-{k[:16]}.so')


def target(name):
    return os.path.join(ROOT, 'native', 'bin', f'lib{name}.so')


def place(src_file, name, k):
    """Copy into native/bin (a new file renamed over the old: another checkout's hard link is never written)."""
    t = target(name)
    os.makedirs(os.path.dirname(t), exist_ok=True)
    shutil.copy2(src_file, t + '.part'); os.replace(t + '.part', t)
    with open(t + '.key', 'w') as f: f.write(k + '\n')


def save(name, k):
    os.makedirs(cache_dir(), exist_ok=True)
    c = cached(name, k)
    shutil.copy2(target(name), c + '.part'); os.replace(c + '.part', c)
    with open(target(name) + '.key', 'w') as f: f.write(k + '\n')
    print(f'native: lib{name}.so kept in the cache as {c}')


def from_history(name, src, k):
    """The library as the last commit that tracked it holds it, when that commit's sources give the same key."""
    path = f'native/bin/lib{name}.so'
    c = git('rev-list', '-1', 'HEAD', '--', path, check=False).stdout.strip()
    if not c: return None
    if git('cat-file', '-e', f'{c}:{path}', check=False).returncode != 0:
        c = c + '^'   # the commit that stopped tracking it: its parent has it
        if git('cat-file', '-e', f'{c}:{path}', check=False).returncode != 0: return None
    listing = git('ls-tree', '-r', c, '--', f'native/{src}/', check=False).stdout.split('\n')
    files = []
    for line in listing:
        if not line: continue
        meta, p = line.split('\t', 1)
        rel = p[len(f'native/{src}/'):]
        if any(part.startswith('.') for part in rel.split('/')): continue
        files.append((rel, git('cat-file', 'blob', meta.split()[2], text=False).stdout))
    if key_of(files, src) != k: return None
    return git('cat-file', 'blob', f'{c}:{path}', text=False).stdout


def have_toolchain():
    return all(shutil.which(t) for t in ('g++', 'cmake', 'git'))


def restore(build=True):
    code = 0
    for old in OLD_LIBS:
        for path in (target(old), target(old) + '.key'):
            if os.path.isfile(path):
                os.remove(path); print(f'native: removed {os.path.basename(path)} (renamed or dropped)')
    for name, src in LIBS:
        k, t = key(src), target(name)
        if k is None:
            print(f'native: no indemma-libs checkout at {core_dir()} (INDEMMA_LIBS_DIR): lib{name}.so is not built; '
                  f'the game runs without it (native/README.md)')
            continue
        if os.path.isfile(t) and os.path.isfile(t + '.key') and open(t + '.key').read().strip() == k:
            print(f'native: lib{name}.so is there, built from these sources'); continue
        if os.path.isfile(cached(name, k)):
            place(cached(name, k), name, k); print(f'native: lib{name}.so from the cache'); continue
        data = from_history(name, src, k) if name != CORE_LIB else None
        if data is not None:
            os.makedirs(cache_dir(), exist_ok=True)
            c = cached(name, k)
            with open(c + '.part', 'wb') as f: f.write(data)
            os.chmod(c + '.part', 0o755); os.replace(c + '.part', c)
            place(c, name, k); print(f'native: lib{name}.so from the git history (same sources), now in the cache'); continue
        if build and have_toolchain():
            print(f'native: building lib{name}.so (tools/build_native.sh --only={name}, a few minutes)')
            r = subprocess.run([os.path.join(HERE, 'build_native.sh'), f'--only={name}'], cwd=ROOT)
            if r.returncode != 0: print(f'native: the build of lib{name}.so failed', file=sys.stderr); code = 1
            continue
        if os.path.isfile(t) and not os.path.isfile(t + '.key'):
            print(f'native: lib{name}.so is there, of sources not known (no .key); left as it is'); continue
        if os.path.isfile(t):   # a build of other sources: not loaded in their place
            os.remove(t); os.remove(t + '.key')
        print(f'native: no lib{name}.so for these sources and no build ({"--no-build" if not build else "no g++/cmake"}): '
              f'the GDScript fallback is used (native/README.md)')
    return code


def not_ready():
    """The libraries native/bin holds built from other sources than this tree's (their .key is not these sources' key): a test that
    loads one runs another build's code. A library absent is not named here (a machine that never built one uses the GDScript
    fallback; tools/worktree_setup.sh --check names one the main checkout has), nor one without a .key (restore() leaves it)."""
    out = []
    for name, src in LIBS:
        t = target(name)
        if not os.path.isfile(t) or not os.path.isfile(t + '.key'):
            continue
        k = key(src)
        if k is not None and open(t + '.key').read().strip() != k:
            out.append(f'native/bin/lib{name}.so (built from other sources)')
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('command', nargs='?', default='restore', choices=('restore', 'save', 'key', 'libs-dir', 'ready'))
    ap.add_argument('--no-build', action='store_true')
    ap.add_argument('--only')
    a = ap.parse_args(argv)
    if a.command == 'libs-dir':
        print(core_dir())
        return 0
    if a.command == 'ready':
        missing = not_ready()
        if missing:
            print(', '.join(missing))
        return 1 if missing else 0
    if a.command == 'key':
        for name, src in LIBS: print(f'lib{name}.so {key(src) or "(no indemma-libs checkout)"}')
        return 0
    if a.command == 'save':
        for name, src in LIBS:
            if a.only and a.only != name: continue
            k = key(src)
            if k and os.path.isfile(target(name)): save(name, k)
        return 0
    return restore(build=not a.no_build)


if __name__ == '__main__':
    sys.exit(main())
