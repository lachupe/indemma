import contextlib
import json
import os
import sqlite3
from pathlib import Path


def identity(folder: Path) -> dict:
    keys = ("INDEMMA_SESSION_ID", "CODEX_THREAD_ID", "CODEX_SESSION_ID", "CLAUDE_CODE_SESSION_ID")
    ident = next((os.environ[key] for key in keys if os.environ.get(key)), "")
    name = os.environ.get("INDEMMA_SESSION_NAME", "")
    if ident and not name and ident == os.environ.get("CLAUDE_CODE_SESSION_ID"):
        record = folder / f"{os.environ.get('CLAUDE_PID', '')}.json"
        for file in [record] if record.is_file() else sorted(folder.glob("*.json")):
            with contextlib.suppress(ValueError, OSError):
                data = json.loads(file.read_text())
                if data.get("sessionId", ident) == ident:
                    name = data.get("name") or ""
                    break
    native = next((os.environ[key] for key in keys[1:] if os.environ.get(key)), "")
    found = {"session": ident, "name": name}
    if native and native != ident:
        found["harness_session"] = native
    return found


def current() -> str:
    if os.environ.get("INDEMMA_HARNESS"):
        return os.environ["INDEMMA_HARNESS"]
    if os.environ.get("CODEX_THREAD_ID") or os.environ.get("CODEX_SESSION_ID"):
        return "codex"
    return "claude" if os.environ.get("CLAUDE_CODE_SESSION_ID") else "generic"


def model_name(value) -> str:
    return " ".join(value.split())[:100] if isinstance(value, str) else ""


def claude_sessions(folder: Path, ours, alive) -> list[dict]:
    found = []
    for file in sorted(folder.glob("*.json")):
        with contextlib.suppress(OSError, ValueError, TypeError):
            data = json.loads(file.read_text())
            if not alive(data.get("pid")) or not ours(str(data.get("cwd", ""))):
                continue
            found.append({"id": data.get("sessionId", ""), "name": data.get("name", ""),
                          "status": data.get("status", "unknown"), "harness": "claude", "wake": "poll",
                          "model": model_name(data.get("model")),
                          "live_idle": data.get("status") == "idle",
                          "folder": Path(data.get("cwd", "")).name,
                          "updated": int(data.get("updatedAt") or 0) // 1000,
                          "bridge": data.get("bridgeSessionId", "")})
    return found


def codex_sessions(folder: Path, ours, since: float) -> list[dict]:
    databases = sorted(folder.glob("state_*.sqlite"), reverse=True)
    if not databases:
        return []
    found = []
    with contextlib.closing(sqlite3.connect(databases[0].as_uri() + "?mode=ro", uri=True, timeout=1)) as db:
        columns = {row[1] for row in db.execute("PRAGMA table_info(threads)")}
        required = {"id", "title", "cwd", "updated_at", "archived"}
        if not required <= columns:
            raise ValueError("session metadata schema is unsupported")
        model_column = "model" if "model" in columns else "NULL"
        for ident, title, cwd, updated, archived, model in db.execute(
                f"SELECT id, title, cwd, updated_at, archived, {model_column} FROM threads WHERE updated_at >= ?", (since,)):
            if ours(cwd or ""):
                found.append({"id": ident, "name": title or ident[:8], "harness": "codex", "wake": "manual",
                              "status": "closed" if archived else "unknown", "folder": Path(cwd).name,
                              "updated": updated, "model": model_name(model)})
    return found


def discover(folder: Path, ours, alive, now: float) -> tuple[list[dict], list[str]]:
    found = claude_sessions(folder, ours, alive)
    issues = []
    codex = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex")
    try:
        found += codex_sessions(codex, ours, now - 36 * 3600)
    except (OSError, sqlite3.Error, ValueError) as error:
        issues.append(f"Codex session discovery unavailable: {error}")
    return found, issues
