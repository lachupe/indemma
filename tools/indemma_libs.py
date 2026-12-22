"""What the closing rule asks of the shared C++ libraries: a commit or a Qt suite of theirs is written
`indemma-libs:<sha or TestName>` and holds only on the libraries' origin/main as last fetched (ADR 0521)."""
from __future__ import annotations

import re
import subprocess
from pathlib import Path

NAME = "indemma-libs"
PREFIX = NAME + ":"
COMMIT = rf"(?:{PREFIX})?[0-9a-f]{{7,40}}"
SUITE = rf"{PREFIX}Test[A-Za-z0-9_]+"
MAIN = "origin/main"


def named(value: str) -> bool:
    return str(value).startswith(PREFIX)


def bare(value: str) -> str:
    return str(value).removeprefix(PREFIX)


def short(commit: str) -> str:
    return (PREFIX if named(commit) else "") + bare(commit)[:12]


def git(folder: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["git", "-C", str(folder), *args], capture_output=True, text=True)


def repo() -> Path | None:
    try:
        import native_libs
        folder = Path(native_libs.core_dir())
    except (ImportError, OSError, subprocess.SubprocessError):
        return None
    return folder if folder.is_dir() and git(folder, "rev-parse", "-q", "--verify", f"{MAIN}^{{commit}}").returncode == 0 else None


def is_ancestor(commit: str, ref: str) -> bool:
    folder = repo()
    ref = MAIN if ref in ("HEAD", MAIN) else ref
    if folder is None or not named(commit) or not (named(ref) or ref == MAIN):
        return False
    return git(folder, "merge-base", "--is-ancestor", bare(commit), bare(ref)).returncode == 0


def has_suite(name: str) -> bool | None:
    folder = repo()
    if folder is None:
        return None
    wanted = rf"(add_test\(NAME +|[a-z]+_test\(){re.escape(bare(name))}( |\)|$)"
    return git(folder, "grep", "-qE", wanted, MAIN, "--", "*CMakeLists.txt").returncode == 0
