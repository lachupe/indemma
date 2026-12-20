import datetime
import getpass
import json
import os
import subprocess
import sys
import threading
from pathlib import Path

import status_store

UNIT = "indemma-status.service"
IDENTITY_KEYS = ("INDEMMA_SESSION_ID", "INDEMMA_SESSION_NAME", "INDEMMA_HARNESS", "CODEX_THREAD_ID",
                 "CODEX_SESSION_ID", "CLAUDE_CODE_SESSION_ID", "CLAUDE_PID")


def health_path() -> Path:
    return status_store.store_root() / ".git/status-service.json"


def started(pid: int) -> str:
    try:
        return Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()[19]
    except (OSError, IndexError):
        return ""


def health() -> dict:
    try:
        data = json.loads(health_path().read_text())
    except (OSError, ValueError):
        return {"state": "unmanaged", "message": "Persistent board service is not reporting."}
    if not isinstance(data, dict):
        return {"state": "offline", "message": "Invalid board service health record."}
    try:
        pid = int(data.get("pid", 0))
    except (ValueError, TypeError):
        pid = 0
    if pid <= 0 or not data.get("start") or started(pid) != data["start"]:
        return {**data, "state": "offline", "message": "Board service process has stopped."}
    if data.get("at") and status_store.now() - status_store.moment(data["at"]) > datetime.timedelta(minutes=3):
        data.update(state="degraded", message="Board refresh is overdue; showing stored state.")
    import status_dispatch
    config = status_dispatch.read(status_dispatch.folder() / "config.json")
    run = status_dispatch.read(status_dispatch.folder() / "state.json")
    return {**data, "automatic_wake": bool(config.get("enabled")), "coordinator": {"enabled": bool(config.get("enabled")), **run}}


def publish(data: dict) -> None:
    target = health_path()
    temporary = target.with_suffix(".tmp")
    temporary.write_text(json.dumps(data, sort_keys=True) + "\n")
    temporary.chmod(0o600)
    temporary.replace(target)


def refresh(data: dict, snapshot, root=status_store.ROOT) -> dict:
    data = {**data, "at": status_store.stamp()}
    try:
        synced, message = status_store.sync()
        machine = snapshot()
        machine["service"] = dict(data)
        status_store.put_machine(machine, push=False)
        fetched = status_store.git(root, "fetch", "-q", "origin", timeout=60)
        import records
        records.sync(root)
        data["state"] = "online" if synced and fetched.returncode == 0 else "degraded"
        data["message"] = "" if data["state"] == "online" else "Repository synchronization is delayed; showing stored state."
        if synced:
            data["last_sync"] = status_store.stamp()
        if data["state"] == "online":
            import status_dispatch
            if status_dispatch.read(status_dispatch.folder() / "config.json").get("enabled"):
                import status_reconcile
                data["reconciliation"] = status_reconcile.tick(root, data.get("reconciliation", {}), status_store.now())
    except Exception as error:
        print(f"status service refresh: {type(error).__name__}: {error}", file=sys.stderr, flush=True)
        data.update(state="degraded", message="Status refresh failed; showing stored state. See service journal.")
    publish(data)
    return data


def serve(named: dict) -> int:
    import status

    if not status_store.ready(status_store.store_root()):
        print("status: run setup before starting the service", file=sys.stderr)
        return 2
    for key in IDENTITY_KEYS:
        os.environ.pop(key, None)
    stop = threading.Event()
    data = {"state": "starting", "pid": os.getpid(), "start": started(os.getpid()),
            "started_at": status_store.stamp(), "at": status_store.stamp(),
            "coordination": "agent-managed", "automatic_wake": False}
    publish(data)

    def watch():
        current = data
        while not stop.is_set():
            current = refresh(current, status.complete_snapshot)
            stop.wait(30)

    def coordinate():
        import status_dispatch
        while not stop.is_set():
            try:
                status_dispatch.tick(status.ROOT, status_store.read_events(), status_store.read_machines())
            except Exception as error:
                print(f"coordinator supervisor: {type(error).__name__}: {error}", file=sys.stderr, flush=True)
            stop.wait(30)

    import status_workers
    threading.Thread(target=status_workers.supervise, args=(status.ROOT, stop), name="worker-dispatch", daemon=True).start()
    threading.Thread(target=coordinate, name="coordinator-dispatch", daemon=True).start()
    worker = threading.Thread(target=watch, name="status-refresh", daemon=True)
    worker.start()
    try:
        return status.page({**named, "no-fetch": True, "service": True})
    finally:
        stop.set()


def quote(value) -> str:
    text = str(value)
    if "\n" in text or "\r" in text:
        raise ValueError("service paths cannot contain newlines")
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("%", "%%") + '"'


def unit(root: Path, store: Path, executable: str, port: int = 8583) -> str:
    return "\n".join([
        "[Unit]", "Description=Indemma status board", "After=network.target", "",
        "[Service]", "Type=simple", "WorkingDirectory=" + str(root).replace("%", "%%"),
        f"ExecStart={quote(executable)} {quote(root / 'tools/status.py')} serve --port={port}",
        f"Environment={quote('INDEMMA_STATUS_REPO=' + str(store))}", "Environment=PYTHONUNBUFFERED=1", f"Environment={quote('PATH=' + os.environ.get('PATH', os.defpath))}",
        "UnsetEnvironment=" + " ".join(IDENTITY_KEYS), "Restart=always", "RestartSec=3",
        "TimeoutStopSec=15", "", "[Install]", "WantedBy=default.target", ""])


def install(named: dict) -> int:
    root = Path(named.get("root") or status_store.ROOT).absolute()
    if not (root / "tools/status_service.py").is_file():
        raise ValueError("service root must contain the landed status tool")
    port = int(named.get("port", 8583))
    if not 1 <= port <= 65535:
        raise ValueError("invalid service port")
    folder = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "systemd/user"
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / UNIT
    target.write_text(unit(root, status_store.store_root(), sys.executable, port))
    subprocess.run(["systemctl", "--user", "daemon-reload"], check=True)
    subprocess.run(["systemctl", "--user", "enable", UNIT], check=True)
    linger = subprocess.run(["loginctl", "show-user", getpass.getuser(), "-p", "Linger", "--value"], capture_output=True, text=True)
    if linger.stdout.strip() != "yes":
        result = subprocess.run(["sudo", "-n", "loginctl", "enable-linger", getpass.getuser()], capture_output=True, text=True)
        if result.returncode:
            print("status: service enabled, but boot/logout persistence requires loginctl enable-linger for this user", file=sys.stderr)
            return 1
    print(f"status: installed {target}; boot/logout persistence enabled")
    if not named.get("no-start"):
        subprocess.run(["systemctl", "--user", "restart", UNIT], check=True)
    return 0


def command(action: str, named: dict) -> int:
    if action == "install":
        return install(named)
    if action in ("start", "restart", "stop"):
        return subprocess.run(["systemctl", "--user", action, UNIT]).returncode
    if action == "status":
        data = health()
        if named.get("brief") and "coordinator" in data:
            import status_dispatch
            data["coordinator"] = status_dispatch.brief(data["coordinator"])
        print(json.dumps(data, indent=2))
        return 0 if data["state"] in ("online", "starting", "degraded") else 1
    raise ValueError("service requires install, start, restart, stop or status")
