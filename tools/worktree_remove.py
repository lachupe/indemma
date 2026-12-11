#!/usr/bin/env python3
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.paths import STORE_ENV, bake_store  # noqa: E402

ROOT = Path(store_paths.ROOT)


def private_store(worktree: Path, other_checkouts: list[Path]) -> Path | None:
    if os.environ.get(STORE_ENV):
        return None
    store = (worktree / bake_store(project=worktree)).parent
    if store.is_symlink():
        return None
    location = store.resolve()
    for checkout in other_checkouts:
        other_store = (checkout / bake_store(project=checkout)).parent.resolve()
        if checkout.is_relative_to(location) or other_store.is_relative_to(location):
            return None
    return location


def remove_worktree(path: Path, force: int, missing_ok: bool) -> None:
    listing = subprocess.check_output(
        ["git", "worktree", "list", "--porcelain", "-z"], cwd=ROOT
    )
    checkouts = [
        Path(os.fsdecode(field.removeprefix(b"worktree ")))
        for field in listing.split(b"\0")
        if field.startswith(b"worktree ")
    ]
    worktree = path.resolve()
    if worktree not in checkouts:
        if missing_ok and not path.exists() and not path.is_symlink():
            return
        raise ValueError(f"{worktree} is not a registered worktree")
    if worktree == checkouts[0]:
        raise ValueError(f"{worktree} is the main checkout")

    store = private_store(worktree, [checkout for checkout in checkouts if checkout != worktree])
    subprocess.run(
        ["git", "worktree", "remove", *(["--force"] * force), "--", str(worktree)],
        cwd=checkouts[0], check=True,
    )
    if store is not None and store.exists():
        shutil.rmtree(store)


def main() -> int:
    parser = argparse.ArgumentParser(description="Remove a Git worktree and its private bake store.")
    parser.add_argument("--force", action="count", default=0, help="Pass through to Git.")
    parser.add_argument("--missing-ok", action="store_true", help="Allow an absent, unregistered path.")
    parser.add_argument("worktree", type=Path)
    args = parser.parse_args()
    try:
        remove_worktree(args.worktree, args.force, args.missing_ok)
    except subprocess.CalledProcessError as error:
        return error.returncode
    except (OSError, ValueError) as error:
        print(f"worktree_remove.py: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
