#!/usr/bin/env python3
"""The tests' result cache (the dev-speed report, measure 3; 2026-10-07): a test that passed on the same inputs is not
run again, by any session, worktree or landing. tests/run_all.sh asks here before it runs and stores here after.

    tools/test_cache.py lookup --map=MAP --keys-out=FILE name_smoke ...   prints `name seconds ...` for each stored green
    tools/test_cache.py store --map=MAP --keys=FILE --results=results.txt [--seal-from=DIR]   stores the passes
    tools/test_cache.py explain --map=MAP name_smoke    which key the test has (FINE or COARSE), why, and its parts
    tools/test_cache.py kinds --map=MAP name_smoke ...  `name fine|coarse|never why`, a line each
    (--coarse, or TEST_CACHE_COARSE=1, with any of them: the coarse key only)

A result lies in `<git common dir>/test-results/<key>` (TEST_CACHE_DIR names another place), shared by every
worktree: one line `test=NAME pass=1 seconds=N when=... wt=WORKTREE sha=HEAD tree=clean|dirty`. Only a pass is ever
stored. A file is written beside its place and renamed into it, so two sessions storing at once never leave half a
file, and both write the same answer. Results older than 30 days are removed when something is stored.

A TEST HAS ONE OF TWO KEYS (2026-10-07, second step).

THE FINE KEY, for a test with a trusted recorded list: the hash of the test's name and lines in tiers.txt and
leaks.txt, the map's size and time, the engine, the files that start and frame every test (GLOBAL_FILES and the
test's own file), and the state now of every entry of its list. The list is what the ENGINE touched inside the
repository when the test was last recorded (tests/run_all.sh --record-deps: strace on the engine alone;
tools/pick_tests.py touched()), each entry one of
- `f path`: a file it opened (a script, a scene, a shader, data; found or not). Its state is its contents: the blob
  hash at HEAD, the file's own hash where it differs or is untracked, size and time for a file git ignores (the
  packs), `gone`. For an asset's .import file the asset itself is listed too, and only the committed .import counts;
- `d path`: a folder it opened to list. Its state is the names in it, a new .uid or .import among them, so a file added to or
  taken from a folder the test lists gives a new key, and the 73 tests that list folders are covered;
- `e path`: a path it only asked about (stat, access). Its state is file, dir or gone.
A LIST IS TRUSTED ONLY WHILE NOTHING IT NAMES HAS CHANGED SINCE IT WAS RECORDED. When a recorded run passes, its
list is sealed as test-deps/sealed/NAME/<the fine key its entries give at that moment>.txt; later a list is taken only
if its entries give that same key again. The reason: what a test touches can only change when something it touches
changes, so a list recorded on these very inputs is complete for them, and any other is a guess. A test whose listed
input changed therefore falls back to the coarse key (it runs once, then is cached coarsely) until it is recorded
again, which tools/verifier.sh does for the tests it really runs. Eight sealed lists are kept a test, so each branch
and each commit of a bisect finds its own. The lists made before 2026-10-07 (test-deps/NAME.txt with no first line
`# deps 2`) hold no scripts and no paths only asked about and are never trusted: all 136 need one recording.
What the fine key adds to the list below of what is NOT in a key: a new script with a class_name that an existing
script could come to mean without changing (it shadows nothing today); a path the engine reaches through a folder
opened by number (openat relative to a folder, which the trace cannot name); what a process outside the engine's
own tree of processes reads. --coarse and TEST_CACHE_COARSE=1 switch the fine key off.

THE COARSE KEY, for every other test and for python_unittests: it is the hash of

- the test's name, its line in tests/tiers.txt and its line in tests/leaks.txt;
- every file git knows under src/, scenes/, data/, assets/, tools/ and tests/, and project.godot, run.sh, map.conf
  and export_presets.cfg: their blob hashes at HEAD (one `git ls-tree`), and for each of them that differs from HEAD
  in the working tree, and each untracked file not ignored, the hash of the file as it is on disk. So a dirty tree is
  hashed from its files, and a clean one costs two git calls;
- the map file's size and time, the engine binary's path, size and time, KEY_VERSION below;
- for python_unittests, the Python version instead of the engine and the map.

For Godot tests, left out on purpose: tests/tiers.txt and tests/leaks.txt (only the test's own line counts), the
scripts of the landing process (PROCESS_FILES), and uncommitted *.import and
*.uid files, which the importer rewrites in every checkout.
Python tests exercise process scripts and manifests, so python_unittests includes both PROCESS_FILES and the
full tiers/leaks files, using a Python-specific key generation. Runtime keys keep their existing exclusions.

The Python test modules and the preflight's other parts have the fine key alone, with lists of their own processes:
tools/part_cache.py.

So under the coarse key any change under src/ or tests/ gives the test a new key: it answers "this tree was already
tested", which is what a docs or TODO landing, a merge that brought only text, land.sh after a gate, a verifier
started again and a second session on the same tree ask. A result is stored under both keys where a test has both.

NOT IN THE KEY, so a pass may be stale across a change of: user:// (the shared ~/.local/share/indemma-tests: the
space rules' cache, the shader caches, settings a test left); the environment (INDEMMA_*, GODOT_*, TEST_TIMEOUT,
locale, display); .godot/ (the import's results and the class cache); the gitignored packs (assets/emaceart,
assets/creatures/lowworld); the engine binary's contents when its size and time are kept; the map's contents when
its size and time are kept; files outside the repository; whether the test ran in a shared Godot or one of its own;
the machine and its load. `tests/run_all.sh --no-cache` runs everything and stores the passes anew.

Never cached: a `serial` or `idle` test (it checks wall-clock time), the capture, live and nightly tiers (FEAT.37),
a name@variant, a test whose file is missing, and any run under --cold. A --record-deps run reads no result and stores its passes.
A run with TEST_RECORD=1 (off unless set; tools/quick_gate.sh passes it on) reads results at most a day old, records the tests it
runs and seals their lists, each in a Godot of its own; one that is red under the tracer runs once more without it.
"""
from __future__ import annotations

import argparse
import codecs
import hashlib
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
KEY_VERSION = "2"
# The version of a recorded list (tools/pick_tests.py --record writes it in the list's first line).
DEPS_VERSION = "2"
KEY_DIRS = ("src", "scenes", "data", "assets", "bake", "tools", "tests")
KEY_FILES = ("project.godot", "run.sh", "map.conf", "export_presets.cfg")
# Only a test's own line of these counts.
PER_LINE = {"tests/tiers.txt", "tests/leaks.txt"}
# Excluded from runtime keys; the Python harness exercises these and must include them.
PROCESS_FILES = {
    "tools/land.sh", "tools/claim.sh", "tools/quick_gate.sh", "tools/verifier.sh", "tools/pick_tests.py",
    "tools/test_cache.py", "tools/worktree_setup.sh", "tools/thermal_log.sh",
}
NEVER_TIERS = {"capture", "live", "nightly"}
KEEP_DAYS = 30
# The sealed lists kept for a test: one for each tree it was lately recorded on (branches, a bisect's commits).
KEEP_LISTS = 8
# Files the importer writes in every checkout.
NOISE = (".import", ".uid")
PYC = re.compile(r"^(.*)/__pycache__/([A-Za-z_][A-Za-z_0-9-]*)\.[a-z]+-[0-9]+(?:\.opt-[12])?\.pyc$")


HANDLE = re.compile(r"/(?:proc/(?:self|thread-self|\d+)(?:/task/\d+)?/(?:cwd|root|fd/\d+|map_files/[^/]+)|dev/fd/\d+)(/.*)?")


def through_handle(path: str) -> bool:
    ways = (HANDLE.fullmatch(one) for one in (re.sub(r"/(?:\.?/)+", "/", path), "/" + os.path.normpath(path).lstrip("/")))
    return any(way and way[1] for way in ways)


def plain(text: str) -> str:
    return os.fsdecode(codecs.escape_decode(text.encode())[0])


def below(path: str, folder: str) -> bool:
    return path == folder or path.startswith(folder.rstrip("/") + "/")


def listable(path: str) -> bool:
    return path.isprintable() and path == path.strip()


def pyc_source(path: str) -> str | None:
    found = PYC.match(path)
    return f"{found[1]}/{found[2]}.py" if found else None
# What every test's fine key holds beside its recorded list: the files that start and frame a test.
GLOBAL_FILES = ("project.godot", "run.sh", "map.conf", "export_presets.cfg", "tests/run_all.sh", "tests/shared_runner.gd",
                "tests/shared_split.py", "tests/test_support.gd", "tools/godot_slot.sh")
PYTHON = "python_unittests"


def git(root: Path, *args: str) -> str:
    return subprocess.run(["git", *args], cwd=root, capture_output=True, text=True, check=True).stdout


def store_state(root: Path) -> str:
    """tools/store_check.py's sum of the store's files in this checkout; "none" where that tool is not there."""
    if not (root / "tools" / "store_check.py").is_file():
        return "none"
    sys.path.insert(0, str(root / "tools"))
    try:
        import store_check
        return store_check.checkout_state(str(root))
    except Exception as error:  # a key without them is still a key; say why once
        print(f"test_cache: the store's files are not in the key ({error})", file=sys.stderr)
        return "none"
    finally:
        sys.path.pop(0)


def counted(path: str, *, python: bool = False) -> bool:
    """Whether a path is part of the coarse key."""
    if "__pycache__" in path or (not python and (path in PER_LINE or path in PROCESS_FILES)):
        return False
    return path in KEY_FILES or path.split("/", 1)[0] in KEY_DIRS


def file_digest(path: Path) -> str:
    if path.is_symlink():
        return "link:" + os.readlink(path)
    if not path.is_file():
        return "gone"
    h = hashlib.sha1()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def lines_of(path: Path) -> dict[str, str]:
    """A tiers.txt or leaks.txt: each test's line, its words joined by one space."""
    result: dict[str, str] = {}
    if path.is_file():
        for line in path.read_text().splitlines():
            if line.strip() and not line.startswith("#"):
                words = line.split()
                result[words[0]] = " ".join(words)
    return result


def stat_part(path: str | None) -> str:
    if not path:
        return "none"
    try:
        s = os.stat(path)
    except OSError:
        return f"{path} missing"
    return f"{os.path.basename(path)} {s.st_size} {s.st_mtime_ns}"


def engine_path() -> str | None:
    """The engine run.sh would start."""
    given = os.environ.get("GODOT_BIN") or os.path.expanduser(
        "~/.local/share/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64")
    if os.access(given, os.X_OK):
        return os.path.realpath(given)
    found = shutil.which("godot") or shutil.which("godot4")
    return os.path.realpath(found) if found else None


def common_dir(root: Path) -> Path:
    common = Path(git(root, "rev-parse", "--git-common-dir").strip())
    return common if common.is_absolute() else root / common


def cache_dir(root: Path) -> Path:
    given = os.environ.get("TEST_CACHE_DIR")
    return Path(given) if given else common_dir(root) / "test-results"


def sealed_dir(root: Path) -> Path:
    given = os.environ.get("TEST_DEPS_DIR")
    return (Path(given) if given else common_dir(root) / "test-deps") / "sealed"


def read_list(path: Path) -> tuple[str, list[tuple[str, str]]]:
    """A recorded list (tools/pick_tests.py --record): its version ("" for the lists made before 2026-10-07, which
    have no first line saying one) and its entries (kind, path)."""
    version = ""
    entries: list[tuple[str, str]] = []
    try:
        lines = path.read_text(errors="replace").splitlines()
    except OSError:
        return "", []
    for line in lines:
        if line.startswith("# deps "):
            version = line.split()[2]
        elif len(line) > 2 and line[0] in "fde" and line[1] == " ":
            entries.append((line[0], line[2:]))
    return version, sorted(set(entries))


class Keys:
    """The keys of one tree at one moment: git is asked twice for every test together."""

    def __init__(self, root: Path, map_path: str = ""):
        self.root = root
        self.blobs: dict[str, str] = {}
        for entry in git(root, "ls-tree", "-r", "-z", "HEAD").split("\0"):
            if entry:
                meta, path = entry.split("\t", 1)
                self.blobs[path] = meta
        # What differs from HEAD in the working tree, and what is untracked and not ignored.
        self.changed: set[str] = set()
        for entry in git(root, "status", "--porcelain", "-z", "--no-renames", "--untracked-files=all").split("\0"):
            if len(entry) > 3:
                self.changed.add(entry[3:])
        h = hashlib.sha256()
        python_h = hashlib.sha256()
        for path in sorted(self.blobs):
            if counted(path):
                h.update(f"{self.blobs[path]}\t{path}\n".encode())
            if counted(path, python=True):
                python_h.update(f"{self.blobs[path]}\t{path}\n".encode())
        self.dirty = False
        for path in sorted(self.changed):
            digest = None
            if counted(path) and not path.endswith(NOISE):
                self.dirty = True
                digest = file_digest(root / path)
                h.update(f"dirty {path} {digest}\n".encode())
            if counted(path, python=True) and not path.endswith(NOISE):
                digest = digest if digest is not None else file_digest(root / path)
                python_h.update(f"dirty {path} {digest}\n".encode())
        # The files kept in the store since S1 (the bake's outputs, the models, the item pictures): git ignores them,
        # so their sums count here (tools/store_check.py checkout_state(), cached by inode, size and time).
        h.update(f"store {store_state(root)}\n".encode())
        self.tree = h.hexdigest()
        self.python_tree = python_h.hexdigest()
        self.tiers = lines_of(root / "tests/tiers.txt")
        self.leaks = lines_of(root / "tests/leaks.txt")
        self.map = stat_part(map_path)
        engine = engine_path()
        self.engine = (engine or "none") + " " + stat_part(engine)
        self.python = "python " + sys.version.split()[0]
        self.coarse_only = os.environ.get("TEST_CACHE_COARSE", "") not in ("", "0")
        self.sealed = sealed_dir(root)
        self._states: dict[tuple[str, str], str] = {}
        self._fine: dict[str, tuple[str, str, list[tuple[str, str]]]] = {}

    # --- the coarse key ---

    def own(self, name: str) -> list[str] | None:
        """What is the test's own in either key; None for a test that is never cached."""
        words = self.tiers.get(name, name + " map").split()
        tier = words[1] if len(words) > 1 else "map"
        if "@" in name or tier in NEVER_TIERS or "serial" in words[2:] or "idle" in words[2:]:
            return None
        if not (self.root / "tests" / f"{name}.gd").is_file():
            return None
        return ["tiers: " + " ".join(words), "leaks: " + self.leaks.get(name, "-"), "map: " + self.map,
                "engine: " + self.engine]

    def parts(self, name: str) -> list[str] | None:
        if name == PYTHON:
            return [KEY_VERSION, "python-tools-1", name, self.python_tree, self.python]
        own = self.own(name)
        return None if own is None else [KEY_VERSION, "coarse", name, self.tree, *own]

    def coarse(self, name: str) -> str:
        parts = self.parts(name)
        return hashlib.sha256("\n".join(parts).encode()).hexdigest()[:40] if parts else "-"

    # --- the fine key ---

    def state(self, kind: str, path: str) -> str:
        """What a recorded entry is now: an opened file's contents, an opened folder's names, or for a path only asked
        about whether it is there."""
        found = self._states.get((kind, path))
        if found is None:
            found = self._states[(kind, path)] = self._state(kind, path)
        return found

    def _state(self, kind: str, path: str) -> str:
        full = self.root / path
        if kind == "e":
            return "dir" if full.is_dir() else "file" if os.path.lexists(full) else "gone"
        if kind == "d":
            try:
                names = sorted(n for n in os.listdir(full) if n != "__pycache__")
            except OSError:
                return "gone"
            return hashlib.sha1(os.fsencode("\0".join(names))).hexdigest()
        if path.endswith(NOISE):
            # The importer rewrites these in every checkout: only what is committed counts.
            return self.blobs.get(path, "not committed")
        if path in self.changed:
            return "disk " + file_digest(full)
        if path in self.blobs:
            return self.blobs[path]
        if full.is_dir():
            return "dir"
        try:
            # A file git ignores (the two packs): too large to hash at every look.
            s = os.stat(full)
            return f"stat {s.st_size} {s.st_mtime_ns}"
        except OSError:
            return "gone"

    def witness(self, name: str) -> str:
        """The file a recorded list must hold, or the trace failed."""
        return f"tests/{name}.gd"

    def framing(self, name: str) -> tuple[str, ...]:
        return (*GLOBAL_FILES, self.witness(name))

    def fine_key(self, name: str, entries: list[tuple[str, str]]) -> str:
        own = self.own(name)
        if own is None:
            return "-"
        parts = [KEY_VERSION, "fine", DEPS_VERSION, name, *own]
        for path in self.framing(name):
            parts.append(f"g {path} {self.state('f', path)}")
        for kind, path in entries:
            parts.append(f"{kind} {path} {self.state(kind, path)}")
        return hashlib.sha256("\n".join(parts).encode()).hexdigest()[:40]

    def fine(self, name: str) -> tuple[str, str, list[tuple[str, str]]]:
        """(key, why, entries): the fine key of the test, from the newest of its sealed lists that was recorded on
        exactly the inputs it names as they are now; "-" and the reason where there is none."""
        if name not in self._fine:
            self._fine[name] = self._find_fine(name)
        return self._fine[name]

    def _find_fine(self, name: str) -> tuple[str, str, list[tuple[str, str]]]:
        if self.coarse_only:
            return "-", "the coarse key was asked for (--coarse, TEST_CACHE_COARSE)", []
        if name == PYTHON or self.own(name) is None:
            return "-", "never cached" if name != PYTHON else "python_unittests is keyed on the whole tree", []
        folder = self.sealed / name
        try:
            lists = sorted(folder.glob("*.txt"), key=lambda p: p.stat().st_mtime, reverse=True)
        except OSError:
            lists = []
        if not lists:
            old = self.sealed.parent / f"{name}.txt"
            if old.is_file() and read_list(old)[0] != DEPS_VERSION:
                return "-", ("its recorded list is of the kind made before 2026-10-07 (no scripts, no folders, no "
                             "paths only asked about): record it again with tests/run_all.sh --record-deps"), []
            return "-", "no recorded list: tests/run_all.sh --record-deps makes one", []
        why = ""
        for path in lists:
            version, entries = read_list(path)
            if version != DEPS_VERSION:
                why = why or f"{path.name} is a list of version {version or '?'}, not {DEPS_VERSION}"
                continue
            if self.fine_key(name, entries) == path.stem:
                return path.stem, f"{sum(k == 'f' for k, _ in entries)} files, {sum(k == 'd' for k, _ in entries)} " \
                                  f"folders' listings, {sum(k == 'e' for k, _ in entries)} paths asked about", entries
            why = why or f"an input of its newest list ({path.name}) changed since it was recorded: record it again"
        return "-", why, []

    def key(self, name: str) -> str:
        """The key a result is looked for under first: the fine one where there is a trusted list."""
        fine = self.fine(name)[0]
        return fine if fine != "-" else self.coarse(name)


def read_entry(path: Path) -> dict[str, str]:
    try:
        words = path.read_text().split()
    except OSError:
        return {}
    return dict(word.split("=", 1) for word in words if "=" in word)


def young(entry: dict[str, str], within: int) -> bool:
    """Whether a stored pass is at most `within` seconds old (0: any age)."""
    if not within:
        return True
    try:
        made = time.mktime(time.strptime(entry.get("when", ""), "%Y-%m-%dT%H:%M:%S"))
    except ValueError:
        return False
    return 0 <= time.time() - made <= within


def lookup(root: Path, map_path: str, names: list[str], keys_out: str, within: int = 0) -> int:
    keys = Keys(root, map_path)
    store = cache_dir(root)
    lines = []
    for name in names:
        fine, coarse = keys.fine(name)[0], keys.coarse(name)
        lines.append(f"{name} {fine} {coarse}\n")
        for kind, key in (("fine", fine), ("coarse", coarse)):
            entry = read_entry(store / key) if key != "-" else {}
            if entry.get("pass") == "1" and entry.get("test") == name and young(entry, within):
                print(f"{name} {entry.get('seconds', '0')} {entry.get('when', '-')} {entry.get('sha', '-')} {kind}")
                break
    if keys_out:
        Path(keys_out).write_text("".join(lines))
    return 0


def passed(results: Path) -> dict[str, str]:
    """The tests of a results.txt that ran and passed, with their seconds: `name 0 Ns [errors=N] [wait=Ns]` (errors:
    the plain ERROR lines a shared Godot counted, which fail nothing) and no other word."""
    found: dict[str, str] = {}
    for line in results.read_text().splitlines():
        words = line.split()
        if len(words) >= 3 and words[1] == "0" and all(w.startswith(("wait=", "errors=")) for w in words[3:]):
            found[words[0]] = words[2].rstrip("s")
    return found


def seal(keys: Keys, name: str, fresh: Path) -> str:
    """Keeps a list just recorded by a run that passed, under the fine key its entries give now, which is what makes
    it trusted later: it is taken again only while every input it names is as it was. Returns that key, or "-" for a
    list that cannot be right."""
    version, entries = read_list(fresh)
    witness = keys.witness(name)
    if version != DEPS_VERSION or (witness and ("f", witness) not in entries):
        print(f"test_cache: {name}: the recorded list is not sealed (version {version or '?'}, or the test's own file "
              f"is not in it: the trace failed)", file=sys.stderr)
        return "-"
    key = keys.fine_key(name, entries)
    if key == "-":
        return "-"
    folder = keys.sealed / name
    folder.mkdir(parents=True, exist_ok=True)
    pending = folder / f".{key}.{os.getpid()}"
    pending.write_text(f"# deps {DEPS_VERSION} test={name}\n" + "".join(f"{k} {p}\n" for k, p in entries))
    os.replace(pending, folder / f"{key}.txt")
    kept = sorted(folder.glob("*.txt"), key=lambda p: p.stat().st_mtime, reverse=True)
    for old in kept[KEEP_LISTS:]:
        old.unlink(missing_ok=True)
    return key


def store(root: Path, map_path: str, keys_file: str, results: str, seal_from: str) -> int:
    before = {}
    for line in Path(keys_file).read_text().splitlines():
        words = line.split()
        if len(words) == 3:
            before[words[0]] = (words[1], words[2])
    green = {name: seconds for name, seconds in passed(Path(results)).items()
             if before.get(name, ("-", "-"))[1] != "-"}
    if not green:
        return 0
    # The inputs as they are now: a file changed while the tests ran gives another key, and nothing is stored for it.
    keys = Keys(root, map_path)
    target = cache_dir(root)
    target.mkdir(parents=True, exist_ok=True)
    try:
        sha = git(root, "rev-parse", "--short", "HEAD").strip()
    except subprocess.CalledProcessError:
        sha = "-"
    when = time.strftime("%Y-%m-%dT%H:%M:%S")
    for name, seconds in green.items():
        fine_before, coarse_before = before[name]
        if keys.coarse(name) != coarse_before:
            print(f"test_cache: {name} not stored, its inputs changed while it ran", file=sys.stderr)
            continue
        under = [coarse_before]
        if seal_from:
            under.append(seal(keys, name, Path(seal_from) / f"{name}.txt"))
        elif fine_before != "-" and keys.fine(name)[0] == fine_before:
            under.append(fine_before)
        for key in under:
            if key == "-":
                continue
            pending = target / f".{key}.{os.getpid()}"
            pending.write_text(f"test={name} pass=1 seconds={seconds} when={when} wt={str(root).replace(' ', '_')} "
                               f"sha={sha} tree={'dirty' if keys.dirty else 'clean'}\n")
            os.replace(pending, target / key)
    limit = time.time() - KEEP_DAYS * 86400
    for path in target.iterdir():
        try:
            if path.stat().st_mtime < limit:
                path.unlink()
        except OSError:
            pass
    return 0


def slowest(path: Path, count: int) -> list[tuple[str, int]]:
    """The `count` slowest tests by the last run's seconds (PATH: the common git directory's test-durations, `name seconds`)."""
    seen: dict[str, int] = {}
    if path.is_file():
        for line in path.read_text().splitlines():
            words = line.split()
            if len(words) == 2 and words[1].isdigit():
                seen.setdefault(words[0], int(words[1]))
    return sorted(seen.items(), key=lambda kv: (-kv[1], kv[0]))[:count]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("command", nargs="?", choices=("lookup", "store", "explain", "kinds"))
    parser.add_argument("--slowest", type=int, default=0, metavar="N", help="print the N slowest tests (last durations)")
    parser.add_argument("names", nargs="*")
    parser.add_argument("--map", default="")
    parser.add_argument("--keys-out", default="")
    parser.add_argument("--within", type=int, default=0, metavar="SECONDS", help="take no pass older than this")
    parser.add_argument("--keys", default="")
    parser.add_argument("--results", default="")
    parser.add_argument("--seal-from", default="")
    parser.add_argument("--coarse", action="store_true")
    parser.add_argument("--root", default=str(ROOT))
    args = parser.parse_args()
    if args.coarse:
        os.environ["TEST_CACHE_COARSE"] = "1"
    root = Path(args.root).resolve()
    if args.slowest:
        for name, seconds in slowest(common_dir(root) / "test-durations", args.slowest):
            print(f"{seconds:6d} s  {name}")
        return 0
    if args.command is None:
        parser.error("a command or --slowest=N")
    if args.command == "lookup":
        return lookup(root, args.map, args.names, args.keys_out, args.within)
    if args.command == "store":
        return store(root, args.map, args.keys, args.results, args.seal_from)
    keys = Keys(root, args.map)
    for name in args.names:
        fine, why, entries = keys.fine(name)
        coarse = keys.coarse(name)
        if args.command == "kinds":
            print(f"{name} {'fine' if fine != '-' else 'never' if coarse == '-' else 'coarse'} {why}")
            continue
        if coarse == "-":
            print(f"{name}: never cached")
            continue
        print(f"{name}: {'FINE' if fine != '-' else 'COARSE'} key {keys.key(name)}")
        print(f"  why: {why}")
        if fine != "-":
            for path in keys.framing(name):
                print(f"  g {path} {keys.state('f', path)}")
            for kind, path in entries:
                print(f"  {kind} {path} {keys.state(kind, path)}")
        for part in (keys.parts(name) or [])[3:]:
            print(f"  coarse: {part}")
        for kind, key in (("fine", fine), ("coarse", coarse)):
            entry = read_entry(cache_dir(root) / key) if key != "-" else {}
            print(f"  stored under the {kind} key {key}: " + (" ".join(f"{k}={v}" for k, v in entry.items()) if entry else "no"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
