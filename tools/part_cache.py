#!/usr/bin/env python3
"""A part of a preflight or a gate (a Python test module, the side probe, the input guards, the map-bound check) is held when it
passed and nothing it read has moved: the fine key of tools/test_cache.py, with the list of what the part's own processes read.

    tools/part_cache.py lookup test_NAME.py...              a line `MODULE HH:MM SECONDS` for each held module
    tools/part_cache.py module test_NAME.py --limit=SECONDS --said=FILE      runs one Python test module and stores its pass
    tools/part_cache.py run NAME --log=FILE --said=FILE [--own=DIR] -- COMMAND ...      holds or runs any other part

A list is trusted only when strace followed every process and every line was understood. A part that reads git, the network, another
process or a file that moved while it ran is asked every time; so is a red one (it is run once, never again for the trace), a cut-off one and
every part where strace is missing. Nothing is traced, held or sealed unless TEST_RECORD=1; PY_TEST_REUSE=0 stops the tracing as well.
docs/manual/landing.md, "Parts held", says it in full. --said gets `NAME asked (WHY)` or `NAME held from HH:MM`.
"""
from __future__ import annotations

import argparse
import contextlib
import os
import re
import shutil
import signal
import stat
import subprocess
import sys
import tempfile
import time
from datetime import datetime, timedelta
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_cache import (  # noqa: E402
    DEPS_VERSION,
    ROOT,
    Keys,
    below,
    cache_dir,
    common_dir,
    file_digest,
    listable,
    plain,
    pyc_source,
    read_entry,
    seal,
    sealed_dir,
    through_handle,
)

PARTS_VERSION = "1"
HELD_FOR = timedelta(hours=24)
HASHED_UP_TO = 16 << 20
CLOCK_SLACK_NS = 20_000_000
FRAMING = ("tools/py_tests.sh", "tools/preflight.sh", "tools/part_cache.py", "tools/test_cache.py", "tools/machine.sh",
           "tools/lib/machine.sh", "tests/python_test_timeout.py")
RUNS_STRACE = ("test_quick_gate_cache.py", "test_quick_gate_verifier.py")
SETTINGS = ("MUME_", "INDEMMA_", "PYTHON", "LC_", "LANG", "GODOT_BIN", "BAKE_JOBS", "SHAPE_LAND_ONLY")
SETTINGS_WHOLE = ("PATH", "HOME")
MOUNTS = "/proc/mounts"
KERNEL_CONSTANTS = ("/proc/sys/", "/proc/filesystems", MOUNTS, "/sys/devices/system/cpu", "/sys/fs/cgroup")
TRACE = ("%file,clone,clone3,fork,vfork,unshare,setns,kill,pidfd_open,process_vm_readv,fchdir,connect,sendto,sendmsg,"
         "sendmmsg")
LOAD = ("-m", "tests.python_test_timeout", "--plain")
MODULE_COMMAND = "\0".join(LOAD)

LINE = re.compile(r"^(\d+)\s+(.*)$")
RESUMED = re.compile(r"^<\.\.\. (\w+) resumed>(.*)$")
CALL = re.compile(r"^(\w+)\((.*)$")
RESULT = re.compile(r"^.*\)\s+= (-?\d+|\?)(.*)$")
FOLDER = r'(?:AT_FDCWD|-?\d+)(?:<((?:[^\\>]|\\.)*)>)?(\(deleted\))?'
STRING = r'"((?:[^"\\]|\\.)*)"(\.\.\.)?'
AT = re.compile(FOLDER + r", " + STRING)
PLAIN = re.compile(STRING)

READS_AT = {"openat", "openat2", "execveat"}
READS = {"open", "execve"}
ASKS_AT = {"newfstatat", "statx", "faccessat", "faccessat2", "readlinkat"}
ASKS = {"stat", "lstat", "access", "readlink", "statfs", "getxattr", "lgetxattr", "listxattr", "llistxattr"}
MAKES_AT = {"mkdirat", "mknodat"}
MAKES = {"mkdir", "mknod", "creat"}
MOVES_AT = {"renameat", "renameat2", "linkat"}
MOVES = {"rename", "link"}
CHANGES_AT = {"unlinkat", "fchmodat", "fchmodat2", "fchownat", "utimensat", "futimesat"}
CHANGES = {"unlink", "rmdir", "chmod", "chown", "lchown", "utime", "utimes", "truncate", "setxattr", "lsetxattr"}
CLONES = {"clone", "clone3", "fork", "vfork"}
WATCHES = {"kill", "pidfd_open", "process_vm_readv"}


class Unproved(Exception):
    pass


class Trace:
    def __init__(self, root: Path, git_dirs: list[str], own: list[str]):
        self.root = str(root)
        self.git_dirs = git_dirs
        self.made = set(own)
        self.own = list(own)
        self.folders: dict[str, list[str]] = {}
        self.pids: set[str] = set()
        self.ended: set[str] = set()
        self.waiting: dict[str, tuple[str, str]] = {}
        self.links: dict[str, str] = {}
        self.entries: dict[tuple[str, str], bool | None] = {}

    def read(self, text: str) -> dict[tuple[str, str], bool | None]:
        if text and not text.endswith("\n"):
            raise Unproved("the trace is cut off in its last line")
        for line in text.splitlines():
            match = LINE.match(line)
            if not match:
                raise Unproved(f"the trace has a line that is not a call: {line[:80]}")
            pid, rest = match.groups()
            if rest.startswith("+++"):
                self.folders.pop(pid, None)
                self.waiting.pop(pid, None)
                self.ended.add(pid)
                continue
            if rest.startswith("---"):
                continue
            self.know(pid)
            again = RESUMED.match(rest)
            if again:
                name, head = self.waiting.pop(pid, ("", ""))
                if name != again[1]:
                    raise Unproved(f"the trace lost the start of a call: {line[:80]}")
                rest = head + again[2]
            elif rest.endswith("<unfinished ...>"):
                rest = rest.removesuffix("<unfinished ...>")
                call = CALL.match(rest)
                if not call:
                    raise Unproved(f"the trace has a line that is not a call: {line[:80]}")
                self.waiting[pid] = (call[1], rest.rstrip() + " ")
                continue
            self.call(pid, rest)
        for name, _head in self.waiting.values():
            raise Unproved(f"the trace ends inside {name}")
        for pid in self.folders:
            raise Unproved(f"the trace has no exit line for process {pid}")
        return self.entries

    def know(self, pid: str) -> None:
        if pid in self.folders:
            return
        if not self.pids:
            self.folders[pid] = [self.root]
        else:
            starting = [(self.folders[p], head) for p, (name, head) in self.waiting.items() if name in CLONES]
            if len(starting) != 1:
                raise Unproved(f"the trace does not say which process started {pid}")
            cell, head = starting[0]
            self.folders[pid] = cell if "CLONE_FS" in head else [cell[0]]
        self.pids.add(pid)
        self.ended.discard(pid)

    def call(self, pid: str, rest: str) -> None:
        call, result = CALL.match(rest), RESULT.match(rest)
        if not call:
            raise Unproved(f"the trace has a line that is not a call: {rest[:80]}")
        name, words = call.groups()
        if not result:
            if rest.rstrip().endswith("= ?") or name == "exit_group":
                return
            raise Unproved(f"the trace has a call with no result: {rest[:80]}")
        if result[1] == "?":
            return
        done, said = int(result[1]) >= 0, result[2]
        if name in CLONES:
            self.clone(pid, words, result[1])
        elif name in WATCHES:
            target = re.match(r"-?(\d+)", words)
            if name != "kill" or not target or (target[1] != "0" and target[1] not in self.pids):
                raise Unproved(f"it watches other processes ({name})")
        elif name in ("connect", "sendto", "sendmsg", "sendmmsg"):
            self.socket(pid, words, done, said)
        elif name == "fchdir":
            folder = re.match(FOLDER, words)
            if done and (not folder or not folder[1]):
                raise Unproved("fchdir to a folder the trace does not name")
            if done:
                self.folders[pid][0] = plain(folder[1])
        elif name == "chdir":
            path = self.path(pid, PLAIN.match(words), None)
            self.enter("f", path, done, said)
            if done:
                self.folders[pid][0] = path
        elif name == "getcwd" or (name in READS | ASKS and words.startswith('""')):
            return
        elif name in READS | ASKS:
            self.touch(name, self.path(pid, PLAIN.match(words), None), words, done, said)
        elif name in READS_AT | ASKS_AT:
            at = self.at(pid, words)
            if at is not None:
                self.touch(name, at, words, done, said)
        elif name in MAKES | CHANGES:
            self.write(name, self.path(pid, PLAIN.match(words), None), done, said, name in MAKES)
        elif name in MAKES_AT | CHANGES_AT:
            at = self.at(pid, words)
            if at is not None:
                self.write(name, at, done, said, name in MAKES_AT)
        elif name in MOVES | MOVES_AT:
            self.move(pid, name, words, done, said)
        elif name in ("symlink", "symlinkat"):
            target = PLAIN.match(words)
            if not target:
                raise Unproved(f"a call that was not understood: {rest[:80]}")
            after = words[target.end() + 2:]
            path = self.at(pid, after) if name == "symlinkat" else self.path(pid, PLAIN.match(after), None)
            self.write(name, path, done, said, True)
            if done and path:
                self.links[path] = plain(target[1])
        else:
            raise Unproved(f"it calls {name}, which this reader does not follow")

    def clone(self, pid: str, words: str, child: str) -> None:
        if not child.isdigit():
            return
        if child in self.ended:
            self.ended.discard(child)
        elif child not in self.folders:
            cell = self.folders[pid]
            self.folders[child] = cell if "CLONE_FS" in words else [cell[0]]
            self.pids.add(child)

    def socket(self, pid: str, words: str, done: bool | None, said: str) -> None:
        if "sa_family=" not in words:
            return
        if "sa_family=AF_UNIX" not in words:
            raise Unproved("it reads the network")
        path = re.search(r"sun_path=" + STRING, words)
        if not path:
            raise Unproved("it talks to another process")
        where = self.path(pid, path, None)
        if self.is_made(where):
            return
        if done or "ENOENT" not in said:
            raise Unproved(f"it talks to another process ({where})")
        self.enter("f", where, done, said)

    def at(self, pid: str, words: str) -> str | None:
        match = AT.match(words)
        if not match:
            if re.match(FOLDER + r", NULL", words):
                return None
            raise Unproved(f"a call that was not understood: {words[:80]}")
        folder, _deleted, name, _cut = match.groups()
        if not name:
            return None
        if folder is None and not name.startswith("/") and not words.startswith("AT_FDCWD"):
            raise Unproved("a path below a folder the trace does not name")
        return self.path(pid, PLAIN.match(words[match.start(3) - 1:]), None if folder is None else plain(folder))

    def path(self, pid: str, match: re.Match | None, folder: str | None) -> str:
        if not match or match[2]:
            raise Unproved("a path the trace does not give in full")
        path = os.path.join(folder or self.folders[pid][0], plain(match[1]))
        if through_handle(path):
            raise Unproved(f"it reads through a handle of a process ({path})")
        if "/../" in path + "/":
            path = os.path.join(os.path.realpath(os.path.dirname(path)), os.path.basename(path))
        return "/" + os.path.normpath(path).lstrip("/")

    def is_made(self, path: str) -> bool:
        while path != "/":
            if path in self.made:
                return True
            path = os.path.dirname(path)
        return False

    def touch(self, name: str, path: str, words: str, done: bool | None, said: str) -> None:
        opened = name.startswith("open")
        if opened and done and "O_CREAT" in words and ("O_EXCL" in words or "O_TRUNC" in words):
            self.write(name, path, done, said, True)
            return
        if opened and "O_TMPFILE" in words:
            return
        if opened and done and re.search(r"\bO_(WRONLY|RDWR)\b", words):
            self.write(name, path, done, said, False)
            return
        if name == "statfs" and done and not path.startswith("/sys/"):
            raise Unproved("it asks how much room the disk has")
        listed = opened and (done is not False) and ("O_DIRECTORY" in words or os.path.isdir(path))
        self.enter("d" if listed else "f", path, done, said)
        label = re.match(r"<((?:[^\\>]|\\.)*)>", said) if opened and done else None
        real = plain(label[1]) if label else ""
        if real != self.root and below(real, self.root) and real != self.resolve(path):
            self.enter("d" if listed else "f", real, None, said)

    def linked(self, path: str) -> str:
        cut = ""
        for part in path.split("/")[1:]:
            cut += "/" + part
            if cut in self.links:
                return cut
        return ""

    def resolve(self, path: str) -> str:
        for _ in range(40):
            cut = self.linked(path)
            if not cut:
                return path
            path = os.path.normpath(os.path.join(os.path.dirname(cut), self.links[cut])) + path[len(cut):]
        raise Unproved(f"a loop of links ({path[:80]})")

    def write(self, name: str, path: str, done: bool | None, said: str, makes: bool) -> None:
        if "__pycache__" in path or (path.startswith("/dev/") and not path.startswith("/dev/shm/")):
            return
        path = os.path.join(self.resolve(os.path.dirname(path)), os.path.basename(path))
        if done is False:
            self.enter("f", path, "EEXIST" in said, said)
        elif makes:
            if not self.is_made(path):
                self.made.add(path)
        elif not self.is_made(path):
            raise Unproved(f"it changes a file it did not make ({path}, {name})")

    def move(self, pid: str, name: str, words: str, done: bool | None, said: str) -> None:
        shape = AT if name in MOVES_AT else PLAIN
        first = shape.match(words)
        after = words[first.end() + 2:] if first else ""
        paths = [self.at(pid, part) if shape is AT else self.path(pid, PLAIN.match(part), None) for part in (words, after)]
        if name.startswith("link"):
            self.enter("f", paths[0], done, said)
        else:
            self.write(name, paths[0], done, said, False)
        self.write(name, paths[1], done, said, True)
        if name.startswith("link") or not done:
            return
        if "RENAME_EXCHANGE" in words:
            raise Unproved("it swaps two paths")
        old, new = paths
        for key in [k for k in self.links if below(k, new)]:
            del self.links[key]
        for key in [k for k in self.links if below(k, old)]:
            self.links[new + key[len(old):]] = self.links.pop(key)

    def enter(self, kind: str, path: str, done: bool | None, said: str) -> None:
        path = self.resolve(path)
        if "__pycache__" in path.split("/"):
            if path.endswith("/__pycache__"):
                return
            source = pyc_source(path)
            if not source or not (os.path.isfile(source) or self.is_made(source)):
                raise Unproved(f"a compiled file with no source beside it ({path})")
            path, done = source, None
        if self.is_made(path):
            return
        if any(below(own, path) for own in self.own) and kind == "f":
            return
        if any(below(path, folder) for folder in self.git_dirs):
            raise Unproved("it reads git")
        if below(path, "/dev") and not path.startswith("/dev/shm/"):
            return
        if below(path, "/proc") or below(path, "/sys"):
            who = path.split("/")[2] if path.count("/") >= 2 else ""
            if who in ("self", "thread-self") or who in self.pids:
                inner = path.split("/")[3:]
                if inner and (inner[0] in ("cwd", "root") or (len(inner) > 1 and inner[0] in ("fd", "map_files"))):
                    raise Unproved(f"it reads through a handle of a process ({path})")
                return
            if not any(below(path, constant.rstrip("/")) for constant in KERNEL_CONSTANTS):
                raise Unproved(f"it watches the machine ({path})")
        there = True if done else False if done is False and re.search(r"\bENO(ENT|TDIR)\b", said) else None
        if there is False and not listable(path) and not os.path.islink(path):
            kind, path, there = "d", os.path.dirname(path), None
        if not listable(path):
            raise Unproved(f"a path no list can hold ({path!r})")
        if below(path, self.root):
            path = os.path.relpath(path, self.root)
        before = self.entries.get((kind, path))
        if before is not None and there is not None and before != there:
            raise Unproved(f"{path} came or went while it ran")
        self.entries[(kind, path)] = there if there is not None else before


class Parts(Keys):
    def __init__(self, root: Path, commands: dict[str, str]):
        self.root = root
        self.commands = commands
        self.sealed = sealed_dir(root)
        self.coarse_only = os.environ.get("TEST_CACHE_COARSE", "") not in ("", "0")
        self._states: dict[tuple[str, str], str] = {}
        self._fine: dict[str, tuple[str, str, list[tuple[str, str]]]] = {}
        self.settings = [f"env {k}={v}" for k, v in sorted(os.environ.items()) if k.startswith(SETTINGS) or k in SETTINGS_WHOLE]

    def own(self, name: str) -> list[str] | None:
        return ["part", PARTS_VERSION, sys.executable, sys.version, self.commands.get(name, MODULE_COMMAND), *self.settings]

    def framing(self, name: str) -> tuple[str, ...]:
        return FRAMING

    def witness(self, name: str) -> str:
        return witness_of(name)

    def _state(self, kind: str, path: str) -> str:
        full = os.path.join(self.root, path)
        if kind == "d":
            return super()._state(kind, path)
        try:
            itself = os.lstat(full)
        except OSError:
            return "gone"
        link = f"link {os.readlink(full)} " if stat.S_ISLNK(itself.st_mode) else ""
        try:
            found = os.stat(full)
        except OSError:
            return link + "gone"
        if stat.S_ISDIR(found.st_mode):
            return link + "dir"
        if not stat.S_ISREG(found.st_mode):
            return link + "special"
        mode = "x" if found.st_mode & 0o111 else "-"
        hashed = not path.startswith("/") or path.startswith(KERNEL_CONSTANTS)
        if hashed and found.st_size <= HASHED_UP_TO:
            return f"{link}{mode} {file_digest(Path(os.path.realpath(full)))}"
        return f"{link}{mode} stat {found.st_size} {found.st_mtime_ns} {found.st_ctime_ns}"


def witness_of(name: str) -> str:
    return f"tests/{name.removeprefix('python.')}" if name.startswith("python.") else ""


def git_dirs(root: Path) -> list[str]:
    try:
        common = common_dir(root)
    except (OSError, subprocess.CalledProcessError):
        return []
    return [str(root / ".git"), os.path.realpath(common)]


def held(keys: Parts, name: str) -> dict[str, str]:
    key = keys.fine(name)[0]
    entry = read_entry(cache_dir(keys.root) / key) if key != "-" else {}
    if entry.get("pass") != "1" or entry.get("test") != name:
        return {}
    try:
        age = datetime.now() - datetime.fromisoformat(entry["when"])
    except (KeyError, ValueError):
        return {}
    return {**entry, "key": key} if timedelta(0) <= age < HELD_FOR else {}


def moved(root: Path, entries: dict[tuple[str, str], bool | None], began_ns: int) -> str:
    for (kind, path), there in entries.items():
        full = os.path.join(root, path)
        if path.startswith(KERNEL_CONSTANTS):
            continue
        try:
            itself = os.lstat(full)
        except OSError:
            if there:
                return path
            continue
        if there is False:
            return path
        changed = itself.st_ctime_ns if kind == "d" or not stat.S_ISDIR(itself.st_mode) else 0
        if stat.S_ISLNK(itself.st_mode):
            try:
                found = os.stat(full)
            except OSError:
                found = None
            if found and (kind == "d" or not stat.S_ISDIR(found.st_mode)):
                changed = max(changed, found.st_ctime_ns)
        if changed >= began_ns - CLOCK_SLACK_NS:
            return path
    return ""


def mounts() -> str:
    return file_digest(Path(os.path.realpath(MOUNTS))) if os.path.isfile(MOUNTS) else "none"


def keep(root: Path, name: str, command: str, entries: dict[tuple[str, str], bool | None], seconds: float, began_ns: int,
         output: bytes, mounted: str) -> None:
    witness = witness_of(name)
    if witness and ("f", witness) not in entries:
        raise Unproved("the trace does not hold the module itself")
    keys = Parts(root, {name: command})
    keys.fine_key(name, sorted(entries))
    changed = moved(root, entries, began_ns)
    if not changed and ("f", MOUNTS) in entries and mounts() != mounted:
        changed = MOUNTS
    if changed:
        raise Unproved(f"{changed} moved while it ran")
    with tempfile.NamedTemporaryFile("w", suffix=".txt") as fresh:
        fresh.write(f"# deps {DEPS_VERSION}\n" + "".join(f"{kind} {path}\n" for kind, path in sorted(entries)))
        fresh.flush()
        key = seal(keys, name, Path(fresh.name))
    if key == "-":
        raise Unproved("its list was not sealed")
    folder = cache_dir(root)
    folder.mkdir(parents=True, exist_ok=True)
    entry = f"test={name} pass=1 seconds={seconds:.0f} when={datetime.now():%Y-%m-%dT%H:%M:%S}\n"
    for path, content in ((folder / f"{key}.out", output), (folder / key, entry.encode())):
        pending = path.with_name(f".{path.name}.{os.getpid()}")
        pending.write_bytes(content)
        os.replace(pending, path)


def bare_reason(root: Path, name: str) -> str:
    mark = sealed_dir(root) / name / "bare"
    said, _, why = mark.read_text().partition("\n") if mark.is_file() else ("", "", "")
    return why.strip() if said == bare_digest(root, name) else ""


def bare_digest(root: Path, name: str) -> str:
    witness = witness_of(name)
    return f"{PARTS_VERSION} {file_digest(root / witness) if witness else '-'}"


def mark_bare(root: Path, name: str, why: str) -> None:
    mark = sealed_dir(root) / name / "bare"
    with contextlib.suppress(OSError):
        mark.parent.mkdir(parents=True, exist_ok=True)
        mark.write_text(f"{bare_digest(root, name)}\n{why}\n", errors="backslashreplace")


def switched_on() -> bool:
    return os.environ.get("TEST_RECORD", "0") == "1"


def not_recorded(root: Path, name: str) -> str:
    if not switched_on():
        return "recording is off, TEST_RECORD=1 turns it on"
    if not shutil.which("strace"):
        return "no strace here, so nothing says what it reads"
    try:
        return bare_reason(root, name)
    except (OSError, subprocess.CalledProcessError):
        return "no git folder here to keep its list in"


def started(command: list[str], root: Path, log) -> int:
    child = subprocess.Popen(command, cwd=root, stdout=log, stderr=subprocess.STDOUT if log else None)

    def stop(number, _frame):
        """Not child.wait(): the wait() this interrupts holds the child's lock, so a second one in the same thread never returns."""
        if child.returncode is None:
            with contextlib.suppress(ProcessLookupError, ChildProcessError):
                os.kill(child.pid, signal.SIGTERM if command[0] != "strace" else signal.SIGKILL)
                os.waitpid(child.pid, 0)
        os._exit(128 + number)

    for number in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(number, stop)
    code = child.wait()
    return 128 - code if code < 0 else code


def recorded(root: Path, name: str, command: list[str], identity: str, own: list[str], log: Path | None) -> tuple[int, str]:
    with tempfile.TemporaryDirectory(prefix="indemma-part-") as folder:
        trace = Path(folder) / "trace"
        passed = Path(folder) / "passed"
        if name.startswith("python."):
            command = [*command, str(passed)]
        began, began_ns, mounted = time.monotonic(), time.time_ns(), mounts()
        with open(log, "wb") if log else open(os.devnull, "wb") as out:
            code = started(["strace", "-f", "-q", "-y", "--kill-on-exit", "--seccomp-bpf", "-e", f"trace={TRACE}", "-e", "signal=none",
                            "-o", str(trace), *command], root, out if log else None)
        if code == 76 and name.startswith("python."):
            return code, "sandbox unavailable"
        if code == 77 and name.startswith("python."):
            return code, "all checks skipped"
        if code != 0:
            return code, "its last run was red"
        if name.startswith("python.") and not passed.exists():
            return code, "its run skipped checks"
        try:
            entries = Trace(root, git_dirs(root), own).read(trace.read_text(errors="surrogateescape"))
            keep(root, name, identity, entries, time.monotonic() - began, began_ns, log.read_bytes() if log else b"", mounted)
        except Unproved as reason:
            if "moved while it ran" not in str(reason):
                mark_bare(root, name, str(reason))
            return code, str(reason)
        except OSError as error:
            return code, f"its list could not be kept: {error}"
    return code, ""


def say(path: str, line: str) -> None:
    with open(path, "a", errors="backslashreplace") as said:
        said.write(line + "\n")


def run_module(root: Path, module: str, limit: str, said: str) -> int:
    name = f"python.{module}"
    timed = ["timeout", "-k", "10", limit, "python3"]
    bare = [*timed, *LOAD, module]
    if os.environ.get("PY_TEST_REUSE", "1") != "1":
        os.execvp(bare[0], bare)
    why = "it runs strace itself" if module in RUNS_STRACE else not_recorded(root, name)
    if why:
        say(said, f"{module} asked ({why})")
        os.execvp(bare[0], bare)
    code, why = recorded(root, name, [*timed, *LOAD, module.removesuffix(".py")], MODULE_COMMAND, [], None)
    say(said, f"{module} asked" + (f" ({why})" if why else ""))
    return code


def run_part(root: Path, name: str, command: list[str], own: str, log: Path, said: str, reuse: bool) -> int:
    identity = "\0".join(command)
    if own:
        identity = identity.replace(own, "OWN")
    why = not_recorded(root, name) if reuse else "PY_TEST_REUSE=0"
    if not why and own and os.path.isdir(own) and os.listdir(own):
        why = "its own folder is not empty"
    if not why and reuse:
        keys = Parts(root, {name: identity})
        found = held(keys, name)
        output = cache_dir(root) / f"{found.get('key')}.out"
        if found and output.is_file():
            log.write_bytes(output.read_bytes())
            say(said, f"{name} held from {found['when'][11:16]}")
            return 0
    if why:
        say(said, f"{name} asked ({why})")
        with open(log, "wb") as out:
            return started(command, root, out)
    code, why = recorded(root, name, command, identity, [os.path.abspath(own)] if own else [], log)
    say(said, f"{name} asked" + (f" ({why})" if why and code == 0 else ""))
    return code


def lookup(root: Path, modules: list[str]) -> int:
    if not switched_on() or not shutil.which("strace"):
        return 0
    try:
        keys = Parts(root, {})
    except (OSError, subprocess.CalledProcessError):
        return 0
    for module in modules:
        found = held(keys, f"python.{module}")
        if found:
            print(module, found["when"][11:16], found.get("seconds", "0"))
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=("lookup", "module", "run"))
    parser.add_argument("names", nargs="+")
    parser.add_argument("--limit", default="300")
    parser.add_argument("--said", default=os.devnull)
    parser.add_argument("--log", default="")
    parser.add_argument("--own", default="")
    words = sys.argv[1:]
    cut = words.index("--") if "--" in words else len(words)
    args = parser.parse_args(words[:cut])
    if args.command == "lookup":
        return lookup(ROOT, args.names)
    if args.command == "module":
        return run_module(ROOT, args.names[0], args.limit, args.said)
    if not args.log or cut + 1 >= len(words):
        parser.error("run needs --log=FILE and -- COMMAND")
    return run_part(ROOT, args.names[0], words[cut + 1:], args.own, Path(args.log), args.said,
                    os.environ.get("PY_TEST_REUSE", "1") == "1")


if __name__ == "__main__":
    sys.exit(main())
