import os
import shutil
import subprocess
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
SESSION_ENV = frozenset(("CODEX_THREAD_ID", "CODEX_SESSION_ID", "CLAUDE_CODE_SESSION_ID", "CLAUDE_PID"))


def status_env(overrides=None, /, base=None, **more) -> dict[str, str]:
    source = os.environ if base is None else base
    env = {key: value for key, value in source.items()
           if not key.startswith("INDEMMA_") and key not in SESSION_ENV}
    if overrides:
        env.update(overrides)
    env.update(more)
    return env


def patch_status_env(overrides=None, /, **more):
    return mock.patch.dict(os.environ, status_env(overrides, **more), clear=True)


def copy_status_tools(target: Path) -> None:
    target.mkdir(parents=True, exist_ok=True)
    for source in [*(ROOT / "tools").glob("status*.py"), ROOT / "tools/records.py", ROOT / "tools/ticket_ids.py"]:
        shutil.copy(source, target / source.name)


PARENT_SESSION = {"INDEMMA_SESSION_ID": "parent-session", "INDEMMA_SESSION_NAME": "parent", "INDEMMA_MACHINE": "parentbox"}


def parent_board(tmp: Path) -> tuple[dict, Path]:
    board = Path(tmp) / "parent-board"
    board.mkdir(parents=True)
    run = {"cwd": board, "check": True, "capture_output": True}
    subprocess.run(["git", "init", "-q"], **run)
    subprocess.run(["git", "-c", "user.email=t@t", "-c", "user.name=t", "commit", "-q", "--allow-empty", "-m", "seed"], **run)
    sessions = Path(tmp) / "parent-sessions"
    sessions.mkdir()
    env = status_env(PARENT_SESSION, INDEMMA_STATUS_REPO=str(board), INDEMMA_SESSIONS_DIR=str(sessions))
    return env, board


def board_writes(board: Path) -> list[str]:
    log = subprocess.run(["git", "log", "--format=%s", "HEAD"], cwd=board, capture_output=True, text=True, check=True)
    files = sorted(str(p.relative_to(board)) for p in board.rglob("*") if p.is_file() and ".git" not in p.relative_to(board).parts)
    sessions = board.parent / "parent-sessions"
    return log.stdout.split("\n")[:-2] + files + sorted(p.name for p in sessions.iterdir())
