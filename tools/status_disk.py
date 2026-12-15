"""Arch coordinator disk maintenance. The installed timer runs an isolated copy."""

import argparse
import fcntl
import json
import os
import re
import shutil
import stat
import subprocess
import time
from pathlib import Path

DAY = 86400
GIB = 2 ** 30
AREAS = ("perf", "visuals-poc", "shots", "ticket-shots", "request-shots")
CACHE = re.compile(
    r"(?:^|/)(?:cache/nv/GLCache/[0-9a-f]{32}/[0-9a-f]{16}/[0-9a-f]{16}\.(?:bin|toc)"
    r"|data/godot/app_userdata/Indemma/vulkan/pipelines\.[\w.-]+\.cache)$")
TOPIC = "Arch disk maintenance"


def active_paths():
    paths = set()
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if proc.stat().st_uid != os.getuid() or int(proc.name) == os.getpid():
                continue
            for link in [proc / "cwd", *(proc / "fd").iterdir()]:
                try:
                    paths.add(os.readlink(link))
                except FileNotFoundError:
                    pass
            paths.update(line.split(None, 5)[-1] for line in (proc / "maps").read_text(errors="replace").splitlines())
            paths.update((proc / "cmdline").read_text(errors="replace").split("\0"))
        except PermissionError:
            if (proc / "comm").read_text().strip() not in {"sshd-session", "systemd", "(sd-pam)"}:
                raise
        except (FileNotFoundError, ProcessLookupError):
            continue
    return paths


def idle_trials(storage, cutoff):
    for area in AREAS:
        parent = storage / area
        if not parent.is_dir() or parent.is_symlink() or parent.is_mount():
            continue
        for trial in parent.iterdir():
            if trial.name in ("keep", "releases") or not trial.is_dir() or trial.is_symlink() or trial.is_mount():
                continue
            files = []
            recent = False
            for folder, dirs, names in os.walk(trial, onerror=fail):
                base = Path(folder)
                if "keep" in dirs or "releases" in dirs or base.stat().st_mtime > cutoff:
                    recent = True
                    break
                dirs[:] = [d for d in dirs if not (base / d).is_symlink() and not (base / d).is_mount()]
                for name in names:
                    path = base / name
                    info = path.lstat()
                    if info.st_mtime > cutoff:
                        recent = True
                        break
                    if CACHE.search(path.relative_to(trial).as_posix()) and stat.S_ISREG(info.st_mode) and info.st_nlink == 1:
                        files.append((path, info))
                if recent:
                    break
            if files and not recent:
                yield trial, files


def fail(error):
    raise error


def remove(path, info, storage):
    fd = os.open(storage, os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        for part in path.parent.relative_to(storage).parts:
            child = os.open(part, os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=fd)
            os.close(fd)
            fd = child
        current = os.stat(path.name, dir_fd=fd, follow_symlinks=False)
        if (os.path.samestat(info, current) and current.st_nlink == 1 and current.st_ctime_ns == info.st_ctime_ns
                and current.st_uid == os.getuid() and current.st_dev == os.fstat(fd).st_dev):
            os.unlink(path.name, dir_fd=fd)
            return info.st_blocks * 512
        return 0
    finally:
        os.close(fd)


def clean(storage, lock, now, audit):
    if storage.resolve() != storage or lock != storage / "bake.lock" or lock.is_symlink():
        raise ValueError("Unexpected storage or lock path")
    trials = list(idle_trials(storage, now - 7 * DAY))
    if not trials:
        return 0, "No expired graphics caches."
    with lock.open("rb") as handle:
        try:
            fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return 0, "Deferred during a bake or landing."
        paths = active_paths()
        freed = busy = 0
        for trial, files in trials:
            if any(str(trial) + "/" in p or p == str(trial) for p in paths):
                busy += 1
                continue
            for path, info in files:
                size = remove(path, info, storage)
                if size:
                    audit.write(json.dumps([int(now), str(path.relative_to(storage)), size]) + "\n")
                    freed += size
        return freed, f"Skipped {busy} active trial folders." if busy else "Expired graphics caches checked."


def level(free):
    return "critical" if free < 25 * GIB else "low" if free < 60 * GIB else "healthy"


def publish(message, alert=False):
    root = subprocess.check_output(["systemctl", "--user", "show", "indemma-status.service",
                                    "-p", "WorkingDirectory", "--value"], text=True).strip()
    if not root or not Path(root).is_absolute():
        raise RuntimeError("Board installation unavailable")
    args = ["notify", TOPIC, message] if alert else ["note", "--topic=" + TOPIC, message]
    env = dict(os.environ, INDEMMA_SESSION_ID="disk-maintenance", INDEMMA_SESSION_NAME="Coordinator maintenance")
    subprocess.run([str(Path(root) / "tools/status.py"), *args], env=env, cwd=root, check=True, timeout=90)


def cycle(storage, lock, state, now):
    last = state / "last.json"
    old = json.loads(last.read_text()) if last.exists() else {}
    pending = state / "pending.json"
    retry = json.loads(pending.read_text()) if pending.exists() else {}
    error = False
    try:
        with (state / "removed.jsonl").open("a") as audit:
            freed, result = clean(storage, lock, now, audit)
    except (OSError, ValueError) as exc:
        print(exc, flush=True)
        error = True
        freed, result = 0, "Cleanup incomplete. Check the maintenance service log."
    free = shutil.disk_usage(storage).free
    condition = level(free)
    message = f"Arch · {free / GIB:.1f} GiB free · {condition}. {result}"
    freed += retry.get("freed", 0)
    if freed:
        message += f" Removed {freed / 2**20:.3f} MiB of disposable graphics caches."
    if condition != "healthy":
        message += " Check large scratch jobs before starting another bake."
    print(message, flush=True)
    changed = (condition, error) != (old.get("level"), old.get("error"))
    if not (retry or changed or freed or now - old.get("at", 0) >= DAY):
        return
    data = dict(at=now, level=condition, error=error, message=message, freed=freed)
    temp = state / "next.json"
    temp.write_text(json.dumps(data))
    temp.replace(pending)
    publish(data["message"])
    if data["error"] or data["level"] != "healthy":
        publish(data["message"], alert=True)
    pending.replace(last)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--run", type=Path, required=True)
    parser.add_argument("--lock", type=Path, required=True)
    parser.add_argument("--state", type=Path, required=True)
    args = parser.parse_args()
    args.state.mkdir(parents=True, exist_ok=True)
    with (args.state / "run.lock").open("a") as guard:
        fcntl.flock(guard, fcntl.LOCK_EX | fcntl.LOCK_NB)
        cycle(args.run, args.lock, args.state, time.time())
