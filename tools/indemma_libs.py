"""What the closing rule asks of the shared C++ libraries: a commit or a Qt suite of theirs is written
`indemma-libs:<sha or TestName>` and holds only on the libraries' origin/main as last fetched (ADR 0521)."""
from __future__ import annotations

import re
import subprocess
from pathlib import Path

import ticket_ids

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


def fetch() -> bool:
    folder = repo()
    return folder is not None and git(folder, "fetch", "-q", "origin").returncode == 0


def newest_naming(ids: list[str]) -> str:
    """The newest commit of their main whose subject or `Fixes:` trailer names one of these ticket ids; '' for none."""
    import trailers
    folder = repo()
    if folder is None:
        return ""
    fixing = {sha for sha, values in trailers.log(folder, MAIN, "Fixes") if set(ticket_ids.TICKET.findall(" ".join(values))) & set(ids)}
    for line in git(folder, "log", "--format=%H %s", MAIN).stdout.splitlines():
        sha, _, subject = line.partition(" ")
        if sha in fixing or set(ticket_ids.TICKET.findall(ticket_ids.spelled(subject))) & set(ids):
            return sha
    return ""


STEP = re.compile(r"\b(?:(?P<off>if)\s*\(\s*(?:FALSE|OFF|NO|0)\s*\)|(?P<on>if)\s*\(|(?P<other>else(?:if)?)\s*\(|(?P<end>endif)\s*\(|"
                  r"(?:add_test\s*\(\s*NAME\s+|\w+_test\s*\(\s*)(?P<suite>Test\w+))", re.I)


def registered(cmake: str) -> set[str]:
    found, dead = set(), []
    for step in STEP.finditer(re.sub(r"#[^\n]*", "", cmake)):
        if step["off"] or step["on"]:
            dead.append(bool(step["off"]))
        elif step["other"] and dead:
            dead[-1] = False
        elif step["end"] and dead:
            dead.pop()
        elif step["suite"] and not any(dead):
            found.add(step["suite"])
    return found


def has_suite(name: str) -> bool | None:
    folder = repo()
    if folder is None:
        return None
    files = git(folder, "grep", "-lw", "-e", bare(name), MAIN, "--", "*CMakeLists.txt").stdout.split()
    return any(bare(name) in registered(git(folder, "show", file).stdout) for file in files)
