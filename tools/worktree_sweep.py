#!/usr/bin/env python3
"""Remove the worktrees whose work is on origin/main, with their local branches; name the ones that still hold work.

    python3 -B tools/worktree_sweep.py                  # dry run: what would go, what holds work and why
    python3 -B tools/worktree_sweep.py --apply          # remove; tools/land.sh runs this after every landing
    python3 -B tools/worktree_sweep.py --idle-hours=0 --only=PATH --apply   # your own, right after LANDED

A worktree goes only when its branch adds nothing to origin/main (an ancestor, or a merge that leaves main's tree as it
is), it has no uncommitted file, no unpublished or kept record, no live map request or capture, no other worktree inside,
no process works in it and nothing happened in it for --idle-hours (a day while its branch has no commit of its own yet,
unless named with --only). Never touched: the main checkout, a detached or locked worktree (`git worktree lock PATH` keeps
one for good), the landing's own (land/, land1/) and one named *-retain-*. Nothing is forced and nothing is pushed.
Each removal is a line "BRANCH SHA PATH" in .git/swept-worktrees.log: `git branch BRANCH SHA` brings the branch back, as
long as git still holds the commit (always when it is on main)."""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
from tools import records, worktree_remove  # noqa: E402

LANDED_REF = "origin/main"
KEPT_BRANCH = re.compile(r"^(land1?/|(main|master|release|ledger|gh-pages|world)$)")
KEPT_NAME = re.compile(r"-retain-")
RECORDS = records.copy_of(Path("/")).name
USER_FILES = (records.KEPT, "data/mapedit_requests", "data/captures")  # git ignores them, so it would delete them unasked
UNTOUCHED_HOURS = 24.0
IGNORED_USERS = {"gvfsd-metadata"}  # the desktop's file indexer holds folders open for days


def git(cwd, *args, check=True):
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, errors="replace", check=check)


def listed(root):
    trees = []
    for block in git(root, "worktree", "list", "--porcelain", "-z").stdout.split("\0\0"):
        fields = dict((line.split(" ", 1) + [""])[:2] for line in block.split("\0") if line)
        if fields:
            trees.append(fields)
    return trees


def callers():
    """This process and the ones that started it: their arguments may name the worktree only to have it removed."""
    found, pid = set(), os.getpid()
    while pid > 1:
        found.add(pid)
        try:
            pid = int(Path(f"/proc/{pid}/stat").read_text().rpartition(")")[2].split()[1])
        except OSError:
            break
    return found


def in_use():
    """Every absolute path a process has as its cwd, or another process as an open file or an argument."""
    seen, own = set(), callers()
    for proc in Path("/proc").glob("[0-9]*"):
        try:
            if (proc / "comm").read_text().strip() in IGNORED_USERS:
                continue
            links = [proc / "cwd", *([] if int(proc.name) in own else (proc / "fd").iterdir())]
        except OSError:
            links = [proc / "cwd"]
        cwd = "/"
        for link in links:
            try:
                seen.add(place := os.readlink(link))
            except OSError:
                continue
            if link.name == "cwd":
                cwd = place
        if int(proc.name) in own:
            continue
        try:
            words = (proc / "cmdline").read_bytes().decode(errors="replace")
        except OSError:
            continue
        seen.update(os.path.normpath(os.path.join(cwd, word)) for word in re.split(r"[\0\s'\"=:;]+", words) if word)
    return seen


def busy(path, used):
    return any(place == path or place.startswith(path + "/") for place in used)


def adds_nothing(root, head, base):
    if git(root, "merge-base", "--is-ancestor", head, base, check=False).returncode == 0:
        return True
    merged = git(root, "merge-tree", "--write-tree", base, head, check=False)
    return merged.returncode == 0 and merged.stdout.split("\n")[0] == git(root, "rev-parse", base + "^{tree}").stdout.strip()


def idle_hours(path):
    private = Path(git(path, "rev-parse", "--absolute-git-dir").stdout.strip())
    times = [place.stat().st_mtime for place in (Path(path), private / "HEAD", private / "logs/HEAD") if place.exists()]
    return (time.time() - max(times)) / 3600


def user_files(path):
    return [str(file.relative_to(path)) for name in USER_FILES for file in sorted((Path(path) / name).rglob("*"))
            if file.is_file() and file.name != ".gdignore"]


def own_commits(path, branch):
    """False while the branch is only what it was made as: a worktree prepared for work that has not begun."""
    return len(git(path, "reflog", "show", "--format=%H", f"refs/heads/{branch}", "--").stdout.split()) != 1


def unpublished(path):
    copy = Path(path) / RECORDS
    if not (copy / ".git").exists():
        return []
    found = [name for name in records.dirty(copy) if not records.is_view(name)]
    ahead = git(copy, "rev-list", "--count", "HEAD", "--not", "--remotes", check=False)
    if ahead.returncode or ahead.stdout.strip() != "0":
        found.append("commits of the records copy")
    return found


def file_sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def store_pack_files(root):
    manifest = Path(root) / "data/store.json"
    store = Path(store_paths.store_repo())
    if not manifest.is_file():
        return {}, store
    doc = json.loads(manifest.read_text(encoding="utf-8"))
    held = {}
    for rel, info in (doc.get("files") or {}).items():
        if rel.startswith("assets/"):
            size = info.get("bytes") if isinstance(info, dict) else None
            sha = info.get("sha256") if isinstance(info, dict) else None
            held[rel] = ("", rel, size, sha)
    for pack in (doc.get("packs") or {}).values():
        folder = str(pack.get("folder", "")).rstrip("/")
        if not folder.startswith("assets/"):
            continue
        pack_rel = str(pack.get("store", "")) + ".json"
        pack_json = store / pack_rel
        if not pack_json.is_file():
            continue
        for rel, info in (json.loads(pack_json.read_text(encoding="utf-8")).get("files") or {}).items():
            size = info.get("bytes") if isinstance(info, dict) else None
            sha = info.get("sha256") if isinstance(info, dict) else None
            held[f"{folder}/{rel}"] = (pack_rel, rel, size, sha)
    return held, store


def matches_record(size, sha, expected_size, expected_sha):
    if expected_size is not None and size != expected_size:
        return False
    if expected_sha is not None and sha != expected_sha:
        return False
    return expected_size is not None or expected_sha is not None


def in_store_history(store, pack_rel, file_key, size, sha, cache):
    if not pack_rel or not (store / ".git").exists():
        return False
    if pack_rel not in cache:
        log = git(store, "log", "--format=%H", "--", pack_rel, check=False)
        cache[pack_rel] = log.stdout.split() if log.returncode == 0 else []
    for commit in cache[pack_rel]:
        key = (commit, pack_rel)
        if key not in cache:
            shown = git(store, "show", f"{commit}:{pack_rel}", check=False)
            try:
                cache[key] = (json.loads(shown.stdout).get("files") or {}) if shown.returncode == 0 else {}
            except ValueError:
                cache[key] = {}
        info = cache[key].get(file_key)
        if isinstance(info, dict) and matches_record(size, sha, info.get("bytes"), info.get("sha256")):
            return True
    return False


SIDECAR_SUFFIXES = (".import", ".uid")


def unpacked_assets(root, path, held, store=None, history_cache=None):
    assets_dir = Path(path) / "assets"
    if not assets_dir.is_dir() or assets_dir.is_symlink():
        return []
    listed_ignored = git(path, "ls-files", "--others", "--ignored", "--exclude-standard", "--", "assets", check=False)
    if listed_ignored.returncode:
        return []
    store_dir = Path(store_paths.store_repo()) if store is None else store
    cache = {} if history_cache is None else history_cache
    found = []
    for rel in listed_ignored.stdout.splitlines():
        if not rel or Path(rel).name == ".gdignore" or Path(rel).suffix in SIDECAR_SUFFIXES:
            continue
        target = Path(path) / rel
        if not target.is_file() or target.is_symlink():
            continue
        size = target.stat().st_size
        main_copy = Path(root) / rel
        if main_copy.is_file() and main_copy.stat().st_size == size:
            continue
        if rel in held:
            pack_rel, file_key, expected_size, expected_sha = held[rel]
            sha = file_sha256(target) if expected_sha is not None else None
            if matches_record(size, sha, expected_size, expected_sha):
                continue
            if sha is None:
                sha = file_sha256(target)
            if in_store_history(store_dir, pack_rel, file_key, size, sha, cache):
                continue
        found.append(rel)
    return sorted(found)


def verdict(root, tree, base, hours, others, named, pack_state=None):
    """(landed, why it stays); an empty reason means it goes."""
    path = tree["worktree"]
    if not Path(path).is_dir():
        return False, "its folder is gone (git worktree prune)"
    changed = len(git(path, "status", "--porcelain", "--untracked-files=all").stdout.splitlines())
    bases = [base]
    if base != LANDED_REF and git(root, "rev-parse", "--verify", "--quiet", LANDED_REF, check=False).returncode == 0:
        bases.append(LANDED_REF)
    if not all(adds_nothing(root, tree["HEAD"], ref) for ref in bases):
        away = git(root, "rev-list", "--count", tree["HEAD"], "--not", "--remotes").stdout.strip()
        words = [f"{away} commit(s) only on this machine"] * (away != "0") + [f"{changed} uncommitted file(s)"] * (changed > 0)
        return False, ", ".join(words)
    if changed:
        return True, f"{changed} uncommitted file(s)"
    if inside := [other for other in others if other.startswith(path + "/") and other != f"{path}/{RECORDS}"]:
        return True, f"another worktree lies inside it: {inside[0]}"
    if left := user_files(path):
        return True, f"{len(left)} file(s) git ignores but the user may want: {', '.join(left[:3])}"
    held, store_dir, cache = pack_state if pack_state is not None else (*store_pack_files(root), {})
    if left := unpacked_assets(root, path, held, store_dir, cache):
        return True, f"{len(left)} ignored asset file(s) not in any store pack: {', '.join(left[:3])}"
    if left := unpublished(path):
        return True, f"unpublished records: {', '.join(left[:3])}"
    begun = named or own_commits(path, tree["branch"].removeprefix("refs/heads/"))
    if (idle := idle_hours(path)) < (hours if begun else max(hours, UNTOUCHED_HOURS)):
        return True, f"active {idle:.1f} h ago" + ("" if begun else ", no commit of its own yet")
    if busy(path, in_use()):
        return True, "a process works in it"
    return True, ""


def remove(root, tree, others):
    path, branch = Path(tree["worktree"]), tree["branch"].removeprefix("refs/heads/")
    common = Path(git(root, "rev-parse", "--path-format=absolute", "--git-common-dir").stdout.strip())
    with open(common / "swept-worktrees.log", "a", encoding="utf-8") as log:
        log.write(f"{branch} {tree['HEAD']} {path}\n")
    worktree_remove.remove_worktree(path, 0, False)
    if str(path / RECORDS) in others:  # gone with the folder, still registered; a prune would hit others' absent folders too
        worktree_remove.remove_worktree(path / RECORDS, 1, False)
    git(root, "update-ref", "-d", tree["branch"], tree["HEAD"])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--apply", action="store_true", help="remove; without it only say")
    parser.add_argument("--idle-hours", type=float, default=4.0)
    parser.add_argument("--base", default="origin/main")
    parser.add_argument("--only", type=Path, action="append", help="judge this worktree alone (repeatable)")
    parser.add_argument("--seconds", type=float, default=float("inf"), help="start no further worktree after this long")
    args = parser.parse_args()
    began = time.monotonic()
    trees = listed(worktree_remove.ROOT)
    root, only = trees[0]["worktree"], {str(path.resolve()) for path in args.only or []}
    if unknown := only - {tree["worktree"] for tree in trees}:
        print(f"worktree_sweep.py: not a registered worktree: {', '.join(sorted(unknown))}", file=sys.stderr)
        return 2
    failed, gone, waiting, holds = 0, 0, 0, []
    paths = [tree["worktree"] for tree in trees]
    pack_state = (*store_pack_files(root), {})
    for tree in trees[1:]:
        path = tree["worktree"]
        if only and path not in only:
            continue
        if time.monotonic() - began > args.seconds:
            print(f"stopped after {args.seconds:.0f} s; the next run goes on")
            break
        branch = tree.get("branch", "").removeprefix("refs/heads/")
        if not branch or "locked" in tree or KEPT_BRANCH.match(branch) or KEPT_NAME.search(Path(path).name) or path == str(worktree_remove.ROOT):
            if only:
                print(f"stays: {path}: never swept (detached, locked, kept by name, or this checkout)")
            continue
        try:
            landed, why = verdict(root, tree, args.base, args.idle_hours, paths, bool(only), pack_state)
            if why or not landed:
                if why:
                    holds.append(f"{'landed, but' if landed else 'not landed:'} {why}: {path} [{branch}]")
                else:
                    waiting += 1
                if only and not why:
                    print(f"stays: {path} [{branch}]: not on {args.base} yet (pushed, clean)")
                continue
            if args.apply:
                remove(root, tree, paths)
            gone += 1
            print(f"{'removed' if args.apply else 'would remove'} {path} [{branch} {tree['HEAD'][:10]}]")
        except (OSError, ValueError, subprocess.CalledProcessError, records.RecordsError) as error:
            failed = 1
            print(f"worktree_sweep.py: {path} stays: {error} {getattr(error, 'stderr', None) or ''}".rstrip(), file=sys.stderr)
    for line in sorted(holds):
        print(f"stays: {line}")
    print(f"{gone} worktree(s) {'removed' if args.apply else 'to remove (--apply)'}, {len(holds)} hold work or are in use, "
          f"{waiting} clean and pushed, not landed yet")
    return failed


if __name__ == "__main__":
    sys.exit(main())
