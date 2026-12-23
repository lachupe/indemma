"""A stand-in for strace and a scratch repository, shared by the tests of the parts a resume holds (tests/test_part_cache.py, tests/test_package_prechecks.py, tests/test_quick_gate_cache.py). The
stand-in runs the command and writes the trace strace would write for the files the command's scripts name in `# reads:`, `# lists:` and `# asks:` lines. Not a test module."""
import os
import subprocess
from pathlib import Path

STRACE = r'''#!/usr/bin/env python3
import os
import re
import shutil
import subprocess
import sys

words = sys.argv[1:]
trace = ""
while words and words[0].startswith("-"):
    word = words.pop(0)
    if word in ("-e", "-o"):
        value = words.pop(0)
        trace = value if word == "-o" else trace
if os.environ.get("STRACE_ARGS"):
    open(os.environ["STRACE_ARGS"], "a").write(" ".join(sys.argv[1:]) + "\n")
if os.environ.get("STRACE_LOG"):
    open(os.environ["STRACE_LOG"], "a").write("called\n")
code = subprocess.run(words).returncode
seen, lines = set(), ['7 execve("%s", ["x"], 0x7ff /* 9 vars */) = 0' % shutil.which(words[0])]


def note(verb, path):
    full = os.path.abspath(path)
    there = os.path.exists(full)
    if (verb, full) in seen:
        return
    seen.add((verb, full))
    gone = "-1 ENOENT (No such file or directory)"
    if verb == "asks":
        lines.append('7 newfstatat(AT_FDCWD, "%s", {...}, 0) = %s' % (full, "0" if there else gone))
        return
    flags = "O_RDONLY|O_CLOEXEC|O_DIRECTORY" if verb == "lists" else "O_RDONLY|O_CLOEXEC"
    lines.append('7 openat(AT_FDCWD, "%s", %s) = %s' % (full, flags, "3" if there else gone))
    if verb == "reads" and os.path.isfile(full) and re.search(r"\.(py|gd)$", full):
        for found in re.finditer(r"^# (reads|lists|asks)(?: ([\w-]+))?: (.*)$", open(full).read(), re.M):
            if not found[2] or found[2] in words:
                for named in found[3].split():
                    note(found[1], named)


for word in words:
    for path in (word, "tests/%s.py" % word):
        if os.path.isfile(path) and not path.startswith("/"):
            note("reads", path)
if os.environ.get("STRACE_ADDS"):
    lines.append(os.environ["STRACE_ADDS"])
lines.append("7 +++ exited with %d +++" % code)
with open(trace, "w") as out:
    out.write("\n".join(lines) + "\n")
sys.exit(code if code >= 0 else 128 - code)
'''


def install(folder: Path) -> Path:
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / "strace"
    path.write_text(STRACE)
    path.chmod(0o755)
    return path


def bare_env(**more: str) -> dict[str, str]:
    kept = {k: v for k, v in os.environ.items()
            if not k.startswith(("GIT_", "MUME", "NICE", "SCRATCH", "PYTHON_JOBS", "PY_TEST", "TEST_CACHE", "TEST_DEPS", "TEST_RECORD"))}
    return {**kept, "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t", **more}


def git(repo: Path, env: dict[str, str], *args: str) -> str:
    return subprocess.run(["git", *args], cwd=repo, env=env, capture_output=True, text=True, check=True).stdout
