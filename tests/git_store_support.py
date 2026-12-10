import subprocess
from pathlib import Path


def disable_git_store_maintenance(repo: str | Path) -> None:
    settings = {
        "maintenance.auto": "false",
        "gc.auto": "0",
        "gc.autoDetach": "false",
        "receive.autogc": "false",
    }
    for key, value in settings.items():
        subprocess.run(["git", "-C", str(repo), "config", "--local", key, value], check=True)
