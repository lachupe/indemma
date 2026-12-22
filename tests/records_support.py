"""A scratch checkout whose records live on a scratch records branch (tools/records.py), for tests that write records."""
import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
AUTHOR = {"GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}


def git(cwd: Path, *args: str) -> str:
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, check=True,
                          env={**os.environ, **AUTHOR}).stdout.strip()


def ledger_checkout(tmp: Path, name: str = "work") -> Path:
    """A clone of a scratch origin with an empty main and a records branch holding only the ignore file; its records copy
    and links made. The caller sets the commit identity (os.environ) for the writes it makes."""
    import sys
    sys.path.insert(0, str(ROOT / "tools"))
    import records
    tmp = Path(tmp)
    origin = tmp / "origin.git"
    git(tmp, "init", "-q", "--bare", "-b", "main", str(origin))
    seed = tmp / "seed"
    git(tmp, "clone", "-q", str(origin), str(seed))
    (seed / ".gitignore").write_text("".join(f"/{link}\n" for link in records.LINKS) + "/.records*\n/.rgignore\n")
    git(seed, "add", ".gitignore")
    git(seed, "commit", "-qm", "main")
    git(seed, "push", "-q", "origin", "HEAD:main")
    git(seed, "checkout", "-q", "--orphan", "ledger-seed")
    git(seed, "rm", "-rq", "--cached", ".gitignore")
    (seed / ".gitignore").write_text(records.IGNORED)
    git(seed, "add", ".gitignore")
    git(seed, "commit", "-qm", "records")
    git(seed, "push", "-q", "origin", f"HEAD:refs/heads/{records.BRANCH}")
    work = tmp / name
    git(tmp, "clone", "-q", str(origin), str(work))
    records.ensure(work)
    return work
