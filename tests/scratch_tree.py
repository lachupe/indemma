"""The one place a test makes files inside the project: ROOT/.test-scratch (git-ignored), outside bake/, tools/ and tests/. A fixture package
there is named a project file (bake/shared/code_ran.py, manifest) and is imported by its folder's name once SCRATCH is on sys.path (and on
PYTHONPATH for a child process). Every folder() is a fresh one, so parallel runs never share one."""
import os
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRATCH = os.path.join(ROOT, ".test-scratch")


def folder(prefix):
    """A fresh folder under SCRATCH whose name (prefix and a random tail) is a valid Python package name; SCRATCH is put on sys.path."""
    os.makedirs(SCRATCH, exist_ok=True)
    if SCRATCH not in sys.path:
        sys.path.insert(0, SCRATCH)
    return os.path.realpath(tempfile.mkdtemp(prefix=prefix, dir=SCRATCH))


def child_env(env=None):
    """`env` (os.environ by default) with SCRATCH on PYTHONPATH, for a process that imports a fixture package."""
    env = dict(os.environ if env is None else env)
    env["PYTHONPATH"] = os.pathsep.join([SCRATCH] + [p for p in env.get("PYTHONPATH", "").split(os.pathsep) if p])
    return env
