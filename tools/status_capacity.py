from __future__ import annotations

import contextlib
import datetime
import json
import os
import shutil
import sqlite3
import time
from pathlib import Path

WINDOWS = {300: "5h", 10080: "weekly"}
STALE = 30 * 60


def reading(windows: list, at: float) -> dict:
    result = {}
    for value in windows:
        if not isinstance(value, dict):
            continue
        minutes = value.get("window_minutes")
        used = value.get("used_percent")
        reset = value.get("resets_at")
        if (type(minutes) is int and minutes in WINDOWS and type(used) in (float, int)
                and 0 <= used <= 100 and type(reset) is int and 0 < reset < 2**34):
            result[WINDOWS[minutes]] = {"used": used, "reset": reset, "at": int(at)}
    return result


def codex_event(path: Path) -> dict:
    with path.open("rb") as source:
        source.seek(max(0, os.fstat(source.fileno()).st_size - 256 * 1024))
        for line in reversed(source.read().splitlines()):
            if len(line) > 16384 or b'"token_count"' not in line or b'"rate_limits"' not in line:
                continue
            with contextlib.suppress(ValueError, KeyError, TypeError, AttributeError, OverflowError):
                event = json.loads(line)
                payload = event["payload"]
                if event["type"] != "event_msg" or payload["type"] != "token_count":
                    continue
                limits = payload["rate_limits"]
                if limits.get("limit_id") not in ("codex", None):
                    continue
                at = datetime.datetime.fromisoformat(event["timestamp"]).timestamp()
                return reading([limits.get("primary"), limits.get("secondary")], at)
    return {}


def codex(folder: Path, ours, now: float) -> dict:
    files = sorted(folder.glob("state_*.sqlite"), reverse=True)
    if not files:
        return {}
    samples = []
    with contextlib.closing(sqlite3.connect(files[0].as_uri() + "?mode=ro", uri=True, timeout=1)) as db:
        for cwd, path in db.execute("SELECT cwd, rollout_path FROM threads WHERE updated_at >= ? ORDER BY updated_at DESC LIMIT 50",
                                    (now - 86400,)):
            if not path or not ours(cwd or ""):
                continue
            file = Path(path).resolve()
            if file.is_relative_to((folder / "sessions").resolve()) and file.suffix == ".jsonl" and file.is_file():
                with contextlib.suppress(OSError):
                    sample = codex_event(file)
                    if sample:
                        samples.append(sample)
            if len(samples) >= 5:
                break
    return max(samples, key=lambda s: max(v["at"] for v in s.values()), default={})


def cache() -> Path:
    return Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "indemma" / "claude-quota.json"


def claude_input(data: dict, now: float) -> dict:
    limits = data.get("rate_limits") or {}
    windows = []
    for key, minutes in (("five_hour", 300), ("seven_day", 10080)):
        window = limits.get(key) or {}
        windows.append({"window_minutes": minutes, "used_percent": window.get("used_percentage"),
                        "resets_at": window.get("resets_at")})
    return reading(windows, now)


def save_claude(data: dict) -> dict:
    import tempfile
    quota = claude_input(data, time.time())
    target = cache()
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=target.parent, delete=False) as out:
        json.dump(quota, out)
    os.replace(out.name, target)
    return quota


def snapshot(ours) -> dict:
    result = {name: {"installed": bool(shutil.which(name)), "windows": {}} for name in ("codex", "claude")}
    with contextlib.suppress(OSError, sqlite3.Error, ValueError):
        root = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex")
        result["codex"]["windows"] = codex(root, ours, time.time())
    with contextlib.suppress(OSError, ValueError, TypeError, AttributeError, KeyError):
        data = json.loads(cache().read_text())
        result["claude"]["windows"] = {name: reading([{"window_minutes": minutes, "used_percent": data[name]["used"],
                                              "resets_at": data[name]["reset"]}], int(data[name]["at"]))[name]
                                       for minutes, name in WINDOWS.items() if name in data}
    return result


def describe(name: str, data: dict, now: float) -> str:
    fields = [name.capitalize() + (" CLI" if data.get("installed") else " CLI not found")]
    for label in WINDOWS.values():
        reading = data.get("windows", {}).get(label)
        if not reading or reading["reset"] <= now:
            fields.append(f"{label} unknown")
            continue
        age = now - reading["at"]
        reset = datetime.datetime.fromtimestamp(reading["reset"], datetime.timezone.utc)
        state = "exhausted" if reading["used"] >= 100 else f'{reading["used"]:g}% used'
        stale = "stale " if age > STALE or age < -60 else ""
        fields.append(f"{label} {stale}{state} (reset {reset:%d %b %H:%M} UTC, seen {max(0, int(age / 60))}m ago)")
    return " · ".join(fields)


if __name__ == "__main__":
    import sys
    sample = save_claude(json.load(sys.stdin))
    print(describe("claude", {"installed": True, "windows": sample}, time.time()))
